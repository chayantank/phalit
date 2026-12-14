//! Bridge API: PDF reports (report_rs: engine_rs data -> Typst templates -> PDF bytes).

/// What the astrologer picked in the report builder; see report_rs::Spec for each field.
pub struct ReportSpec {
    /// Built-in model id (report_models): the title.
    pub model: String,
    /// Page ids (report_models' lists) in print order.
    pub pages: Vec<String>,
    /// "a4", "us-letter" or "a5".
    pub paper: String,
    /// "plain", "traditional" or "saffron".
    pub theme: String,
    /// Black and white.
    pub bw: bool,
    /// Family block; empty strings are left out.
    pub father: String,
    pub mother: String,
    pub gotra: String,
    /// The other chart, needed by the "match" page.
    pub partner: Option<ReportPartner>,
    /// Report language, independent of the UI: "en", "hi" ("ta": Tamil layout, English labels for now).
    pub lang: String,
    /// "north", "south" or "east".
    pub chart_style: String,
    pub serif: bool,
    pub include_sensitive: bool,
    pub include_broad: bool,
    /// Readings page: every reading (true) or the summary (false, the client brief's default).
    pub phal_full: bool,
    /// Print the Hindi draft-translation notice (the app's setting; off by default).
    pub draft_notice: bool,
    /// The practice (letterhead, running header and footer); blank fields never print. `_hi`: for Hindi reports.
    pub practice_name: String,
    pub practice_title: String,
    pub practice_name_hi: String,
    pub practice_title_hi: String,
    pub practice_phone: String,
    pub practice_email: String,
    pub practice_website: String,
    /// Address or city.
    pub practice_address: String,
    /// PNG, JPEG or SVG bytes (the uploaded logo or the generated monogram); empty for none.
    pub practice_logo: Vec<u8>,
    /// PNG, JPEG or SVG bytes: the logo with the name in it (wide), printed in place of logo and name on the first
    /// page; empty for none.
    pub practice_wordmark: Vec<u8>,
    /// PNG, JPEG or SVG bytes; empty: a line to sign on.
    pub practice_signature: Vec<u8>,
    /// End with "Prepared by" with the name and title, the date and the signature.
    pub prepared_by: bool,
    pub client_name: String,
    pub birth_local: String,
    pub place: String,
    pub sex: Option<String>,
    /// The birth time's accuracy grade (AA, A, B, C, DD): C and DD print the Explain page's caution.
    pub accuracy: Option<String>,
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
    /// IANA zone of the place (the chart's tz_zone): dasha dates on its wall clock, as on screen; None or unknown =
    /// `offset_s`.
    pub tz: Option<String>,
    /// The chart's stored UT offset in seconds: the clock for a typed zone ('manual'); None = UT.
    pub offset_s: Option<i64>,
    /// "lahiri", "kp_new" or "kp_old".
    pub ayanamsa: String,
    pub true_node: bool,
    /// "saura", "savana", "sidereal", ...
    pub dasha_year: String,
    pub now_jd: f64,
    pub generated_on: String,
}

/// The partner of a match report.
pub struct ReportPartner {
    pub name: String,
    pub birth_local: String,
    pub place: String,
    /// "male" / "female" / None.
    pub sex: Option<String>,
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
}

/// A built-in report model: its id and default pages in order.
pub struct ReportModel {
    pub id: String,
    pub pages: Vec<String>,
}

/// The built-in models, then id "all" with every page a report can hold.
#[flutter_rust_bridge::frb(sync)]
pub fn report_models() -> Vec<ReportModel> {
    let s = |v: &[&str]| v.iter().map(|p| p.to_string()).collect();
    report_rs::MODELS
        .iter()
        .map(|(id, pages)| ReportModel { id: id.to_string(), pages: s(pages) })
        .chain(std::iter::once(ReportModel { id: "all".into(), pages: s(&report_rs::PAGES) }))
        .collect()
}

/// The report as PDF bytes (save, print or share them).
pub fn render_report(spec: ReportSpec) -> Result<Vec<u8>, String> {
    report_rs::render(&build(spec)?)
}

/// The PDF and its pages as PNG images, from one compile (the report builder's preview).
pub struct ReportPreview {
    pub pdf: Vec<u8>,
    pub pages: Vec<Vec<u8>>,
}

/// The report as PDF plus each page as a PNG at `ppi` pixels per inch, rendered off the UI thread.
pub fn render_report_preview(spec: ReportSpec, ppi: f32) -> Result<ReportPreview, String> {
    let (pdf, pages) = report_rs::render_with_pages(&build(spec)?, ppi)?;
    Ok(ReportPreview { pdf, pages })
}

/// Page `page` (from 0) of the last preview as a PNG at `ppi`, without compiling again: the page read zoomed.
pub fn render_report_page(page: u32, ppi: f32) -> Result<Vec<u8>, String> {
    report_rs::render_page(page as usize, ppi)
}

/// The data the report's templates read, as JSON (checks that the PDF says what the screen says).
pub fn report_data(spec: ReportSpec) -> Result<String, String> {
    serde_json::to_string(&build(spec)?).map_err(|e| e.to_string())
}

fn build(s: ReportSpec) -> Result<report_rs::Report, String> {
    report_rs::build(report_rs::Spec {
        model: s.model,
        pages: s.pages,
        paper: s.paper,
        theme: s.theme,
        bw: s.bw,
        father: s.father,
        mother: s.mother,
        gotra: s.gotra,
        partner: s.partner.map(|p| report_rs::Partner {
            name: p.name,
            birth_local: p.birth_local,
            place: p.place,
            sex: p.sex,
            jd_ut: p.jd_ut,
            lat: p.lat,
            lon: p.lon,
        }),
        lang: s.lang,
        chart_style: s.chart_style,
        serif: s.serif,
        include_sensitive: s.include_sensitive,
        include_broad: s.include_broad,
        phal_full: s.phal_full,
        draft_notice: s.draft_notice,
        practice_name: s.practice_name,
        practice_title: s.practice_title,
        practice_name_hi: s.practice_name_hi,
        practice_title_hi: s.practice_title_hi,
        practice_phone: s.practice_phone,
        practice_email: s.practice_email,
        practice_website: s.practice_website,
        practice_address: s.practice_address,
        practice_logo: s.practice_logo,
        practice_wordmark: s.practice_wordmark,
        practice_signature: s.practice_signature,
        prepared_by: s.prepared_by,
        client_name: s.client_name,
        birth_local: s.birth_local,
        place: s.place,
        sex: s.sex,
        accuracy: s.accuracy,
        jd_ut: s.jd_ut,
        lat: s.lat,
        lon: s.lon,
        tz: s.tz,
        offset_s: s.offset_s,
        ayanamsa: s.ayanamsa,
        true_node: s.true_node,
        dasha_year: s.dasha_year,
        now_jd: s.now_jd,
        generated_on: s.generated_on,
    })
}
