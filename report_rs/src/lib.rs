//! Report PDFs: Typst compiled in-process. Fonts and templates are compiled in; no system fonts, no network.
//! Client and practice text reaches Typst only as data (`/data.json`, read with `json()`), never as markup.

use std::sync::{LazyLock, Mutex};

use typst::diag::{FileError, FileResult, SourceDiagnostic};
use typst::foundations::{Bytes, Datetime, Duration};
use typst::syntax::{FileId, RootedPath, Source, VirtualPath, VirtualRoot};
use typst::text::{Font, FontBook};
use typst::utils::LazyHash;
use typst::{Library, LibraryExt, World};
pub use typst_layout::PagedDocument;

mod model;
pub mod phal;
pub use model::*;

macro_rules! fonts { ($($f:literal),*) => { [$(include_bytes!(concat!("../fonts/", $f)) as &[u8]),*] } }
static FONT_FILES: [&[u8]; 12] = fonts!(
    "NotoSans-Regular.ttf",
    "NotoSans-Bold.ttf",
    "NotoSerif-Regular.ttf",
    "NotoSerif-Bold.ttf",
    "NotoSansDevanagari-Regular.ttf",
    "NotoSansDevanagari-Bold.ttf",
    "NotoSerifDevanagari-Regular.ttf",
    "NotoSerifDevanagari-Bold.ttf",
    "NotoSansTamil-Regular.ttf",
    "NotoSansTamil-Bold.ttf",
    "NotoSerifTamil-Regular.ttf",
    "NotoSerifTamil-Bold.ttf"
);
static FONTS: LazyLock<(LazyHash<FontBook>, Vec<Font>)> = LazyLock::new(|| {
    let fonts: Vec<Font> = FONT_FILES.iter().flat_map(|b| Font::iter(Bytes::new(*b))).collect();
    (LazyHash::new(FontBook::from_fonts(&fonts)), fonts)
});
static LIBRARY: LazyLock<LazyHash<Library>> = LazyLock::new(|| LazyHash::new(Library::default()));

/// Templates (Typst sources) and fixed data files, by virtual path.
const SOURCES: [(&str, &str); 2] = [
    ("/common.typ", include_str!("../templates/common.typ")),
    ("/report.typ", include_str!("../templates/report.typ")),
];
const GLOSSARY: &str = include_str!("../../content/i18n/glossary.yaml");
const LABELS: &str = include_str!("../templates/labels.yaml");

fn id(path: &str) -> FileId {
    FileId::new(RootedPath::new(VirtualRoot::Project, VirtualPath::new(path).unwrap()))
}

pub struct ReportWorld {
    main: Source,
    sources: Vec<Source>,
    files: Vec<(FileId, Bytes)>,
}

impl ReportWorld {
    /// `main` is the Typst markup of the entry file; `files` are data files it may read (path, bytes).
    pub fn new(main: String, files: Vec<(&str, Vec<u8>)>) -> Self {
        let mut all =
            vec![("/glossary.yaml", GLOSSARY.as_bytes().to_vec()), ("/labels.yaml", LABELS.as_bytes().to_vec())];
        all.extend(files);
        Self {
            main: Source::new(id("/main.typ"), main),
            sources: SOURCES.iter().map(|(p, s)| Source::new(id(p), s.to_string())).collect(),
            files: all.into_iter().map(|(p, b)| (id(p), Bytes::new(b))).collect(),
        }
    }

    pub fn compile(&self) -> Result<PagedDocument, String> {
        let doc = typst::compile::<PagedDocument>(self).output;
        // Typst memoizes across compiles; keep what the last two used, so a long session's cache stays bounded
        comemo::evict(2);
        doc.map_err(|e| fmt_diags(&e))
    }
}

impl World for ReportWorld {
    fn library(&self) -> &LazyHash<Library> {
        &LIBRARY
    }
    fn book(&self) -> &LazyHash<FontBook> {
        &FONTS.0
    }
    fn main(&self) -> FileId {
        self.main.id()
    }
    fn source(&self, id: FileId) -> FileResult<Source> {
        std::iter::once(&self.main).chain(&self.sources).find(|s| s.id() == id).cloned().ok_or(FileError::AccessDenied)
    }
    fn file(&self, id: FileId) -> FileResult<Bytes> {
        if let Some(s) = self.sources.iter().find(|s| s.id() == id) {
            return Ok(Bytes::from_string(s.text().to_string()));
        }
        self.files.iter().find(|f| f.0 == id).map(|f| f.1.clone()).ok_or(FileError::AccessDenied)
    }
    fn font(&self, index: usize) -> Option<Font> {
        FONTS.1.get(index).cloned()
    }
    fn today(&self, _offset: Option<Duration>) -> Option<Datetime> {
        None // reports carry their own date; keeps output reproducible
    }
}

fn fmt_diags(diags: &[SourceDiagnostic]) -> String {
    diags.iter().map(|d| d.message.to_string()).collect::<Vec<_>>().join("\n")
}

fn pdf(doc: &PagedDocument) -> Result<Vec<u8>, String> {
    typst_pdf::pdf(doc, &typst_pdf::PdfOptions::default()).map_err(|e| fmt_diags(&e))
}

/// Typst source -> PDF bytes (bundled fonts only).
pub fn render_pdf(source: String) -> Result<Vec<u8>, String> {
    pdf(&ReportWorld::new(source, vec![]).compile()?)
}

/// The world for a report: report.typ prints the spec's pages; the report as `/data.json`, the logo as `/logo`, the
/// wordmark as `/wordmark`, the signature as `/signature`.
pub fn report_world(r: &Report) -> Result<ReportWorld, String> {
    let main = "#import \"/report.typ\": report\n#report()\n".to_string();
    let mut files = vec![("/data.json", serde_json::to_vec(r).map_err(|e| e.to_string())?)];
    for (path, bytes) in [
        ("/logo", &r.spec.practice_logo),
        ("/wordmark", &r.spec.practice_wordmark),
        ("/signature", &r.spec.practice_signature),
    ] {
        if !bytes.is_empty() {
            files.push((path, bytes.to_vec()));
        }
    }
    Ok(ReportWorld::new(main, files))
}

/// Report data -> PDF bytes.
pub fn render(r: &Report) -> Result<Vec<u8>, String> {
    pdf(&report_world(r)?.compile()?)
}

/// The document of the last [render_with_pages], for [render_page] (one at a time: the builder's preview).
static LAST: Mutex<Option<PagedDocument>> = Mutex::new(None);

fn png(page: &typst_layout::Page, ppi: f32) -> Result<Vec<u8>, String> {
    let opts = typst_render::RenderOptions {
        pixel_per_pt: typst::utils::Scalar::new(f64::from(ppi) / 72.0),
        render_bleed: false,
    };
    typst_render::render(page, &opts).encode_png().map_err(|e| e.to_string())
}

/// Report data -> PDF bytes plus every page as a PNG at `ppi` pixels per inch (the builder's preview), one compile.
/// The document is kept for [render_page].
pub fn render_with_pages(r: &Report, ppi: f32) -> Result<(Vec<u8>, Vec<Vec<u8>>), String> {
    let doc = report_world(r)?.compile()?;
    let pages = doc.pages().iter().map(|p| png(p, ppi)).collect::<Result<_, _>>()?;
    let out = (pdf(&doc)?, pages);
    *LAST.lock().unwrap_or_else(|e| e.into_inner()) = Some(doc);
    Ok(out)
}

/// Page `page` (from 0) of the last [render_with_pages] as a PNG at `ppi`, without compiling again (a page read
/// zoomed renders finer than the preview's pages).
pub fn render_page(page: usize, ppi: f32) -> Result<Vec<u8>, String> {
    let last = LAST.lock().unwrap_or_else(|e| e.into_inner());
    let p = last.as_ref().and_then(|d| d.pages().get(page)).ok_or("no such page")?;
    png(p, ppi)
}

#[cfg(test)]
mod golden;
#[cfg(test)]
mod tests;
