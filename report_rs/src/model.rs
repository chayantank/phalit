//! The report's data: `Spec` (what the astrologer asked for) -> `build` (engine_rs) -> `Report` (serde, the
//! templates' only input). Names are engine ids ("sun", sign 0 = Aries, nakshatra 0 = Ashvini); the templates
//! translate them with content/i18n/glossary.yaml.

use engine_rs::{self as core, Ayanamsa, atlas, dasha};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::cell::RefCell;
use std::sync::LazyLock;

/// Every page (section) a report can hold, in the builder's order. A model is an ordered list of these.
pub const PAGES: [&str; 23] = [
    "cover",
    "birth",
    "charts",
    "chandra",
    "bhava_chalit",
    "positions",
    "positions_lords",
    "avakhada",
    "panchang",
    "vargas",
    "shadbala",
    "ashtakavarga",
    "dasha_current",
    "dasha_table",
    "kp",
    "transit",
    "yogas_key",
    "yogas",
    "phal",
    "explain",
    "match",
    "notes",
    "provenance",
];

/// The built-in models: id, then its pages in order.
pub const MODELS: [(&str, &[&str]); 5] = [
    ("brief", &["birth", "charts", "positions", "dasha_current", "yogas_key", "phal"]),
    (
        "technical",
        &[
            "birth",
            "charts",
            "positions_lords",
            "vargas",
            "shadbala",
            "ashtakavarga",
            "dasha_table",
            "kp",
            "transit",
            "yogas",
            "provenance",
        ],
    ),
    ("kp", &["birth", "charts", "kp", "dasha_table", "provenance"]),
    ("match", &["match", "birth"]),
    (
        "traditional",
        &["cover", "birth", "panchang", "avakhada", "charts", "chandra", "positions", "dasha_table", "phal"],
    ),
];

/// The summary Readings page: at most this many readings of each kind (general, supports, watch, timing) per heading.
pub const PHAL_SUMMARY: usize = 2;

/// A built-in model's spec fields (tests, the sample example): its pages, A4, Plain.
pub fn model_spec(model: &str) -> Spec {
    let pages = MODELS.iter().find(|m| m.0 == model).map_or(&[][..], |m| m.1);
    Spec {
        model: model.into(),
        pages: pages.iter().map(|p| p.to_string()).collect(),
        paper: "a4".into(),
        theme: "plain".into(),
        phal_full: model != "brief",
        ..Default::default()
    }
}

/// The other chart of a match report.
#[derive(Clone, Debug, Default, Serialize, Deserialize)]
pub struct Partner {
    pub name: String,
    pub birth_local: String,
    pub place: String,
    /// "male" / "female" / none: with the main chart's sex, says who is the groom (default: the main chart).
    pub sex: Option<String>,
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
pub struct Spec {
    /// Built-in model id (MODELS): the report's title.
    pub model: String,
    /// The pages (PAGES ids) in print order.
    pub pages: Vec<String>,
    /// "a4", "us-letter" or "a5".
    pub paper: String,
    /// "plain", "traditional" or "saffron".
    pub theme: String,
    /// Black and white: no colour anywhere.
    pub bw: bool,
    /// Family block (cover and birth details); empty = left out.
    pub father: String,
    pub mother: String,
    pub gotra: String,
    /// The other chart, for the "match" page.
    pub partner: Option<Partner>,
    /// Report language, independent of the UI: "en", "hi"; "ta" lays out (Tamil fonts, ragged right) with
    /// English labels until the glossary has Tamil.
    pub lang: String,
    /// "north", "south" or "east".
    pub chart_style: String,
    pub serif: bool,
    /// Client presets leave out sensitive and broad yogas unless these are ticked for this report.
    pub include_sensitive: bool,
    pub include_broad: bool,
    /// Readings page detail: false = summary (a few readings of each kind per heading, "+n more"), true = every reading.
    /// The client brief defaults to the summary, the traditional kundli to full (model_spec; the app's builder).
    pub phal_full: bool,
    /// Print "the Hindi text is a draft translation" on Hindi reports (off by default; the app always shows it).
    pub draft_notice: bool,
    /// The practice (letterhead, running header and footer); every field may be blank and blank ones never print.
    /// `_hi`: the Hindi name and title, used by Hindi reports when set.
    pub practice_name: String,
    pub practice_title: String,
    pub practice_name_hi: String,
    pub practice_title_hi: String,
    pub practice_phone: String,
    pub practice_email: String,
    pub practice_website: String,
    /// Address or city.
    pub practice_address: String,
    /// PNG, JPEG or SVG bytes (an uploaded logo or the app's monogram); empty = no logo.
    #[serde(skip)]
    pub practice_logo: Vec<u8>,
    /// PNG, JPEG or SVG bytes: the logo with the name in it (wide); when set the first-page letterhead prints it in
    /// place of the logo and the name. Empty = none.
    #[serde(skip)]
    pub practice_wordmark: Vec<u8>,
    /// PNG, JPEG or SVG bytes; empty = a line to sign on.
    #[serde(skip)]
    pub practice_signature: Vec<u8>,
    /// Close the report with "Prepared by <name>, <title>", the date and the signature (or a line).
    pub prepared_by: bool,
    pub client_name: String,
    /// Birth date and time as the client gave it, with zone (display only; jd_ut is what is computed).
    pub birth_local: String,
    pub place: String,
    /// "male" / "female" / none (a few yogas need it; they are skipped without it).
    pub sex: Option<String>,
    /// The birth time's accuracy grade (the entry form's AA, A, B, C, DD); C and DD print the Explain page's caution.
    pub accuracy: Option<String>,
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
    /// IANA zone of the place: dates are shown on its wall clock, as on screen; None (or unknown) = `offset_s`.
    pub tz: Option<String>,
    /// Fixed UT offset (seconds) for a chart with a typed zone (the app's tz 'manual'); None = UT.
    pub offset_s: Option<i64>,
    /// "lahiri", "kp_new" or "kp_old".
    pub ayanamsa: String,
    pub true_node: bool,
    /// Dasha year: "saura", "savana", "sidereal", ... (dasha::Year::parse).
    pub dasha_year: String,
    /// The moment for "current dasha" (normally now).
    pub now_jd: f64,
    /// Printed date of the report, e.g. "07-12-2026".
    pub generated_on: String,
}

#[derive(Debug, Serialize)]
pub struct Body {
    pub id: &'static str,
    pub lon: f64,
    pub sign: u8,
    pub deg: f64,
    pub retro: bool,
    pub nakshatra: u8,
    pub pada: u8,
    pub sign_lord: &'static str,
    pub star_lord: &'static str,
    pub sub_lord: &'static str,
    pub subsub_lord: &'static str,
    /// Whole-sign house from the lagna (lagna itself: 1).
    pub house: u8,
    /// Rasi dignity for the seven planets (shadbala::dignity), else "".
    pub dignity: &'static str,
}

/// One cell of the varga grid: the sign, or only the lord for lord-based vargas (BPHS hora and trimsamsa).
#[derive(Debug, Serialize)]
pub struct VCell {
    pub sign: Option<u8>,
    pub lord: &'static str,
}

#[derive(Debug, Serialize)]
pub struct Varga {
    pub id: String,
    pub cells: Vec<VCell>,
} // lagna, then the nine planets

#[derive(Debug, Serialize)]
/// start/end: the date on the place's wall clock, DD-MM-YYYY (as the app's atPlace/dmy show it); the JDs for checks.
pub struct Period {
    pub lord: &'static str,
    pub start: String,
    pub end: String,
    pub start_jd: f64,
    pub end_jd: f64,
    pub sub: Vec<Period>,
}

/// zone: the abbreviation(s) of the zone the dates are in ("IST", "CET/CEST").
#[derive(Debug, Serialize)]
pub struct Dashas {
    pub system: &'static str,
    pub balance_years: f64,
    pub zone: String,
    pub current: Vec<Period>,
    pub periods: Vec<Period>,
}

#[derive(Debug, Serialize)]
pub struct Strength {
    pub id: &'static str,
    pub sthana: f64,
    pub dig: f64,
    pub kala: f64,
    pub cheshta: Option<f64>,
    pub naisargika: f64,
    pub drik: f64,
    pub total: f64,
    pub rupas: f64,
    pub required: f64,
    pub strong: Option<bool>,
}

/// Sripati bhavas (Raman, Manual Ch. X Art. 83-90) for the "bhava_chalit" page: madhyas and arambha sandhis, house 1
/// first; `bhavas`: the bhava 1-12 of the lagna then of each planet (planets placed by bhava, not by sign).
#[derive(Debug, Serialize)]
pub struct BhavaChalit {
    pub madhyas: Vec<f64>,
    pub sandhis: Vec<f64>,
    pub madhya_signs: Vec<u8>,
    pub bhavas: Vec<u8>,
}

#[derive(Debug, Serialize)]
pub struct Ashtakavarga {
    pub bav: Vec<(&'static str, [u32; 12])>,
    pub sav: [u32; 12],
}

#[derive(Debug, Serialize)]
/// `strong`: planets with no planet in their star (the app's strong mark). Ruling planets at the report's `now_jd`
/// at the chart's place (`rp_at`: its wall clock), strongest first, KSK's order (R3 p. 368, p.380), and the
/// rejected ones (retrograde or in a retrograde planet's star, R3 p.368).
pub struct Kp {
    pub cusps: Vec<Body>,
    pub planets: Vec<Body>,
    pub significators: Vec<Vec<Vec<&'static str>>>,
    pub strong: Vec<&'static str>,
    pub rp_at: String,
    pub ruling: Vec<&'static str>,
    pub rejected: Vec<&'static str>,
}

/// name/text in the report language: Hindi from the rule's name_hi/text_hi (`draft`: hi_status is draft), else the
/// English (`english`: a Hindi report fell back to it, and says so).
#[derive(Clone, Debug, Serialize)]
pub struct Yoga {
    pub id: String,
    pub name: String,
    pub category: String,
    pub text: String,
    pub sources: Vec<String>,
    pub classical: bool,
    pub primary: bool,
    pub sensitive: bool,
    pub broad: bool,
    pub draft: bool,
    pub english: bool,
    /// Category arishta, daridra or inauspicious: listed after the others in the client's list.
    pub affliction: bool,
}

/// (id, label, value); label and value in the report language.
#[derive(Debug, Serialize)]
pub struct Provenance {
    pub items: Vec<(String, String, String)>,
}

#[derive(Debug, Serialize)]
pub struct Report {
    pub spec: Spec,
    pub has_logo: bool,
    pub has_wordmark: bool,
    pub has_signature: bool,
    pub ayanamsa_value: f64,
    pub lagna: Body,
    pub planets: Vec<Body>,
    pub vargas: Vec<Varga>,
    pub dashas: Dashas,
    pub shadbala: Vec<Strength>,
    pub ashtakavarga: Ashtakavarga,
    pub kp: Kp,
    /// Every yoga that fired (the "yogas" page, for the astrologer).
    pub yogas: Vec<Yoga>,
    /// The client's list (the "yogas_key" page): no sensitive/broad unless ticked, primary tier first, at most 12,
    /// benefic before the arishta/daridra/inauspicious ones.
    pub key_yogas: Vec<Yoga>,
    /// Fired but left out of the key list.
    pub yogas_omitted: usize,
    /// Rules that could not be evaluated for this chart (missing input).
    pub yogas_not_computable: usize,
    pub provenance: Provenance,
    /// Only for the pages that ask for them.
    pub avakhada: Vec<Avakhada>,
    pub panchang: Option<BirthPanchang>,
    pub bhava_chalit: Option<BhavaChalit>,
    pub transit: Option<Transit>,
    #[serde(rename = "match")]
    pub matching: Option<Match>,
    /// The "phal" page's readings (crate::phal); sensitive ones only when include_sensitive.
    pub phal: Option<crate::phal::Phal>,
    pub explain: Option<Explain>,
}

/// The "explain" page (the app's कुंडली समझें): the readings `phal::select` picks, the doshas, the key yogas.
#[derive(Debug, Serialize)]
pub struct Explain {
    /// The birth time is graded C or DD: a caution by the lagna and the Manglik verdict.
    pub uncertain: bool,
    /// The headings: the lagna, the Moon's nakshatra and the Moon, the running dasha and the next antardasha, the
    /// transits (readings left empty: `shown` has them).
    pub groups: Vec<crate::phal::Group>,
    /// The readings shown, by slot (`phal::Selection::cuts`).
    pub shown: std::collections::BTreeMap<String, Vec<crate::phal::Reading>>,
    /// BPHS 80.47 from the lagna; none without Mars.
    pub manglik: Option<Manglik>,
    pub kemadruma: Kemadruma,
    /// Kala Sarpa (a modern belief) and whether it is formed.
    pub kala_sarpa: (bool, Yoga),
    /// When Sade Sati next begins, or ends while it runs (DD-MM-YYYY); empty beyond 40 years.
    pub sade_sati_change: String,
    pub key_yogas: Vec<Yoga>,
}

/// Kemadruma and its cancellation; the 2nd and 12th from the Moon as houses from the lagna, with the planets from Mars
/// to Saturn there.
#[derive(Debug, Serialize)]
pub struct Kemadruma {
    pub on: bool,
    pub broken: bool,
    pub rule: Yoga,
    pub bhanga: Option<Yoga>,
    pub h2: u8,
    pub h12: u8,
    pub p2: Vec<&'static str>,
    pub p12: Vec<&'static str>,
}

/// engine_rs::avakhada row: en is an id for sign_lord/star_lord ("mars") and sign ("aries"); hi empty there.
#[derive(Debug, Serialize)]
pub struct Avakhada {
    pub id: &'static str,
    pub en: String,
    pub hi: String,
    pub source: &'static str,
}

/// The panchang at birth, as glossary keys: vara 0 = Sunday, tithi 1-30, paksha id, nakshatra 0-26, yoga 1-27,
/// karana id; sunrise/sunset as HH:MM on the place's clock.
#[derive(Debug, Serialize)]
pub struct BirthPanchang {
    pub vara: usize,
    pub tithi: usize,
    pub paksha: &'static str,
    pub nakshatra: usize,
    pub yoga: usize,
    pub karana: String,
    pub sunrise: String,
    pub sunset: String,
    pub zone: String,
}

/// Gochara on the report date (PD 26.3-8, vedha PD): house from the Moon and the lagna, and the verdict.
#[derive(Debug, Serialize)]
pub struct TransitRow {
    pub id: &'static str,
    pub sign: u8,
    pub deg: f64,
    pub retro: bool,
    pub from_moon: u8,
    pub from_lagna: u8,
    pub status: &'static str,
}

#[derive(Debug, Serialize)]
pub struct Transit {
    pub date: String,
    pub rows: Vec<TransitRow>,
}

/// A koota value: ("sign", "0"), ("nak", "5"), ("graha", "mars") or ("word", "horse") for the labels' kv_ keys.
pub type KVal = (&'static str, String);

#[derive(Debug, Serialize)]
pub struct Koota {
    pub id: &'static str,
    pub groom: KVal,
    pub bride: KVal,
    pub points: f64,
    pub max: f64,
}

#[derive(Debug, Serialize)]
pub struct Manglik {
    pub house: usize,
    pub in_houses: bool,
    pub present: bool,
    pub relief: Vec<&'static str>,
}

/// Matchmaking as engine_rs::matchmaking gives it (the app's MatchView): `native_is_groom` by the two charts' sex.
#[derive(Debug, Serialize)]
pub struct Match {
    pub native_is_groom: bool,
    pub partner_lagna: Body,
    pub partner_planets: Vec<Body>,
    /// (sign, nakshatra, pada) of the groom's and the bride's Moon.
    pub moons: [(usize, usize, usize); 2],
    pub kootas: Vec<Koota>,
    pub total: f64,
    pub auspicious: bool,
    /// (dosha, cancellation reasons (labels' why_ keys), citation); no reasons = not cancelled.
    pub doshas: Vec<(&'static str, Vec<String>, String)>,
    pub notes: Vec<&'static str>,
    pub manglik: Option<[Manglik; 2]>,
    pub manglik_cancelled: bool,
    pub manglik_dosha: bool,
    pub dashakoota_agreements: usize,
    pub dashakoota_pass: bool,
}

const ENGINE: &str = "engine_rs 0.1.0, Swiss Ephemeris 2.10.03"; // shortcut: literal; read engine_info() once it exists
const BRIEF_YOGAS: usize = 12;

macro_rules! yogas { ($($f:literal),*) => { [$(include_str!(concat!("../../content/yogas/", $f))),*] } }
static YOGA_FILES: [&str; 22] = yogas!(
    "adawal_secondary.yaml",
    "bphs_arishta.yaml",
    "bphs_daridra.yaml",
    "bphs_dhana.yaml",
    "bphs_lunar.yaml",
    "bphs_nabhasa.yaml",
    "bphs_other.yaml",
    "bphs_pravrajya.yaml",
    "bphs_raja_jaimini.yaml",
    "bphs_raja.yaml",
    "dvigraha.yaml",
    "lunar_bj.yaml",
    "lunar_solar.yaml",
    "mahapurusha.yaml",
    "nabhasa.yaml",
    "phaladeepika_named.yaml",
    "phaladeepika.yaml",
    "pravrajya.yaml",
    "raja_bj.yaml",
    "raja_dhana.yaml",
    "raman_secondary.yaml",
    "saravali_conjunctions.yaml"
);

pub(crate) fn to_json(y: &yaml_rust2::Yaml) -> Value {
    use yaml_rust2::Yaml as Y;
    match y {
        Y::Real(s) => s.parse::<f64>().map_or(Value::Null, Value::from),
        Y::Integer(i) => Value::from(*i),
        Y::String(s) => Value::from(s.clone()),
        Y::Boolean(b) => Value::from(*b),
        Y::Array(a) => Value::Array(a.iter().map(to_json).collect()),
        Y::Hash(h) => Value::Object(
            h.iter().map(|(k, v)| (k.as_str().map_or_else(|| format!("{k:?}"), String::from), to_json(v))).collect(),
        ),
        _ => Value::Null,
    }
}

/// Every shipped yoga rule as JSON (the engine's rule format).
pub fn yoga_rules() -> Vec<Value> {
    YOGA_FILES
        .iter()
        .flat_map(|f| {
            let docs = yaml_rust2::YamlLoader::load_from_str(f).expect("content/yogas parses");
            docs.iter().flat_map(|d| to_json(d).as_array().cloned().unwrap_or_default()).collect::<Vec<_>>()
        })
        .collect()
}

/// A yoga rule in `lang`.
fn yoga(r: &Value, lang: &str) -> Yoga {
    let s = |v: &Value, k: &str| v[k].as_str().unwrap_or_default().to_string();
    let b = |v: &Value, k: &str| v[k].as_bool().unwrap_or(false);
    // Hindi only as the rule file gives it (name_hi/text_hi); never made up here
    let hi = lang == "hi" && !s(r, "name_hi").is_empty() && !s(r, "text_hi").is_empty();
    let mut y = Yoga {
        id: s(r, "id"),
        name: s(r, if hi { "name_hi" } else { "name" }),
        text: s(r, if hi { "text_hi" } else { "text" }),
        category: label(&format!("cat_{}", s(r, "category")), lang),
        affliction: ["arishta", "daridra", "inauspicious"].contains(&s(r, "category").as_str()),
        sources: r["source"].as_array().map_or(vec![], |a| {
            // one citation once: several source entries of a rule can shorten to the same "Brihat Jataka 14.1"
            let mut v: Vec<String> = vec![];
            for c in a.iter().map(|x| cite_in(citation(&s(x, "book"), &s(x, "ref")), lang)) {
                if !v.contains(&c) {
                    v.push(c)
                }
            }
            v
        }),
        classical: b(r, "classical"),
        primary: s(r, "tier") == "primary",
        sensitive: b(r, "sensitive"),
        broad: b(r, "broad"),
        draft: hi && s(r, "hi_status") == "draft",
        english: lang == "hi" && !hi,
    };
    // "(PD twelve-bhava scheme ...)" in rule names: the book's name, not our abbreviation
    y.name = y.name.replace("(PD ", &format!("({} ", label("book_pd", if y.english { "en" } else { lang })));
    y
}

/// 23°51′11″ (truncated to the second, as on screen).
pub fn dms(x: f64) -> String {
    let s = (x * 3600.0 + 1e-9).floor() as i64;
    format!("{}°{:02}′{:02}″", s / 3600, s / 60 % 60, s % 60)
}

/// A report label (templates/labels.yaml) in `lang`; English when it has none, the key when it is missing.
pub fn label(key: &str, lang: &str) -> String {
    static L: LazyLock<yaml_rust2::Yaml> =
        LazyLock::new(|| yaml_rust2::YamlLoader::load_from_str(crate::LABELS).unwrap().remove(0));
    let e = &L[key];
    e[lang].as_str().or(e["en"].as_str()).unwrap_or(key).to_string()
}

/// A citation for readers: "Phaladeepika 6.5". Drops a remark in a closing parenthesis ("(effects 6.45)"; a verse
/// number such as "(6.21)" stays) and, for a modern book, the title after the author ("B.V. Raman, Hindu Predictive
/// Astrology" -> "B.V. Raman"). Same as bookOf and refOf in app/lib/views/rules/labels.dart.
pub fn citation(book: &str, r: &str) -> String {
    let book = book.split(',').next().unwrap_or_default().trim();
    let words = |s: &str| s.as_bytes().windows(4).any(|w| w.iter().all(u8::is_ascii_lowercase));
    let r = match r.find(" (") {
        Some(i) if r.trim_end().ends_with(')') && words(&r[i..]) => &r[..i],
        _ => r,
    };
    [book, r.trim()].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join(" ")
}

/// A citation with its book named in `lang` where labels.yaml has that name (book_*): "Phaladeepika 26.3" ->
/// "फलदीपिका 26.3", "B.V. Raman ch. XX p. 110" -> "बी.वी. रमन अ. XX पृ. 110". The numbers stay, the words around
/// them (ch., p., v., item, Mishra numbering) follow `lang`; other books stay as written. Same as bookIn in
/// app/lib/views/rules/labels.dart.
pub fn cite_in(c: String, lang: &str) -> String {
    const BOOKS: [(&str, &str); 14] = [
        ("Brihat Parashara Hora Shastra", "book_bphs"),
        ("Phaladeepika", "book_pd"),
        ("Brihat Jataka", "book_bj"),
        ("Surya Siddhanta", "book_ss"),
        ("Muhurta Chintamani", "book_mc"),
        ("B.V. Raman", "book_raman"),
        ("Brihat Samhita", "book_bs"),
        ("Saravali", "book_sar"),
        ("Laghu Parashari", "book_lp"),
        ("Jataka Parijata", "book_jp"),
        ("Adawal", "book_adawal"),
        ("Monier-Williams", "book_mw"),
        ("Sewell and Dikshit", "book_sd"),
        ("P.V.R. Narasimha Rao", "book_pvr"),
    ];
    match BOOKS.iter().find(|(en, _)| c.starts_with(en)) {
        Some((en, key)) => {
            let l = |k| label(k, lang);
            let r = c[en.len()..]
                .replace("(Mishra numbering)", &format!("({})", l("ref_mishra")))
                .replace("ch.", &l("ref_ch"))
                .replace(" pp. ", &format!(" {} ", l("ref_p")))
                .replace(" p. ", &format!(" {} ", l("ref_p")))
                .replace(" item ", &format!(" {} ", l("ref_item")));
            let r = match r.strip_prefix(" v.") {
                Some(v) => format!(" {}{v}", l("ref_v")),
                None => r,
            };
            format!("{}{r}", l(key))
        }
        None => c,
    }
}

/// The app's zoneAbbr (app/lib/ui/format.dart), so a report names a zone as the screen does: "Asia/Kolkata (IST)" ->
/// IST, "Asia/Kolkata (+0630)" -> UTC+06:30, LMT, "Indian Standard Time" -> IST, else the name without its note.
pub fn zone_abbr(name: &str, offset: i64) -> String {
    let open = name.trim_end().strip_suffix(')').and_then(|s| s.rfind('(').map(|i| (i, &s[i + 1..])));
    let paren = open.map(|o| o.1);
    let all = |s: &str, f: fn(char) -> bool| s.chars().all(f);
    if name.starts_with("LMT") || name.starts_with("Local mean time") {
        return "LMT".into();
    }
    if name == "Indian Standard Time" {
        return "IST".into();
    }
    if let Some(p) = paren.filter(|p| (2..=5).contains(&p.len()) && all(p, |c| c.is_ascii_uppercase())) {
        return p.into();
    }
    let signed = paren.is_some_and(|p| {
        p.len() >= 3 && p.len() <= 5 && p.starts_with(['+', '-']) && all(&p[1..], |c| c.is_ascii_digit())
    });
    if signed || name.contains('/') && paren.is_none() {
        return format!("UTC{}", atlas::fmt_offset(offset));
    }
    open.map_or(name, |o| name[..o.0].trim_end()).to_string()
}

/// The place (with its IANA zone) and the fixed offset to fall back on.
type Clock = (Option<atlas::Place>, Option<i64>);

/// `jd` on the place's wall clock, else on the typed fixed offset, else UT, as the app's atPlace:
/// (DD-MM-YYYY, HH:MM, zone abbreviation, UT offset in seconds).
fn local_date(jd: f64, clock: &Clock) -> (String, String, String, i64) {
    let utc = atlas::utc_from_jd(jd);
    let (t, zone) = match (clock.0.as_ref().and_then(|p| atlas::from_ut(utc, p, None).ok()), clock.1) {
        (Some(r), _) => (r.reading.local, zone_abbr(&r.reading.zone_name, r.reading.offset)),
        (None, Some(off)) => (utc + off, format!("UTC{}", atlas::fmt_offset(off))),
        (None, None) => (utc, "UT".into()),
    };
    let (y, m, d, h, mi, _) = atlas::ymdhms(t);
    (format!("{d:02}-{m:02}-{y:04}"), format!("{h:02}:{mi:02}"), zone, t - utc)
}

fn body(id: &'static str, lon: f64, retro: bool, lagna_sign: u8, dignity: &'static str) -> Body {
    let l = core::lords(lon);
    Body {
        id,
        lon,
        sign: l.sign,
        deg: lon.rem_euclid(30.0),
        retro,
        nakshatra: l.nakshatra,
        pada: l.pada,
        sign_lord: l.sign_lord,
        star_lord: l.star_lord,
        sub_lord: l.sub_lord,
        subsub_lord: l.subsub_lord,
        house: (l.sign + 12 - lagna_sign) % 12 + 1,
        dignity,
    }
}

/// Computes everything a report shows. Errors are plain messages for the UI.
pub fn build(spec: Spec) -> Result<Report, String> {
    use core::jaimini::Pos;
    if !(-90.0..=90.0).contains(&spec.lat) || !(-180.0..=180.0).contains(&spec.lon) {
        return Err("latitude/longitude out of range".into());
    }
    if !["en", "hi", "ta"].contains(&spec.lang.as_str()) {
        return Err("lang: en, hi or ta".into());
    }
    if !["north", "south", "east"].contains(&spec.chart_style.as_str()) {
        return Err("chart_style: north, south or east".into());
    }
    if !MODELS.iter().any(|m| m.0 == spec.model) {
        return Err("model: brief, technical, kp, match or traditional".into());
    }
    if let Some(p) = spec.pages.iter().find(|p| !PAGES.contains(&p.as_str())) {
        return Err(format!("unknown page {p}"));
    }
    if !["a4", "us-letter", "a5"].contains(&spec.paper.as_str()) {
        return Err("paper: a4, us-letter or a5".into());
    }
    if !["plain", "traditional", "saffron"].contains(&spec.theme.as_str()) {
        return Err("theme: plain, traditional or saffron".into());
    }
    let page = |p: &str| spec.pages.iter().any(|x| x == p);
    if page("match") && spec.partner.is_none() {
        return Err("the match page needs a partner chart".into());
    }
    let aya = Ayanamsa::parse(&spec.ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let year = dasha::Year::parse(&spec.dasha_year)?;
    let (jd, lat, lon) = (spec.jd_ut, spec.lat, spec.lon);

    let c = core::chart_node(jd, lat, lon, aya, spec.true_node)?;
    let asc = c.cusps[0].lon;
    let ls = core::lords(asc).sign;
    let lons9: [f64; 9] = std::array::from_fn(|i| c.planets[i].lon);
    let dig = |i: usize| if i < 7 { core::shadbala::dignity(i, 1, &lons9, true) } else { "" };
    let planets: Vec<Body> =
        c.planets.iter().enumerate().map(|(i, b)| body(b.name, b.lon, b.retro, ls, dig(i))).collect();

    let mut vargas = vec![];
    for n in core::vargas::NUMBERS {
        let cells = std::iter::once(asc)
            .chain(lons9)
            .map(|l| core::vargas::varga(l, n, "bphs").map(|v| VCell { sign: v.sign, lord: v.lord }))
            .collect::<Result<_, _>>()?;
        vargas.push(Varga { id: format!("D{n}"), cells });
    }

    let t = dasha::dasha_timeline(lons9[1], jd, "vimshottari", 2, &year, "longitude", 1)?;
    let place = spec.tz.as_ref().map(|tz| atlas::Place {
        id: 0,
        name: String::new(),
        admin1: None,
        admin2: None,
        country: None,
        lat,
        lon,
        elevation: None,
        population: 0,
        tz: tz.clone(),
        matched: None,
        name_hi: None,
        admin1_hi: None,
    });
    let clock: Clock = (place, spec.offset_s);
    let zones = RefCell::new(Vec::<String>::new());
    let date = |jd: f64| {
        let (d, _, z, _) = local_date(jd, &clock);
        if !zones.borrow().contains(&z) {
            zones.borrow_mut().push(z)
        }
        d
    };
    fn period(p: &dasha::Period, date: &dyn Fn(f64) -> String, deep: bool) -> Period {
        Period {
            lord: p.lord,
            start: date(p.start_jd),
            end: date(p.end_jd),
            start_jd: p.start_jd,
            end_jd: p.end_jd,
            sub: if deep { p.sub.iter().map(|s| period(s, date, true)).collect() } else { vec![] },
        }
    }
    let current = dasha::current_periods(&t.periods, spec.now_jd).iter().map(|p| period(p, &date, false)).collect();
    let periods = t.periods.iter().map(|p| period(p, &date, true)).collect();
    let dashas = Dashas {
        system: "vimshottari",
        balance_years: t.balance_years,
        zone: zones.borrow().join("/"),
        current,
        periods,
    };

    // Shadbala on the chart's ayanamsa and node (the default chart under Lahiri); stated in the provenance.
    let sc = core::shadbala::chart_with(jd, lat, lon, "surya_siddhanta", aya, spec.true_node)?;
    let st = core::shadbala::shadbala(&sc, &Default::default());
    let shadbala = st
        .iter()
        .enumerate()
        .map(|(i, s)| Strength {
            id: core::PLANETS[i],
            sthana: s.sthana,
            dig: s.dig,
            kala: s.kala,
            cheshta: s.cheshta,
            naisargika: s.naisargika,
            drik: s.drik,
            total: s.total,
            rupas: s.rupas,
            required: s.required,
            strong: s.strong,
        })
        .collect();

    // Ashtakavarga and yogas on the chart's ayanamsa and node, as the app's screens compute them
    let signs = core::ashtakavarga::chart_signs(jd, lat, lon, aya)?;
    let bav = (0..7)
        .map(|p| Ok((core::PLANETS[p], core::ashtakavarga::bav(&signs, p, "bphs")?)))
        .collect::<Result<_, String>>()?;
    let ashtakavarga = Ashtakavarga { bav, sav: core::ashtakavarga::sav(&signs, "bphs")? };

    // KP: KP New + Placidus whatever the chart's ayanamsa, as KP prescribes.
    let k = core::chart_node(jd, lat, lon, Ayanamsa::KpNew, spec.true_node)?;
    // the app's defaults: KSK order, sign aspects, CRC sunrise
    let rp = core::chart_node(spec.now_jd, lat, lon, Ayanamsa::KpNew, spec.true_node)?;
    let (ruling, rejected) = core::kp::ruling_planets(&rp, "ksk", "sign", "crc")?;
    let kls = k.cusps[0].lords.sign;
    let kp = Kp {
        cusps: k.cusps.iter().map(|x| body("cusp", x.lon, false, kls, "")).collect(),
        planets: k.planets.iter().map(|b| body(b.name, b.lon, b.retro, kls, "")).collect(),
        significators: (1..=12)
            .map(|h| core::kp::significators(&k, h, false, "ksk", "sign"))
            .collect::<Result<_, _>>()?,
        strong: core::kp::strong_without_tenants(&k),
        rp_at: {
            let (d, t, z, _) = local_date(spec.now_jd, &clock);
            format!("{d} {t} {z}")
        },
        ruling,
        rejected,
    };

    // Yogas: whole-sign rules on the rasi chart, with shadbala's strong/weak and day birth.
    let pos = |l: f64| Pos { sign: (l / 30.0) as usize % 12, deg: l.rem_euclid(30.0) };
    let lc = &c;
    let rc = core::rules::RChart {
        lagna: Some(pos(lc.cusps[0].lon)),
        // only the sign of the speed is read (retrograde)
        planets: lc.planets.iter().map(|b| (b.name, pos(b.lon), Some(if b.retro { -1.0 } else { 1.0 }))).collect(),
        sex: spec.sex.clone(),
        sun_above_horizon: Some(sc.sunrise <= jd && jd < sc.sunset),
        strong: Some(st.iter().enumerate().map(|(i, s)| (core::PLANETS[i], s.strong)).collect()),
        ..Default::default()
    };
    let rules = yoga_rules();
    let (fired, skipped) = core::rules::find_yogas(&rc, &rules)?;
    let lang = spec.lang.as_str();
    let all: Vec<Yoga> =
        rules.iter().filter(|r| fired.iter().any(|f| r["id"] == f.as_str())).map(|r| yoga(r, lang)).collect();
    let n_fired = all.len();
    let mut key = all.clone();
    key.retain(|y| (spec.include_sensitive || !y.sensitive) && (spec.include_broad || !y.broad));
    key.sort_by_key(|y| !y.primary); // stable: primary-tier first, file order kept
    key.truncate(BRIEF_YOGAS);
    // a client list opens with what is good: the same yogas, the afflictions after (stable)
    key.sort_by_key(|y| y.affliction);

    let l = |k: &str| label(k, lang);
    let year = l(&format!("year_{}", dasha::canonical_year(&spec.dasha_year)));
    let items = [
        ("ayanamsa", format!("{} ({})", l(&format!("aya_{}", spec.ayanamsa)), dms(c.ayanamsa))),
        ("node", l(if spec.true_node { "node_true" } else { "node_mean" })),
        ("houses", l("houses_v")),
        ("dasha", l("dasha_v").replace("{year}", &year)),
        ("vargas", format!("{} 6.5-41", l("book_bphs"))),
        ("shadbala", l("shadbala_v").replace("{aya}", &l(&format!("aya_{}", spec.ayanamsa)))),
        ("ashtakavarga", format!("{} 66; {}", l("book_bphs"), l(&format!("aya_{}", spec.ayanamsa)))),
        ("kp", l("kp_v")),
        (
            "yogas",
            l("yogas_v")
                .replace("{n}", &rules.len().to_string())
                .replace("{f}", &n_fired.to_string())
                .replace("{s}", &skipped.len().to_string()),
        ),
        ("birth", format!("JD {:.6} UT, {:.4}, {:.4}", jd, lat, lon)),
        // versions only here, in the technical appendix (not in the client brief)
        ("software", format!("{ENGINE}; report_rs {}, Typst 0.15.1", env!("CARGO_PKG_VERSION"))),
    ];
    let provenance =
        Provenance { items: items.into_iter().map(|(k, v)| (k.to_string(), l(&format!("prov_{k}")), v)).collect() };
    let (has_logo, has_signature) = (!spec.practice_logo.is_empty(), !spec.practice_signature.is_empty());
    let has_wordmark = !spec.practice_wordmark.is_empty();

    // The pages that need more than the chart: the engine's Moon-based tables (the app's same calls).
    let schart = |c: &core::Chart| core::jaimini::SChart {
        lagna: pos(c.cusps[0].lon),
        planets: c.planets.iter().map(|b| (b.name, pos(b.lon))).collect(),
    };
    let moon = core::matchmaking::moon(&schart(&c));
    let avakhada = if page("avakhada") {
        core::avakhada::avakhada(&moon)
            .into_iter()
            .map(|(id, en, hi, source)| Avakhada { id, en, hi, source })
            .collect()
    } else {
        vec![]
    };
    let panchang = if page("panchang") { Some(birth_panchang(jd, lat, lon, &clock, aya)?) } else { None };
    let bhava_chalit = if page("bhava_chalit") {
        let (m, s) = core::shadbala::sripati(jd, lat, lon, aya)?;
        Some(BhavaChalit {
            madhya_signs: m.iter().map(|x| (x / 30.0) as u8 % 12).collect(),
            bhavas: std::iter::once(1).chain(lons9.iter().map(|&x| core::shadbala::bhava_of(x, &s))).collect(),
            madhyas: m.to_vec(),
            sandhis: s.to_vec(),
        })
    } else {
        None
    };
    let transit = if page("transit") {
        let now = core::chart_node(spec.now_jd, lat, lon, aya, spec.true_node)?;
        let natal: core::ashtakavarga::Signs =
            std::array::from_fn(|i| if i < 7 { c.planets[i].lords.sign as usize } else { ls as usize });
        let rows = core::transits::transits(&natal, spec.now_jd, aya, spec.true_node, "bphs", "pd")?;
        Some(Transit {
            date: local_date(spec.now_jd, &clock).0,
            rows: rows
                .iter()
                .zip(&now.planets)
                .map(|(r, b)| TransitRow {
                    id: b.name,
                    sign: b.lords.sign,
                    deg: b.lon.rem_euclid(30.0),
                    retro: b.retro,
                    from_moon: r.g.house,
                    from_lagna: (b.lords.sign + 12 - ls) % 12 + 1,
                    status: r.g.status,
                })
                .collect(),
        })
    } else {
        None
    };
    // every reading, its sources in the report language (the "phal" and "explain" pages)
    let readings = if page("phal") || page("explain") {
        let mut p = crate::phal::phal(&rc, &t.periods, spec.now_jd, 2, &date, Some((aya, spec.true_node)))?;
        for r in p.groups.iter_mut().flat_map(|g| g.intro.iter_mut().chain(g.readings.iter_mut())) {
            r.sources = std::mem::take(&mut r.sources).into_iter().map(|c| cite_in(c, &spec.lang)).collect();
        }
        Some(p)
    } else {
        None
    };
    let phal = match (&readings, page("phal")) {
        (Some(p), true) => {
            let mut p = p.clone();
            if !spec.include_sensitive {
                for g in &mut p.groups {
                    g.readings.retain(|r| !r.sensitive)
                }
            }
            if !spec.phal_full {
                crate::phal::summarize(&mut p, PHAL_SUMMARY)
            }
            Some(p)
        }
        _ => None,
    };
    let explain = match (&readings, page("explain")) {
        (Some(p), true) => {
            let fired_rule = |id: &str| -> Result<(bool, Yoga), String> {
                let r = rules.iter().find(|r| r["id"] == id).ok_or(format!("no yoga rule {id}"))?;
                Ok((fired.iter().any(|f| f == id), yoga(r, lang)))
            };
            let ids: Vec<(&str, bool)> = all.iter().map(|y| (y.id.as_str(), y.sensitive)).collect();
            let sel = crate::phal::select(&p.groups, &ids, spec.include_sensitive);
            // Kemadruma: the 2nd and 12th from the Moon, the planets from Mars to Saturn there
            let ms = planets[1].sign as usize;
            let at = |d: usize| -> Vec<&'static str> {
                planets[2..7].iter().filter(|b| b.sign as usize == (ms + d) % 12).map(|b| b.id).collect()
            };
            let house = |d: usize| ((ms + d + 12 - ls as usize) % 12 + 1) as u8;
            let (k, kb) = (fired_rule("kemadruma")?, fired_rule("kemadruma_bhanga")?);
            let kemadruma = Kemadruma {
                on: k.0,
                broken: k.0 && kb.0,
                rule: k.1,
                bhanga: (k.0 && kb.0).then_some(kb.1),
                h2: house(1),
                h12: house(11),
                p2: at(1),
                p12: at(11),
            };
            let saturn = p.groups.iter().find(|g| g.kind == "gochar" && g.planet == "saturn");
            let change = match saturn {
                Some(g) => core::transits::sade_sati_change(ms, g.house, spec.now_jd, aya, spec.true_node)?,
                None => None,
            };
            let heading = |g: &crate::phal::Group| {
                ["lagna", "nakshatra", "maha", "antar"].contains(&g.kind)
                    || g.kind == "planet" && g.planet == "moon"
                    || g.kind == "gochar" && ["saturn", "jupiter", "rahu", "ketu"].contains(&g.planet.as_str())
            };
            Some(Explain {
                uncertain: matches!(spec.accuracy.as_deref(), Some("C" | "DD")),
                groups: p
                    .groups
                    .iter()
                    .filter(|g| heading(g))
                    .map(|g| crate::phal::Group { intro: None, readings: vec![], ..g.clone() })
                    .collect(),
                shown: sel.cuts.into_iter().map(|c| (c.key, c.shown)).collect(),
                manglik: core::matchmaking::manglik(&schart(&c)).map(|x| Manglik {
                    house: x.house,
                    in_houses: x.in_houses,
                    present: x.present,
                    relief: x.benefic_relief.clone(),
                }),
                kemadruma,
                kala_sarpa: fired_rule("kala_sarpa")?,
                sade_sati_change: change.map(&date).unwrap_or_default(),
                key_yogas: sel.key_yogas.iter().filter_map(|id| all.iter().find(|y| &y.id == id).cloned()).collect(),
            })
        }
        _ => None,
    };
    let matching = match (&spec.partner, page("match")) {
        (Some(p), true) => Some(matching(&spec, p, aya, &schart)?),
        _ => None,
    };
    Ok(Report {
        has_logo,
        has_wordmark,
        has_signature,
        ayanamsa_value: c.ayanamsa,
        lagna: body("lagna", asc, false, ls, ""),
        planets,
        vargas,
        dashas,
        shadbala,
        ashtakavarga,
        kp,
        yogas_omitted: n_fired - key.len(),
        yogas: all,
        key_yogas: key,
        yogas_not_computable: skipped.len(),
        provenance,
        avakhada,
        panchang,
        bhava_chalit,
        transit,
        matching,
        phal,
        explain,
        spec,
    })
}

/// The panchang running at birth (the Hindu day starts at sunrise), as the app's birth_panchang.
fn birth_panchang(jd: f64, lat: f64, lon: f64, clock: &Clock, aya: Ayanamsa) -> Result<BirthPanchang, String> {
    use core::panchang as pc;
    let (.., zone, off) = local_date(jd, clock);
    let tz = off as f64 / 3600.0;
    let day = |back: f64| {
        let (y, m, d, _) = core::revjul(jd + tz / 24.0 - back);
        pc::panchang(y, m, d, lat, lon, tz, "crc", "brihat_samhita", false, "amanta", aya)
    };
    let mut p = day(0.0)?;
    if jd < p.sunrise {
        p = day(1.0)?;
    } // before sunrise: still the previous Hindu day
    let at = |s: &[pc::Segment]| s.iter().position(|x| x.start <= jd && jd < x.end).unwrap_or(0);
    let ti = at(&p.tithi);
    let hm = |t: f64| local_date(t, clock).1;
    Ok(BirthPanchang {
        vara: p.vara.0 - 1,
        tithi: p.tithi[ti].number,
        paksha: p.paksha[ti],
        nakshatra: p.nakshatra[at(&p.nakshatra)].number - 1,
        yoga: p.yoga[at(&p.yoga)].number,
        karana: p.karana[at(&p.karana)].name.to_lowercase(),
        sunrise: hm(p.sunrise),
        sunset: hm(p.sunset),
        zone,
    })
}

/// Ashtakoota and the rest for the native and the partner, as the app's match_charts (same engine calls, same
/// citations): groom and bride by sex, the native as groom when that does not decide it.
fn matching(
    spec: &Spec, p: &Partner, aya: Ayanamsa, schart: &dyn Fn(&core::Chart) -> core::jaimini::SChart,
) -> Result<Match, String> {
    use core::matchmaking as mm;
    if !(-90.0..=90.0).contains(&p.lat) || !(-180.0..=180.0).contains(&p.lon) {
        return Err("partner latitude/longitude out of range".into());
    }
    let pc = core::chart_node(p.jd_ut, p.lat, p.lon, aya, spec.true_node)?;
    let native_is_groom = !(spec.sex.as_deref() == Some("female") || p.sex.as_deref() == Some("male"));
    // the app's match_charts uses the mean-node chart; so does this (nodes do not enter the kootas or Manglik)
    let (nc, pt) =
        (schart(&core::chart(spec.jd_ut, spec.lat, spec.lon, aya)?), schart(&core::chart(p.jd_ut, p.lat, p.lon, aya)?));
    let (gc, bc) = if native_is_groom { (&nc, &pt) } else { (&pt, &nc) };
    let m = mm::match_charts(gc, bc);
    let (g, b) = (m.groom, m.bride);
    let word = |w: &str| ("word", w.to_lowercase());
    const VARNA: [&str; 4] = ["shudra", "vaishya", "kshatriya", "brahmin"];
    const YONI: [&str; 14] = [
        "horse", "buffalo", "lion", "elephant", "sheep", "monkey", "mongoose", "serpent", "deer", "dog", "cat", "rat",
        "tiger", "cow",
    ];
    const GANA: [&str; 3] = ["deva", "manushya", "rakshasa"];
    const NADI: [&str; 3] = ["adi", "madhya", "antya"];
    let val = |i: usize, x: &mm::Moon| -> KVal {
        match i {
            0 => word(VARNA[mm::VARNA_RANK[x.sign] as usize]),
            1 | 6 => ("sign", x.sign.to_string()),
            2 => ("nak", x.nak.to_string()),
            3 => word(YONI[mm::YONI[x.nak] as usize]),
            4 => ("graha", core::SIGN_LORDS[x.sign].into()),
            5 => word(GANA[mm::GANA[x.nak] as usize]),
            _ => word(NADI[mm::NADI[x.nak] as usize]),
        }
    };
    let e = &m.exceptions;
    // the citations of the app's match_charts (MC 6.32, 6.33a/b, 6.36)
    let doshas = e
        .doshas
        .iter()
        .map(|d| {
            let why = e.cancel.iter().find(|c| c.0 == *d).map(|c| c.1.clone());
            let cite = format!(
                "{} {}",
                label("book_mc", &spec.lang),
                match *d {
                    "bhakoot" => "6.32",
                    "graha_maitri" => "6.33b",
                    "gana" if why.as_deref().is_some_and(|w| w.contains("friends")) => "6.33a",
                    _ => "6.36",
                }
            );
            // the engine's reason words (matchmaking::exceptions), longest first so a shorter one never matches inside
            const WHY: [(&str, &str); 9] = [
                ("navamsa lords friends (their strength not checked)", "why_navamsa_unchecked"),
                ("same sign, different star", "why_same_sign"),
                ("same star, different sign", "why_same_star"),
                ("bride's sign vashya to groom's", "why_vashya"),
                ("navamsa lords friends", "why_navamsa"),
                ("tara good both ways", "why_tara"),
                ("sign lords friends", "why_sign_lords"),
                ("good bhakoot", "why_good_bhakoot"),
                ("one lord", "why_one_lord"),
            ];
            let keys = why.map_or(vec![], |mut w| {
                WHY.iter()
                    .filter_map(|(t, k)| {
                        w.find(t).map(|i| {
                            w.replace_range(i..i + t.len(), "");
                            k.to_string()
                        })
                    })
                    .collect()
            });
            (*d, keys, cite)
        })
        .collect();
    let man = |x: &mm::Manglik| Manglik {
        house: x.house,
        in_houses: x.in_houses,
        present: x.present,
        relief: x.benefic_relief.clone(),
    };
    let pls = pc.cusps[0].lords.sign;
    Ok(Match {
        native_is_groom,
        partner_lagna: body("lagna", pc.cusps[0].lon, false, pls, ""),
        partner_planets: pc.planets.iter().map(|b| body(b.name, b.lon, b.retro, pls, "")).collect(),
        moons: [(g.sign, g.nak, g.pada), (b.sign, b.nak, b.pada)],
        kootas: (0..8)
            .map(|i| Koota {
                id: mm::KOOTAS[i],
                groom: val(i, &g),
                bride: val(i, &b),
                points: m.kootas[i],
                max: (i + 1) as f64,
            })
            .collect(),
        total: m.total,
        auspicious: m.auspicious,
        doshas,
        notes: e.notes.clone(),
        manglik: m.manglik.as_ref().map(|x| [man(&x.0), man(&x.1)]),
        manglik_cancelled: m.manglik.as_ref().is_some_and(|x| x.2),
        manglik_dosha: m.manglik.as_ref().is_some_and(|x| x.3),
        dashakoota_agreements: m.dashakoota.agreements,
        dashakoota_pass: m.dashakoota.pass,
    })
}
