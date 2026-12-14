//! Bridge API for the Yogas & readings browser and Matchmaking. The shipped rule set (content/yogas,
//! content/interpretations) and the glossary are compiled in by build.rs; nothing is read at run time.
use core::jaimini::{Pos, SChart};
use core::{matchmaking as mm, rules};
use engine_rs as core;
use serde_json::{json, Value};
use std::collections::BTreeSet;
use std::sync::OnceLock;
use yaml_rust2::{Yaml, YamlLoader};

mod content {
    include!(concat!(env!("OUT_DIR"), "/content.rs"));
}

/// A birth moment: UT date and hour, latitude (north +) and longitude (east +).
pub struct Birth {
    pub year: i32,
    pub month: i32,
    pub day: i32,
    pub hour_ut: f64,
    pub lat: f64,
    pub lon: f64,
}

fn jd(b: &Birth) -> Result<f64, String> {
    if !(-90.0..=90.0).contains(&b.lat) || !(-180.0..=180.0).contains(&b.lon) {
        return Err("latitude must be -90..90 and longitude -180..180".into());
    }
    Ok(core::julday(b.year, b.month, b.day, b.hour_ut))
}

fn to_json(y: &Yaml) -> Value {
    match y {
        Yaml::Real(s) => json!(s.parse::<f64>().unwrap_or(f64::NAN)),
        Yaml::Integer(i) => json!(i),
        Yaml::String(s) => json!(s),
        Yaml::Boolean(b) => json!(b),
        Yaml::Array(a) => Value::Array(a.iter().map(to_json).collect()),
        Yaml::Hash(h) => Value::Object(
            h.iter()
                .map(|(k, v)| {
                    (
                        match k {
                            Yaml::String(s) => s.clone(),
                            Yaml::Integer(i) => i.to_string(),
                            o => format!("{o:?}"),
                        },
                        to_json(v),
                    )
                })
                .collect(),
        ),
        _ => Value::Null,
    }
}

fn load(src: &str) -> Value {
    to_json(&YamlLoader::load_from_str(src).expect("content yaml")[0])
}

/// Every shipped rule as (is a reading, rule JSON), in file order (yogas, then interpretations).
fn all_rules() -> &'static Vec<(bool, Value)> {
    static R: OnceLock<Vec<(bool, Value)>> = OnceLock::new();
    R.get_or_init(|| {
        content::RULE_FILES
            .iter()
            .flat_map(|(kind, src)| {
                load(src)
                    .as_array()
                    .cloned()
                    .unwrap_or_default()
                    .into_iter()
                    .map(move |r| (*kind == "interpretations", r))
            })
            .collect()
    })
}

/// English glossary label of item i of a group (grahas, rashis, nakshatras ...).
fn gloss(group: &str, i: usize) -> String {
    static G: OnceLock<Value> = OnceLock::new();
    G.get_or_init(|| load(content::GLOSSARY))[group]["items"][i]["en"].as_str().unwrap_or("?").to_string()
}
fn planet_name(p: &str) -> String {
    core::PLANETS.iter().position(|x| *x == p).map_or(p.into(), |i| gloss("grahas", i))
}

// --- Yogas and readings -----------------------------------------------------------------------

pub enum RuleStatus {
    Fired,
    NotFired,
    NotComputable,
    Needs,
}

pub struct RuleSource {
    pub book: String,
    pub reference: String,
}

pub struct RuleItem {
    pub id: String,
    /// true = interpretation rule (content/interpretations), false = named yoga
    pub reading: bool,
    /// yoga name; empty for readings
    pub name: String,
    /// yoga category or reading topic
    pub group: String,
    pub classical: bool,
    pub primary: bool,
    pub verified: bool,
    pub sensitive: bool,
    pub broad: bool,
    pub partial: bool,
    pub needs: Vec<String>,
    pub sources: Vec<RuleSource>,
    pub text: String,
    /// Hindi name and text (empty if missing); hi_draft = translation not yet reviewed
    pub name_hi: String,
    pub text_hi: String,
    pub hi_draft: bool,
    /// "to confirm" note, if any
    pub note: Option<String>,
    pub status: RuleStatus,
    /// why NotComputable / NotFired by yields_to
    pub reason: String,
    /// planet ids the condition names (lord_N resolved from the lagna)
    pub planets: Vec<String>,
    /// houses from the lagna the condition names
    pub houses: Vec<u8>,
}

pub struct RulesOptions {
    /// "male" | "female" | None (native_sex rules are then not fired)
    pub sex: Option<String>,
    /// "8" | "7" | "7_rahu_on_tie"
    pub karaka_scheme: String,
    /// "a12" | "odd_even"
    pub upapada_rule: String,
    /// The chart's ayanamsa (lahiri | raman | kp_new | kp_old) and node.
    pub ayanamsa: String,
    pub true_node: bool,
}

const HOUSE_PRIMS: [&str; 7] = ["house_of", "count", "lord_in", "owns", "association", "exchange", "same_lord"];
const HOUSE_KEYS: [&str; 6] = ["in", "houses", "a", "b", "houses_a", "houses_b"];

fn house_list(v: &Value, hs: &mut BTreeSet<u8>) {
    let g: &[u8] = match v.as_str() {
        Some("kendra") => &[1, 4, 7, 10],
        Some("trikona") => &[1, 5, 9],
        Some("dusthana") => &[6, 8, 12],
        Some("upachaya") => &[3, 6, 10, 11],
        Some("panaphara") => &[2, 5, 8, 11],
        Some("apoklima") => &[3, 6, 9, 12],
        Some("maraka") => &[2, 7],
        _ => &[],
    };
    hs.extend(g);
    hs.extend(v.as_array().into_iter().flatten().filter_map(|x| x.as_u64()).map(|x| x as u8));
}

fn token(s: &str, lagna: usize, ps: &mut BTreeSet<String>, hs: &mut BTreeSet<u8>) {
    if core::PLANETS.contains(&s) {
        ps.insert(s.into());
        return;
    }
    for prefix in ["lord_", "house_"] {
        if let Some(rest) = s.strip_prefix(prefix) {
            let rest = rest.strip_suffix("_from_lagna").unwrap_or(rest);
            if let Ok(n) = rest.parse::<usize>() {
                hs.insert(n as u8);
                if prefix == "lord_" {
                    ps.insert(core::SIGN_LORDS[(lagna + n - 1) % 12].into());
                }
            }
        }
    }
}

/// Planets and lagna-houses a condition names: what the contextual side panel matches on.
fn involved(v: &Value, prim: &str, lagna: usize, ps: &mut BTreeSet<String>, hs: &mut BTreeSet<u8>) {
    match v {
        Value::String(s) => token(s, lagna, ps, hs),
        Value::Array(l) => l.iter().for_each(|x| involved(x, prim, lagna, ps, hs)),
        Value::Object(m) => {
            let from_lagna = m.get("from").is_none_or(|f| f == "lagna");
            for (k, x) in m {
                if let (true, "lord_of", Some(n)) = (from_lagna, k.as_str(), x.as_u64()) {
                    token(&format!("lord_{n}"), lagna, ps, hs);
                } else if from_lagna && HOUSE_PRIMS.contains(&prim) && HOUSE_KEYS.contains(&k.as_str()) {
                    house_list(x, hs);
                } else {
                    involved(x, k, lagna, ps, hs);
                }
            }
        }
        _ => {}
    }
}

fn item(reading: bool, r: &Value, status: RuleStatus, reason: String, lagna: usize) -> RuleItem {
    let s = |k: &str| r[k].as_str().unwrap_or_default().to_string();
    let b = |k: &str| r[k].as_bool().unwrap_or(false);
    let (mut ps, mut hs) = (BTreeSet::new(), BTreeSet::new());
    involved(&r["condition"], "", lagna, &mut ps, &mut hs);
    RuleItem {
        id: s("id"),
        reading,
        name: s("name"),
        group: if reading { s("topic") } else { s("category") },
        classical: r["classical"].as_bool().unwrap_or(true),
        primary: s("tier") == "primary",
        verified: b("verified"),
        sensitive: b("sensitive"),
        broad: b("broad"),
        partial: b("partial"),
        needs: r["needs"].as_array().into_iter().flatten().filter_map(|x| x.as_str().map(String::from)).collect(),
        sources: r["source"]
            .as_array()
            .into_iter()
            .flatten()
            .map(|x| RuleSource {
                book: x["book"].as_str().unwrap_or_default().into(),
                reference: x["ref"].as_str().unwrap_or_default().into(),
            })
            .collect(),
        text: s("text"),
        name_hi: s("name_hi"),
        text_hi: s("text_hi"),
        hi_draft: s("hi_status") != "reviewed",
        note: r["note"].as_str().map(String::from),
        status,
        reason,
        planets: ps.into_iter().collect(),
        houses: hs.into_iter().collect(),
    }
}

/// Every shipped rule with its status for this birth (the chart's ayanamsa and node, whole-sign houses, CRC sunrise:
/// the engine's rule chart). Fired, not fired, not computable (with the reason) and "needs" (engine lacks a primitive).
pub fn chart_rules(birth: Birth, options: RulesOptions) -> Result<Vec<RuleItem>, String> {
    let aya = core::Ayanamsa::parse(&options.ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let mut c = rules::birth_chart(jd(&birth)?, birth.lat, birth.lon, aya, options.true_node)?;
    c.sex = options.sex;
    c.karaka_scheme = Some(options.karaka_scheme);
    c.upapada_rule = Some(options.upapada_rule);
    let all = all_rules();
    let conds: Vec<Value> = all.iter().map(|x| x.1.clone()).collect();
    let (fired, skipped) = rules::find_yogas(&c, &conds)?;
    let lagna = c.lagna.map_or(0, |p| p.sign);
    // A rule that fires but yields to another fired rule (yields_to) is shown as not fired, with the reason.
    let fired_ids: BTreeSet<&str> = fired.iter().map(String::as_str).collect();
    Ok(all
        .iter()
        .map(|(reading, r)| {
            let id = r["id"].as_str().unwrap_or_default();
            let (st, why) = if r.get("needs").is_some() {
                (RuleStatus::Needs, String::new())
            } else if fired_ids.contains(id) {
                (RuleStatus::Fired, String::new())
            } else if let Some((_, why)) = skipped.iter().find(|x| x.0 == id) {
                (RuleStatus::NotComputable, why.clone())
            } else {
                let y: Vec<&str> = r["yields_to"].as_array().into_iter().flatten().filter_map(|x| x.as_str()).collect();
                (RuleStatus::NotFired, if y.is_empty() { String::new() } else { format!("yields to {}", y.join(", ")) })
            };
            item(*reading, r, st, why, lagna)
        })
        .collect())
}

// --- Phal (client readings, content/phal) --------------------------------------------------------

/// One reading: English, the Hindi draft (hi_draft until reviewed), its citations ("BPHS 24.1-2"); `tone`
/// (favourable, challenging, mixed, timing, neutral: the view's groups) and `reason`: the chart facts it applies by.
pub struct PhalReading {
    pub id: String,
    pub topic: String,
    pub text: String,
    pub text_hi: String,
    pub hi_draft: bool,
    pub sensitive: bool,
    pub sources: Vec<String>,
    pub tone: String,
    pub reason: String,
    pub reason_hi: String,
}

/// A heading and its readings, as the report's Readings page groups them. `kind`: "lagna" (sign), "planet" (planet
/// in house, sign), "house" (house, sign; planet: its lord, in lord_house), "maha" (planet: the lord), "antar"
/// (planet in maha's period; current: running now), "nakshatra" (the Moon's: nakshatra 0-26, pada 1-4), "gochar"
/// (planet transiting sign, house from the natal Moon, from start_jd until end_jd, 0 when beyond 1200 days). `intro`: what the house or the dasha is about. `readings` in the
/// layout order: general, supports, watch, timing.
pub struct PhalGroup {
    pub kind: String,
    pub planet: String,
    pub maha: String,
    pub house: u8,
    pub sign: u8,
    pub lord_house: u8,
    pub nakshatra: u8,
    pub pada: u8,
    pub start_jd: f64,
    pub end_jd: f64,
    pub current: bool,
    pub intro: Option<PhalReading>,
    pub readings: Vec<PhalReading>,
    /// Readings left out by the summary cut (0 without one).
    pub more: u32,
}

/// The readings that apply to this birth (report_rs::phal, the same as the PDF's): the chart's ayanamsa and node,
/// whole-sign houses; the running Vimshottari mahadasha and antardasha at `now_jd` (dasha year `year`, balance by the
/// Moon's longitude) and the next two antardashas; the transits at `now_jd`. Sensitive readings are included and flagged.
/// `summary`: the report's summary cut (report_rs::phal::summarize), at most that many readings of each kind per
/// heading, the rest counted in `more`, and of the transits only the slow planets'; None: every reading.
pub fn chart_phal(
    birth: Birth, options: RulesOptions, now_jd: f64, year: String, summary: Option<u32>,
) -> Result<Vec<PhalGroup>, String> {
    let aya = core::Ayanamsa::parse(&options.ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let jd = jd(&birth)?;
    let c = rules::birth_chart(jd, birth.lat, birth.lon, aya, options.true_node)?;
    let moon = core::chart_node(jd, birth.lat, birth.lon, aya, options.true_node)?.planets[1].lon;
    let t = core::dasha::dasha_timeline(moon, jd, "vimshottari", 2, &core::dasha::Year::parse(&year)?, "longitude", 1)?;
    let mut p = report_rs::phal::phal(&c, &t.periods, now_jd, 2, &|_| String::new(), Some((aya, options.true_node)))?;
    if let Some(n) = summary {
        report_rs::phal::summarize(&mut p, n as usize)
    }
    Ok(p.groups
        .into_iter()
        .map(|g| PhalGroup {
            kind: g.kind.into(),
            planet: g.planet,
            maha: g.maha,
            house: g.house,
            sign: g.sign,
            lord_house: g.lord_house,
            nakshatra: g.nakshatra,
            pada: g.pada,
            start_jd: g.start_jd,
            end_jd: g.end_jd,
            current: g.current,
            intro: g.intro.map(from_rs),
            readings: g.readings.into_iter().map(from_rs).collect(),
            more: g.more as u32,
        })
        .collect())
}

fn from_rs(x: report_rs::phal::Reading) -> PhalReading {
    PhalReading {
        id: x.id,
        topic: x.topic,
        text: x.text,
        text_hi: x.text_hi,
        hi_draft: x.hi_draft,
        sensitive: x.sensitive,
        sources: x.sources,
        tone: x.tone,
        reason: x.reason,
        reason_hi: x.reason_hi,
    }
}

fn to_rs(x: PhalReading) -> report_rs::phal::Reading {
    report_rs::phal::Reading {
        id: x.id,
        topic: x.topic,
        text: x.text,
        text_hi: x.text_hi,
        hi_draft: x.hi_draft,
        sensitive: x.sensitive,
        sources: x.sources,
        tone: x.tone,
        tier: String::new(), // the order is already made; the selection does not read it
        reason: x.reason,
        reason_hi: x.reason_hi,
    }
}

// --- कुंडली समझें (the Explain page): its selection, the same as the report's "explain" page --------------------

/// One slot of the page: the readings shown and every showable one (the "+n more" sheet). report_rs::phal::Selection.
pub struct ExplainCut {
    pub key: String,
    pub shown: Vec<PhalReading>,
    pub all: Vec<PhalReading>,
}

/// What the page shows (report_rs::phal::select): `cuts` by slot ("lagna", "moon", "nakshatra", "maha", "antar",
/// "next", "sadesati", `gochar_PLANET`, `area_ID`), the key yogas' ids, and how many yogas may be listed.
pub struct ExplainSelection {
    pub cuts: Vec<ExplainCut>,
    pub key_yogas: Vec<String>,
    pub yogas: u32,
}

/// The page's readings and key yogas from `full` (chart_phal without a summary) and the chart's rules: the sensitive
/// and child-sex filter, then two of each kind (one on the dasha card), the life areas, the yoga allow-list.
#[flutter_rust_bridge::frb(sync)]
pub fn explain_select(full: Vec<PhalGroup>, rules: Vec<RuleItem>, sensitive: bool) -> ExplainSelection {
    const KINDS: [&str; 7] = ["lagna", "nakshatra", "planet", "house", "maha", "antar", "gochar"];
    let groups: Vec<report_rs::phal::Group> = full
        .into_iter()
        .map(|g| report_rs::phal::Group {
            kind: KINDS.into_iter().find(|k| *k == g.kind).unwrap_or(""),
            planet: g.planet,
            maha: g.maha,
            house: g.house,
            sign: g.sign,
            lord_house: g.lord_house,
            nakshatra: g.nakshatra,
            pada: g.pada,
            start_jd: g.start_jd,
            end_jd: g.end_jd,
            current: g.current,
            intro: g.intro.map(to_rs),
            readings: g.readings.into_iter().map(to_rs).collect(),
            more: g.more as usize,
            ..Default::default()
        })
        .collect();
    let yogas: Vec<(&str, bool)> = rules
        .iter()
        .filter(|r| !r.reading && matches!(r.status, RuleStatus::Fired))
        .map(|r| (r.id.as_str(), r.sensitive))
        .collect();
    let s = report_rs::phal::select(&groups, &yogas, sensitive);
    let rs = |v: Vec<report_rs::phal::Reading>| v.into_iter().map(from_rs).collect();
    ExplainSelection {
        cuts: s.cuts.into_iter().map(|c| ExplainCut { key: c.key, shown: rs(c.shown), all: rs(c.all) }).collect(),
        key_yogas: s.key_yogas,
        yogas: s.yogas as u32,
    }
}

/// Whether the page may show `r` (report_rs::phal::showable): never a child's sex; sensitive and longevity readings
/// only with `sensitive`.
#[flutter_rust_bridge::frb(sync)]
pub fn phal_showable(r: PhalReading, sensitive: bool) -> bool {
    report_rs::phal::showable(&to_rs(r), sensitive)
}

/// The first `n` of each kind (report_rs::phal::per_kind): their indices in `rs`.
#[flutter_rust_bridge::frb(sync)]
pub fn phal_per_kind(rs: Vec<PhalReading>, n: u32) -> Vec<u32> {
    let rs: Vec<_> = rs.into_iter().map(to_rs).collect();
    report_rs::phal::per_kind(&rs, n as usize).into_iter().map(|i| i as u32).collect()
}

/// The key yogas the page lists when present, in order (report_rs::phal::KEY_YOGAS).
#[flutter_rust_bridge::frb(sync)]
pub fn explain_key_yogas() -> Vec<String> {
    report_rs::phal::KEY_YOGAS.iter().map(|s| s.to_string()).collect()
}

// --- Matchmaking ------------------------------------------------------------------------------

pub struct MoonInfo {
    pub sign: String,
    pub nakshatra: String,
    pub pada: u8,
}
pub struct KootaRow {
    pub id: String,
    pub groom: String,
    pub bride: String,
    pub points: f64,
    pub max: f64,
    pub source: String,
}
pub struct DoshaRow {
    pub dosha: String,
    pub cancellation: Option<String>,
}
pub struct ManglikInfo {
    pub house: u8,
    pub in_houses: bool,
    pub benefic_relief: Vec<String>,
    pub present: bool,
    pub variant_no_lagna: bool,
}
pub struct DashakootaRow {
    pub id: String,
    pub verdict: Option<bool>,
    pub fault_ignored: bool,
}

pub struct MatchView {
    pub groom_moon: MoonInfo,
    pub bride_moon: MoonInfo,
    pub kootas: Vec<KootaRow>,
    pub total: f64,
    /// total above 18
    pub auspicious: bool,
    pub doshas: Vec<DoshaRow>,
    pub notes: Vec<String>,
    pub groom_manglik: Option<ManglikInfo>,
    pub bride_manglik: Option<ManglikInfo>,
    /// both have it: cancelled (BPHS 80.49)
    pub manglik_cancelled: bool,
    /// only one has it
    pub manglik_dosha: bool,
    pub dashakoota: Vec<DashakootaRow>,
    pub dashakoota_agreements: u8,
    pub dashakoota_pass: bool,
}

fn schart(b: &Birth, aya: core::Ayanamsa) -> Result<SChart, String> {
    schart_jd(jd(b)?, b.lat, b.lon, aya)
}

fn schart_jd(jd_ut: f64, lat: f64, lon: f64, aya: core::Ayanamsa) -> Result<SChart, String> {
    let c = core::chart(jd_ut, lat, lon, aya)?;
    let pos = |l: f64| Pos { sign: (l.rem_euclid(360.0) / 30.0) as usize, deg: l.rem_euclid(30.0) };
    Ok(SChart { lagna: pos(c.cusps[0].lon), planets: c.planets.iter().map(|p| (p.name, pos(p.lon))).collect() })
}

/// Ashtakoota (MC 6.21-34), doshas with cancellations (scores unchanged), Manglik (BPHS 80.47-49) and Dashakoota
/// (Kalaprakasika ch. XIII). Vashya and yoni use the classical tables; modern tables are not encoded.
pub fn match_charts(groom: Birth, bride: Birth, ayanamsa: String) -> Result<MatchView, String> {
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let (gc, bc) = (schart(&groom, aya)?, schart(&bride, aya)?);
    let m = mm::match_charts(&gc, &bc);
    let (g, b) = (m.groom, m.bride);
    let moon = |x: &mm::Moon| MoonInfo {
        sign: gloss("rashis", x.sign),
        nakshatra: gloss("nakshatras", x.nak),
        pada: x.pada as u8,
    };
    const VARNA: [&str; 4] = ["Shudra", "Vaishya", "Kshatriya", "Brahmin"];
    const YONI: [&str; 14] = [
        "Horse", "Buffalo", "Lion", "Elephant", "Sheep", "Monkey", "Mongoose", "Serpent", "Deer", "Dog", "Cat", "Rat",
        "Tiger", "Cow",
    ];
    const GANA: [&str; 3] = ["Deva", "Manushya", "Rakshasa"];
    const NADI: [&str; 3] = ["Adi", "Madhya", "Antya"];
    const SRC: [&str; 8] =
        ["MC 6.22", "MC 6.23", "MC 6.24", "MC 6.25-26", "MC 6.27-28", "MC 6.29-30", "MC 6.31", "MC 6.34"];
    let both = |f: &dyn Fn(&mm::Moon) -> String| (f(&g), f(&b));
    let vals: [(String, String); 8] = [
        both(&|x| VARNA[mm::VARNA_RANK[x.sign] as usize].into()),
        both(&|x| gloss("rashis", x.sign)),
        both(&|x| gloss("nakshatras", x.nak)),
        both(&|x| YONI[mm::YONI[x.nak] as usize].into()),
        both(&|x| planet_name(core::SIGN_LORDS[x.sign])),
        both(&|x| GANA[mm::GANA[x.nak] as usize].into()),
        both(&|x| gloss("rashis", x.sign)),
        both(&|x| NADI[mm::NADI[x.nak] as usize].into()),
    ];
    let e = &m.exceptions;
    let cite = |d: &str, why: &str| {
        format!(
            "{why} ({})",
            match d {
                "bhakoot" => "Muhurta Chintamani 6.32",
                "graha_maitri" => "Muhurta Chintamani 6.33b",
                "gana" if why.contains("friends") => "Muhurta Chintamani 6.33a",
                _ => "Muhurta Chintamani 6.36",
            }
        )
    };
    let man = |x: &mm::Manglik| ManglikInfo {
        house: x.house as u8,
        in_houses: x.in_houses,
        present: x.present,
        benefic_relief: x.benefic_relief.iter().map(|p| planet_name(p)).collect(),
        variant_no_lagna: x.variant_english_no_lagna,
    };
    let dk = &m.dashakoota;
    Ok(MatchView {
        groom_moon: moon(&g),
        bride_moon: moon(&b),
        kootas: (0..8)
            .map(|i| KootaRow {
                id: mm::KOOTAS[i].into(),
                groom: vals[i].0.clone(),
                bride: vals[i].1.clone(),
                points: m.kootas[i],
                max: (i + 1) as f64,
                source: SRC[i].into(),
            })
            .collect(),
        total: m.total,
        auspicious: m.auspicious,
        doshas: e
            .doshas
            .iter()
            .map(|d| DoshaRow {
                dosha: d.to_string(),
                cancellation: e.cancel.iter().find(|c| c.0 == *d).map(|c| cite(d, &c.1)),
            })
            .collect(),
        notes: e
            .notes
            .iter()
            .map(|n| {
                match *n {
                    "auspicious_pada" => "Same star and sign, different pada: auspicious (MC 6.36)",
                    "condemned_pada" => "Same star, sign and pada: condemned (MM vivaha 6)",
                    "bhakoot_same_nadi" => "Bhakoot dosha cannot be cancelled: same nadi (MC 6.32)",
                    "tara_10_19_bad_bhakoot" => "10th/19th star with a bad bhakoot is forbidden (PD on MC 6.24)",
                    o => o,
                }
                .to_string()
            })
            .collect(),
        groom_manglik: m.manglik.as_ref().map(|x| man(&x.0)),
        bride_manglik: m.manglik.as_ref().map(|x| man(&x.1)),
        manglik_cancelled: m.manglik.as_ref().is_some_and(|x| x.2),
        manglik_dosha: m.manglik.as_ref().is_some_and(|x| x.3),
        dashakoota: (0..10)
            .map(|i| DashakootaRow {
                id: mm::DASHA_ITEMS[i].into(),
                verdict: dk.items[i],
                fault_ignored: dk.ignored.contains(&mm::DASHA_ITEMS[i]),
            })
            .collect(),
        dashakoota_agreements: dk.agreements as u8,
        dashakoota_pass: dk.pass,
    })
}

/// Manglik of one chart (BPHS 80.47, as in matching): Mars in the 1st, 4th, 7th, 8th or 12th from the lagna (whole
/// sign) with no benefic aspect or conjunction; `variant_no_lagna` is the reading without the 1st. None: no Mars.
pub fn chart_manglik(birth: Birth, ayanamsa: String) -> Result<Option<ManglikInfo>, String> {
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    Ok(mm::manglik(&schart(&birth, aya)?).map(|x| ManglikInfo {
        house: x.house as u8,
        in_houses: x.in_houses,
        present: x.present,
        benefic_relief: x.benefic_relief.iter().map(|p| planet_name(p)).collect(),
        variant_no_lagna: x.variant_english_no_lagna,
    }))
}

// --- Avakhada ----------------------------------------------------------------------------------

/// One Avakhada row. `id`: varna | yoni | gana | nadi | tatva | yunja | syllable | sign_lord | star_lord | sign.
/// `en`: the English word; planets and the sign as ids ("mars", "aries"); the syllable in Latin letters.
/// `hi`: the Hindi word (empty for `sign`: use the glossary). `source`: the citation.
pub struct AvakhadaRow {
    pub id: String,
    pub en: String,
    pub hi: String,
    pub source: String,
}

pub struct Avakhada {
    /// The Moon: sign 0-11, nakshatra 0-26, pada 1-4.
    pub sign: u8,
    pub nakshatra: u8,
    pub pada: u8,
    pub rows: Vec<AvakhadaRow>,
    /// Attributes left out for want of a source: "paya", "vashya".
    pub gaps: Vec<String>,
}

/// Avakhada chakra of a birth (engine_rs::avakhada): Moon-based table lookups, each row with its source.
#[flutter_rust_bridge::frb(sync)]
pub fn avakhada(jd_ut: f64, lat: f64, lon: f64, ayanamsa: String) -> Result<Avakhada, String> {
    super::time::check_place(lat, lon)?;
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let m = mm::moon(&schart_jd(jd_ut, lat, lon, aya)?);
    Ok(Avakhada {
        sign: m.sign as u8,
        nakshatra: m.nak as u8,
        pada: m.pada as u8,
        rows: core::avakhada::avakhada(&m)
            .into_iter()
            .map(|(id, en, hi, source)| AvakhadaRow { id: id.into(), en, hi, source: source.into() })
            .collect(),
        gaps: core::avakhada::GAPS.iter().map(|g| g.to_string()).collect(),
    })
}

#[cfg(test)]
mod tests;
