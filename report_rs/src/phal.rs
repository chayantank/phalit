//! Phal (content/phal, README there): the client readings that apply to a chart, grouped as the report's Readings page
//! and the app's Phal view show them: the lagna, each planet (its house and its sign), each house (what it governs,
//! then its lord's placement), the running mahadasha and antardasha and the next antardashas, then the current
//! transits from the natal Moon (gochar). The Moon's birth nakshatra follows the lagna. Whole-sign houses.

use engine_rs::{self as core, dasha, rules};
use serde::Serialize;
use serde_json::{Value, json};
use std::sync::LazyLock;

macro_rules! phal { ($($f:literal),*) => { [$(include_str!(concat!("../../content/phal/", $f))),*] } }
/// In reading order (a placement's readings follow their file order).
static FILES: [&str; 9] = phal!(
    "lagna.yaml",
    "nakshatra.yaml",
    "graha_bhava.yaml",
    "graha_rashi.yaml",
    "bhava_karakatva.yaml",
    "bhavesh.yaml",
    "dasha_maha.yaml",
    "dasha_antar.yaml",
    "gochar.yaml"
);

/// Every phal entry as JSON, in reading order.
pub fn phal_rules() -> &'static [Value] {
    static R: LazyLock<Vec<Value>> = LazyLock::new(|| {
        FILES
            .iter()
            .flat_map(|f| {
                let docs = yaml_rust2::YamlLoader::load_from_str(f).expect("content/phal parses");
                docs.iter()
                    .flat_map(|d| crate::model::to_json(d).as_array().cloned().unwrap_or_default())
                    .collect::<Vec<_>>()
            })
            .collect()
    });
    &R
}

/// One reading: English and the Hindi draft (hi_draft: hi_status is not "reviewed"), its citations shortened as the
/// report's yogas cite them ("BPHS 24.1-2").
#[derive(Clone, Debug, Serialize)]
pub struct Reading {
    pub id: String,
    pub topic: String,
    pub text: String,
    pub text_hi: String,
    pub hi_draft: bool,
    pub sensitive: bool,
    pub sources: Vec<String>,
    /// favourable | challenging | mixed | timing | neutral (content/phal README): the layout groups by it (`bucket`).
    pub tone: String,
    pub tier: String,
    /// Why it applies to this chart: the facts behind its condition ("Saturn is debilitated in Aries, in the 11th
    /// house"); empty when the heading already says it all.
    pub reason: String,
    pub reason_hi: String,
}

impl Reading {
    /// Layout order: 0 general (neutral, mixed), 1 what supports (favourable), 2 what to watch (challenging), 3 timing.
    pub fn bucket(&self) -> u8 {
        match self.tone.as_str() {
            "favourable" => 1,
            "challenging" => 2,
            "timing" => 3,
            _ => 0,
        }
    }
}

/// A heading and its readings. `kind`: "lagna" (sign: the rising sign), "planet" (planet in house, sign), "house"
/// (house, sign; planet: its lord, in lord_house), "maha" (planet: the lord), "antar" (planet in maha's period),
/// "nakshatra" (the Moon's: nakshatra 0-26, pada 1-4; sign), "gochar" (planet transiting sign, house from the natal
/// Moon; start: the moment read, end: when it leaves the sign, 0 / empty beyond 1200 days).
#[derive(Clone, Debug, Default, Serialize)]
pub struct Group {
    pub kind: &'static str,
    pub planet: String,
    pub maha: String,
    pub house: u8,
    pub sign: u8,
    pub lord_house: u8,
    pub nakshatra: u8,
    pub pada: u8,
    pub start_jd: f64,
    pub end_jd: f64,
    /// Dates on the report's clock (empty for the app, which formats start_jd / end_jd itself).
    pub start: String,
    pub end: String,
    /// The running antardasha.
    pub current: bool,
    /// What the house governs, or what a dasha is (shown before the readings).
    pub intro: Option<Reading>,
    /// In layout order (`Reading::bucket`, then primary before secondary).
    pub readings: Vec<Reading>,
    /// Readings left out by `summarize` (the full report and the app show them).
    pub more: usize,
}

#[derive(Clone, Debug, Default, Serialize)]
pub struct Phal {
    pub groups: Vec<Group>,
    /// Entries skipped for a missing input (none in today's content: every phal primitive is computable).
    pub not_computable: usize,
}

fn reading(r: &Value, (reason, reason_hi): (String, String)) -> Reading {
    let s = |k: &str| r[k].as_str().unwrap_or_default().to_string();
    let mut sources: Vec<String> = vec![];
    let cite =
        |x: &Value| crate::citation(x["book"].as_str().unwrap_or_default(), x["ref"].as_str().unwrap_or_default());
    for c in r["source"].as_array().into_iter().flatten().map(cite) {
        if !sources.contains(&c) {
            sources.push(c)
        }
    }
    Reading {
        id: s("id"),
        topic: s("topic"),
        text: s("text"),
        text_hi: s("text_hi"),
        hi_draft: s("hi_status") != "reviewed",
        sensitive: r["sensitive"].as_bool().unwrap_or(false),
        sources,
        tone: s("tone"),
        tier: s("tier"),
        reason,
        reason_hi,
    }
}

/// The readings of a chart. `periods`: its Vimshottari mahadashas with their antardashas (dasha::dasha_timeline, two
/// levels); the running pair at `now_jd`, then the next `next` antardashas. `date` writes a period's dates.
/// `gochar`: the ayanamsa and node (true_node) to read the transits at `now_jd` with; None leaves them out.
pub fn phal(
    rc: &rules::RChart, periods: &[dasha::Period], now_jd: f64, next: usize, date: &dyn Fn(f64) -> String,
    gochar: Option<(core::Ayanamsa, bool)>,
) -> Result<Phal, String> {
    let all = phal_rules();
    let mut e = rules::Engine::new(rc);
    let mut not_computable = 0;
    // a reading when it fires (no condition, or its condition with the lords bound is true on the natal chart), with
    // the chart facts behind it less what the heading says (`skip`)
    let mut fire = |r: &Value, maha: &str, antar: &str, skip: &[(&str, &str)]| -> Result<Option<Reading>, String> {
        let Some(c) = r.get("condition") else { return Ok(Some(reading(r, Default::default()))) };
        let c = rules::bind_lords(c, maha, antar);
        match e.eval(&c) {
            Ok(true) => Ok(Some(reading(r, reason(&mut e, &c, skip)))),
            Ok(false) => Ok(None),
            Err(rules::E::NotComputable(_)) => {
                not_computable += 1;
                Ok(None)
            }
            Err(rules::E::Fail(m)) => Err(format!("{}: {m}", r["id"].as_str().unwrap_or_default())),
        }
    };
    let lagna = rc.lagna.ok_or("phal needs the lagna")?.sign;
    let sign_of = |p: &str| rc.planets.iter().find(|x| x.0 == p).map(|x| x.1.sign).ok_or(format!("phal needs {p}"));
    let house_of = |s: usize| ((s + 12 - lagna) % 12 + 1) as u8;
    let id = |r: &Value| r["id"].as_str().unwrap_or_default().to_string();

    // the Moon's nakshatra and pada (13 deg 20 min, 3 deg 20 min)
    let moon = rc.planets.iter().find(|x| x.0 == "moon").map(|x| x.1).ok_or("phal needs moon")?;
    let ml = core::lords(moon.sign as f64 * 30.0 + moon.deg);
    let mut groups = vec![
        Group { kind: "lagna", sign: lagna as u8, house: 1, ..Default::default() },
        Group {
            kind: "nakshatra",
            planet: "moon".into(),
            sign: moon.sign as u8,
            nakshatra: ml.nakshatra,
            pada: ml.pada,
            ..Default::default()
        },
    ];
    for p in core::PLANETS {
        let s = sign_of(p)?;
        groups.push(Group {
            kind: "planet",
            planet: p.into(),
            house: house_of(s),
            sign: s as u8,
            ..Default::default()
        });
    }
    for h in 1..=12usize {
        let s = (lagna + h - 1) % 12;
        let lord = core::SIGN_LORDS[s];
        groups.push(Group {
            kind: "house",
            planet: lord.into(),
            house: h as u8,
            sign: s as u8,
            lord_house: house_of(sign_of(lord)?),
            ..Default::default()
        });
    }
    // the natal groups by id: phal_lagna_*, phal_nk_*, phal_gb_<planet>_*, phal_gr_<planet>_*, phal_bk_<n>, phal_bh_<n>_*
    // (gochar entries are selected by the transits below, never by their condition)
    for r in all.iter().filter(|r| r.get("maha").is_none() && !id(r).starts_with("phal_go_")) {
        let rid = id(r);
        let parts: Vec<&str> = rid.split('_').collect();
        let g = match parts.get(1..3) {
            Some(["lagna", _]) => 0,
            Some(["nk", _]) => 1,
            Some(["gb" | "gr", p]) => 2 + core::PLANETS.iter().position(|x| x == p).ok_or(format!("{rid}: planet"))?,
            Some(["bk" | "bh", n]) => 10 + n.parse::<usize>().map_err(|_| format!("{rid}: house"))?,
            _ => return Err(format!("{rid}: not a natal phal id")),
        };
        // what the heading says: the rising sign; a planet's house and sign; a house lord's house and lordship
        let p = groups[g].planet.clone();
        let skip: &[(&str, &str)] = match groups[g].kind {
            "lagna" => &[("lagna", "sign")],
            "nakshatra" => &[("moon", "sign"), ("moon", "degree")],
            "planet" => &[(&p, "house"), (&p, "sign"), (&p, "dignity")],
            _ => &[(&p, "house"), (&p, "lord")],
        };
        if let Some(x) = fire(r, "", "", skip)? {
            if parts[1] == "bk" { groups[g].intro = Some(x) } else { groups[g].readings.push(x) }
        }
    }

    // dashas: the running mahadasha, its running antardasha, then the next ones (README "Selecting entries")
    let cur = dasha::current_periods(periods, now_jd);
    let antars: Vec<(&dasha::Period, &dasha::Period)> =
        periods.iter().flat_map(|m| m.sub.iter().map(move |a| (m, a))).collect();
    let intro = |file_intro: &str| all.iter().find(|r| r["id"] == file_intro).map(|r| reading(r, Default::default()));
    let is = |r: &Value, k: &str, lord: &str| r[k] == lord || r[k] == "any";
    let topic_intro = |r: &Value| r["topic"] == "intro";
    if let Some(m) = cur.first() {
        let mut g = Group {
            kind: "maha",
            planet: m.lord.into(),
            start_jd: m.start_jd,
            end_jd: m.end_jd,
            start: date(m.start_jd),
            end: date(m.end_jd),
            intro: intro("phal_dm_intro"),
            ..Default::default()
        };
        // the lord's own readings before the general principles (maha: any)
        let mut rs: Vec<&Value> = all
            .iter()
            .filter(|r| r.get("maha").is_some() && r["antar"].is_null() && !topic_intro(r) && is(r, "maha", m.lord))
            .collect();
        rs.sort_by_key(|r| r["maha"] == "any");
        for r in rs {
            if let Some(x) = fire(r, m.lord, "", &[])? {
                g.readings.push(x)
            }
        }
        groups.push(g);
    }
    if let Some(a) = cur.get(1) {
        let i = antars.iter().position(|x| std::ptr::eq(x.1, *a)).ok_or("antardasha not in the timeline")?;
        let mut shown: Vec<Value> = vec![];
        for (k, (m, a)) in antars[i..].iter().take(1 + next).enumerate() {
            let mut g = Group {
                kind: "antar",
                planet: a.lord.into(),
                maha: m.lord.into(),
                start_jd: a.start_jd,
                end_jd: a.end_jd,
                start: date(a.start_jd),
                end: date(a.end_jd),
                current: k == 0,
                intro: if k == 0 { intro("phal_da_intro") } else { None },
                ..Default::default()
            };
            let mut rs: Vec<&Value> = all
                .iter()
                .filter(|r| {
                    r["antar"].is_string() && !topic_intro(r) && is(r, "maha", m.lord) && is(r, "antar", a.lord)
                })
                .collect();
            rs.sort_by_key(|r| (r["maha"] == "any", r["antar"] == "any"));
            for r in rs {
                // a general principle (maha and antar: any) once, under the first antardasha it fires for
                if shown.contains(&r["id"]) {
                    continue;
                }
                if let Some(x) = fire(r, m.lord, a.lord, &[])? {
                    g.readings.push(x);
                    shown.push(r["id"].clone())
                }
            }
            groups.push(g);
        }
    }
    if let Some((aya, true_node)) = gochar {
        groups.extend(transit_groups(rc, now_jd, aya, true_node, date)?)
    }
    // layout order: general, what supports, what to watch, timing; primary before secondary (stable: file order within)
    for g in &mut groups {
        g.readings.sort_by_key(|r| (r.bucket(), r.tier == "secondary"))
    }
    Ok(Phal { groups, not_computable })
}

/// Slow planets first: their transits colour years, the others weeks or days.
const GOCHAR_ORDER: [usize; 9] = [6, 7, 8, 4, 0, 1, 2, 3, 5];

/// The gochar groups at `now_jd` (README "Gochar"): each graha's house from the natal Moon (transits.rs, BPHS
/// ashtakavarga and PD vedha as the report's Transits page), its reading(s) by `planet` + `house_from_moon`, Sade Sati
/// or dhaiya under Saturn, the vedha note once where a favourable transit is obstructed; the gochar intro on the first.
fn transit_groups(
    rc: &rules::RChart, now_jd: f64, aya: core::Ayanamsa, true_node: bool, date: &dyn Fn(f64) -> String,
) -> Result<Vec<Group>, String> {
    let all = phal_rules();
    let sign_of = |p: &str| rc.planets.iter().find(|x| x.0 == p).map(|x| x.1.sign).ok_or(format!("phal needs {p}"));
    let mut natal = [rc.lagna.ok_or("phal needs the lagna")?.sign; 8];
    for (i, p) in core::PLANETS[..7].iter().enumerate() {
        natal[i] = sign_of(p)?
    }
    let rows = core::transits::transits(&natal, now_jd, aya, true_node, "bphs", "pd")?;
    let houses: [u8; 9] = std::array::from_fn(|b| rows[b].g.house);
    let by_id = |i: &str| all.iter().find(|r| r["id"] == i).map(|r| reading(r, Default::default()));
    // a field that names one value or lists several
    let has = |v: &Value, x: Value| *v == x || v.as_array().is_some_and(|l| l.contains(&x));
    let mut vedha_said = false;
    let mut groups = vec![];
    for b in GOCHAR_ORDER {
        let (p, row, h) = (core::PLANETS[b], &rows[b], houses[b]);
        let end = core::transits::sign_exit(b, now_jd, aya, true_node, 1200.0, 1e-5)?;
        let mut g = Group {
            kind: "gochar",
            planet: p.into(),
            house: h,
            sign: row.sign as u8,
            start_jd: now_jd,
            start: date(now_jd),
            end_jd: end.unwrap_or(0.0),
            end: end.map(date).unwrap_or_default(),
            intro: if groups.is_empty() { by_id("phal_go_intro") } else { None },
            ..Default::default()
        };
        let (o, oh) = (ord(h as i64), ord_hi(h as i64));
        for r in all.iter().filter(|r| has(&r["planet"], json!(p)) && has(&r["house_from_moon"], json!(h))) {
            let rid = r["id"].as_str().unwrap_or_default();
            let mut why = (String::new(), String::new());
            let mut obstructed = false;
            if rid == format!("phal_go_{p}_{h}") {
                let pe = PLANET_EN[b];
                why = (
                    format!(
                        "{}{} transits {}, the {o} from your Moon",
                        pe[..1].to_uppercase(),
                        &pe[1..],
                        SIGN_EN[row.sign]
                    ),
                    format!("{} का गोचर {} राशि में, आपकी चंद्र राशि से {oh} भाव में", PLANET_HI[b], SIGN_HI[row.sign]),
                );
                if let (true, Some(v)) = (row.g.status == "obstructed", row.g.vedha_house) {
                    let by = |hi: bool| and_list(&row.g.vedha_by.iter().map(|q| name(q, hi)).collect::<Vec<_>>(), hi);
                    why.0 += &format!("; obstructed by {} in the {} from your Moon (vedha)", by(false), ord(v as i64));
                    why.1 += &format!("; चंद्र राशि से {} भाव में {} होने से वेध (शुभ फल बाधित)", ord_hi(v as i64), by(true));
                    obstructed = true;
                }
            } else if rid == "phal_go_saturn_sadesati" {
                let (en, hi) = match h {
                    12 => ("first", "पहली"),
                    1 => ("second", "दूसरी"),
                    _ => ("last", "अंतिम"),
                };
                why = (
                    format!("Saturn is in the {o} from your Moon, the {en} of the three signs of Sade Sati"),
                    format!("शनि आपकी चंद्र राशि से {oh} भाव में, साढ़ेसाती की तीन राशियों में {hi}"),
                );
            } else if rid == "phal_go_saturn_dhaiya" {
                why = (format!("Saturn is in the {o} from your Moon"), format!("शनि आपकी चंद्र राशि से {oh} भाव में"));
            }
            let mut x = reading(r, why);
            if obstructed {
                // the good result is withheld: not under "What supports"
                x.tone = "mixed".into();
                if !vedha_said {
                    g.readings.extend(by_id("phal_go_vedha"));
                    vedha_said = true
                }
            }
            g.readings.push(x);
        }
        groups.push(g);
    }
    // PD 26.34 read as all the placements at once, as the engine reads it
    if core::transits::danger_26_34_all(&houses) {
        if let Some(r) = all.iter().find(|r| r["id"] == "phal_go_danger_26_34_sens") {
            groups[0].readings.push(reading(r, Default::default()))
        }
    }
    Ok(groups)
}

/// The report's summary detail: at most `n` readings of each kind (general, supports, watch, timing) per heading, the
/// first in layout order; `Group::more` counts the rest. Of the transits only the slow planets'.
pub fn summarize(p: &mut Phal, n: usize) {
    // the transits that last: Saturn, the nodes and Jupiter
    p.groups.retain(|g| g.kind != "gochar" || ["saturn", "rahu", "ketu", "jupiter"].contains(&g.planet.as_str()));
    for g in &mut p.groups {
        let before = g.readings.len();
        let mut seen = [0; 4];
        g.readings.retain(|r| {
            let b = &mut seen[r.bucket() as usize];
            *b += 1;
            *b <= n
        });
        g.more += before - g.readings.len();
    }
}

// --- The Explain page's selection (the app's कुंडली समझें and the report's "explain" page) -----------------------

/// The key yogas the Explain page lists when present, in this order; at most five are shown.
pub const KEY_YOGAS: [&str; 28] = [
    "ruchaka",
    "bhadra",
    "hamsa",
    "malavya",
    "sasa",
    "gajakesari",
    "budha_aditya",
    "sunapha",
    "anapha",
    "durudhara",
    "adhi",
    "chandra_mangala",
    "lakshmi",
    "amala",
    "pushkala",
    "kalanidhi",
    "saraswati",
    "neecha_bhanga_sun",
    "neecha_bhanga_moon",
    "neecha_bhanga_mars",
    "neecha_bhanga_mercury",
    "neecha_bhanga_jupiter",
    "neecha_bhanga_venus",
    "neecha_bhanga_saturn",
    "harsha",
    "sarala",
    "vimala",
    "maha_parivartana",
];
const KEY_YOGAS_SHOWN: usize = 5;

/// Life areas and the content/phal topics in each. Not here: general, transit, timing, intro and longevity.
pub const AREAS: [(&str, &[&str]); 7] = [
    ("nature", &["personality", "courage"]),
    ("career", &["career", "status"]),
    ("wealth", &["wealth", "gains", "expenditure", "property"]),
    ("family", &["marriage", "family", "children", "siblings", "home", "relations", "father"]),
    ("health", &["health"]),
    ("education", &["education"]),
    ("fortune", &["fortune", "spirituality", "dharma"]),
];

/// PCPNDT: text that names a child's sex (English words son(s), daughter(s); the Hindi words), whatever its flags.
fn names_child_sex(t: &str) -> bool {
    const HI: [&str; 6] = ["पुत्र", "बेटा", "बेटी", "कन्याओं", "कन्या के जन्म", "कन्या संतान"];
    t.split(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
        .any(|w| ["son", "sons", "daughter", "daughters"].iter().any(|x| w.eq_ignore_ascii_case(x)))
        || HI.iter().any(|h| t.contains(h))
}

/// Whether the Explain page may show `r`: no child-sex text ever; sensitive and longevity readings only with `sensitive`.
pub fn showable(r: &Reading, sensitive: bool) -> bool {
    !names_child_sex(&r.text) && !names_child_sex(&r.text_hi) && (sensitive || (!r.sensitive && r.topic != "longevity"))
}

/// The first `n` of each kind (general, supports, watch, timing), as `summarize` cuts a heading: their indices in `rs`.
pub fn per_kind(rs: &[Reading], n: usize) -> Vec<usize> {
    let mut seen = [0; 4];
    (0..rs.len())
        .filter(|&i| {
            let b = &mut seen[rs[i].bucket() as usize];
            *b += 1;
            *b <= n
        })
        .collect()
}

fn cut_of(rs: &[Reading], n: usize) -> Vec<Reading> {
    per_kind(rs, n).into_iter().map(|i| rs[i].clone()).collect()
}

/// One slot of the Explain page: the showable readings (`all`, the app's "+n more" sheet) and those shown.
#[derive(Clone, Debug, Serialize)]
pub struct Cut {
    pub key: String,
    pub shown: Vec<Reading>,
    pub all: Vec<Reading>,
}

#[derive(Clone, Debug, Serialize)]
pub struct Selection {
    /// Every slot, always present (empty when the chart has no such heading), in this order: "lagna", "moon" (its
    /// sign readings), "nakshatra"; "maha", "antar" (the running one), "next" (the next antardasha's first reading);
    /// "sadesati" (Saturn's Sade Sati and dhaiya notes); "gochar_<planet>" for Saturn, Jupiter, Rahu and Ketu (without
    /// those notes); "area_<id>" in `AREAS` order (natal readings of its topics that the first three leave out).
    pub cuts: Vec<Cut>,
    /// The allow-listed yogas present, never sensitive, in `KEY_YOGAS` order, at most five.
    pub key_yogas: Vec<String>,
    /// The yogas present that may be listed: all of them with `sensitive`, else the non-sensitive.
    pub yogas: usize,
}

/// What the Explain page shows of `groups` (phal, every reading) and the yogas present (id, sensitive): readings past
/// `showable`, then cut to two of each kind (one on the dasha card). The app and the report both read it.
pub fn select(groups: &[Group], yogas: &[(&str, bool)], sensitive: bool) -> Selection {
    let find = |f: &dyn Fn(&Group) -> bool| groups.iter().find(|g| f(g));
    let ok = |g: Option<&Group>, f: &dyn Fn(&Reading) -> bool| -> Vec<Reading> {
        g.into_iter().flat_map(|g| &g.readings).filter(|r| f(r) && showable(r, sensitive)).cloned().collect()
    };
    let mut cuts: Vec<Cut> = vec![];
    let mut cut = |key: String, all: Vec<Reading>, n: usize| {
        cuts.push(Cut { key, shown: cut_of(&all, n), all });
    };
    let any = |_: &Reading| true;
    cut("lagna".into(), ok(find(&|g| g.kind == "lagna"), &any), 2);
    let moon_sign = |r: &Reading| r.id.starts_with("phal_gr_moon_");
    cut("moon".into(), ok(find(&|g| g.kind == "planet" && g.planet == "moon"), &moon_sign), 2);
    cut("nakshatra".into(), ok(find(&|g| g.kind == "nakshatra"), &any), 2);
    cut("maha".into(), ok(find(&|g| g.kind == "maha"), &any), 1);
    cut("antar".into(), ok(find(&|g| g.kind == "antar" && g.current), &any), 1);
    let next = ok(find(&|g| g.kind == "antar" && !g.current), &any);
    let note = |r: &Reading| r.id == "phal_go_saturn_sadesati" || r.id == "phal_go_saturn_dhaiya";
    let saturn = find(&|g| g.kind == "gochar" && g.planet == "saturn");
    let notes = ok(saturn, &note);
    // the next antardasha: its first reading; Sade Sati: every note
    cuts.push(Cut { key: "next".into(), shown: next.iter().take(1).cloned().collect(), all: next });
    cuts.push(Cut { key: "sadesati".into(), shown: notes.clone(), all: notes });
    let mut cut = |key: String, all: Vec<Reading>, n: usize| {
        cuts.push(Cut { key, shown: cut_of(&all, n), all });
    };
    for p in ["saturn", "jupiter", "rahu", "ketu"] {
        cut(format!("gochar_{p}"), ok(find(&|g| g.kind == "gochar" && g.planet == p), &|r| !note(r)), 2);
    }
    // the life areas leave out what the first section shows
    let shown: Vec<String> = cuts[..3].iter().flat_map(|c| c.shown.iter().map(|r| r.id.clone())).collect();
    for (a, topics) in AREAS {
        let all: Vec<Reading> = groups
            .iter()
            .filter(|g| ["lagna", "nakshatra", "planet", "house"].contains(&g.kind))
            .flat_map(|g| &g.readings)
            .filter(|r| topics.contains(&r.topic.as_str()) && !shown.contains(&r.id) && showable(r, sensitive))
            .cloned()
            .collect();
        let mut s = cut_of(&all, 2);
        s.sort_by_key(|r| r.bucket()); // stable: general, supports, watch, timing
        cuts.push(Cut { key: format!("area_{a}"), shown: s, all });
    }
    Selection {
        cuts,
        key_yogas: KEY_YOGAS
            .iter()
            .filter(|id| yogas.iter().any(|(y, s)| y == *id && !s))
            .take(KEY_YOGAS_SHOWN)
            .map(|id| id.to_string())
            .collect(),
        yogas: yogas.iter().filter(|(_, s)| sensitive || !s).count(),
    }
}

// --- Why a reading applies: the chart facts behind its condition --------------------------------------------------

const PLANET_EN: [&str; 9] = ["the Sun", "the Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"];
const PLANET_HI: [&str; 9] = ["सूर्य", "चंद्र", "मंगल", "बुध", "गुरु", "शुक्र", "शनि", "राहु", "केतु"];
const SIGN_EN: [&str; 12] = [
    "Aries",
    "Taurus",
    "Gemini",
    "Cancer",
    "Leo",
    "Virgo",
    "Libra",
    "Scorpio",
    "Sagittarius",
    "Capricorn",
    "Aquarius",
    "Pisces",
];
const SIGN_HI: [&str; 12] = ["मेष", "वृषभ", "मिथुन", "कर्क", "सिंह", "कन्या", "तुला", "वृश्चिक", "धनु", "मकर", "कुंभ", "मीन"];
const ORD_HI: [&str; 12] =
    ["प्रथम", "द्वितीय", "तृतीय", "चतुर्थ", "पंचम", "षष्ठ", "सप्तम", "अष्टम", "नवम", "दशम", "एकादश", "द्वादश"];

fn ord(n: i64) -> String {
    format!(
        "{n}{}",
        match n {
            1 => "st",
            2 => "nd",
            3 => "rd",
            _ => "th",
        }
    )
}
fn ord_hi(n: i64) -> &'static str {
    ORD_HI[(n - 1).rem_euclid(12) as usize]
}
/// A planet, "lagna" or "house_N" as the subject of a fact.
fn name(who: &str, hi: bool) -> String {
    if let Some(i) = core::PLANETS.iter().position(|p| *p == who) {
        return (if hi { PLANET_HI } else { PLANET_EN })[i].into();
    }
    if let Some(n) = who.strip_prefix("house_").and_then(|n| n.parse::<i64>().ok()) {
        return if hi { format!("{} भाव", ord_hi(n)) } else { format!("the {} house", ord(n)) };
    }
    (if hi { "लग्न" } else { "the lagna" }).into()
}
fn and_list(xs: &[String], hi: bool) -> String {
    match xs {
        [] => String::new(),
        [x] => x.clone(),
        [a @ .., z] => format!("{} {} {z}", a.join(", "), if hi { "और" } else { "and" }),
    }
}

/// One fact: its subject, its kind (to drop what the heading already says) and the predicate in en and hi.
#[derive(Clone, PartialEq)]
struct Fact {
    who: String,
    kind: &'static str,
    en: String,
    hi: String,
}

/// Facts that make a true (lords-bound) condition true on this chart: every part of an `all`, the true branches of an
/// `any`, and for a leaf (also under `not`) the chart's actual value, so a fact is never the condition's wording.
fn explain(e: &mut rules::Engine, c: &Value, out: &mut Vec<Fact>) {
    let Some((k, a)) = c.as_object().filter(|m| m.len() == 1).and_then(|m| m.iter().next()) else { return };
    match k.as_str() {
        "all" => {
            for x in a.as_array().into_iter().flatten() {
                explain(e, x, out)
            }
        }
        "any" => {
            for x in a.as_array().into_iter().flatten() {
                if e.eval(x) == Ok(true) {
                    explain(e, x, out)
                }
            }
        }
        "not" => {
            // a negated leaf: its actual value ("in the 11th house" for "not in the 6th, 8th or 12th"); nothing for more
            if let Some((k, a)) = a.as_object().filter(|m| m.len() == 1).and_then(|m| m.iter().next()) {
                if !["all", "any", "not"].contains(&k.as_str()) {
                    let _ = leaf(e, k, a, out);
                }
            }
        }
        "any_planet" => {
            for q in e.planets(&a["planets"]).unwrap_or_default() {
                let w = subst(&a["where"], &q);
                if e.eval(&w) == Ok(true) {
                    explain(e, &w, out)
                }
            }
        }
        k => {
            let _ = leaf(e, k, a, out);
        }
    }
}

/// `any_planet`'s `$p` bound to a planet.
fn subst(c: &Value, p: &str) -> Value {
    match c {
        Value::Object(m) => Value::Object(m.iter().map(|(k, v)| (k.clone(), subst(v, p))).collect()),
        Value::Array(l) => Value::Array(l.iter().map(|v| subst(v, p)).collect()),
        Value::String(s) if s == "$p" => Value::String(p.into()),
        v => v.clone(),
    }
}

/// The chart's facts for one primitive (content/phal README lists those in use). Others (in_set: which planet it is)
/// give none.
fn leaf(e: &mut rules::Engine, k: &str, a: &Value, out: &mut Vec<Fact>) -> Result<(), rules::E> {
    let mut push = |who: &str, kind: &'static str, en: String, hi: String| {
        let f = Fact { who: who.into(), kind, en, hi };
        if !out.contains(&f) {
            out.push(f)
        }
    };
    let r = |e: &mut rules::Engine, v: &Value| -> Result<String, rules::E> {
        Ok(e.ref_(v)?.as_str().unwrap_or("lagna").to_string())
    };
    let p = r(e, ["planet", "point", "target"].iter().map(|k| &a[k]).find(|v| !v.is_null()).unwrap_or(&Value::Null))?;
    let from = if a["from"].is_null() { "lagna".to_string() } else { r(e, &a["from"])? };
    let house = |e: &mut rules::Engine, p: &str, from: &str| -> Result<(&'static str, String, String), rules::E> {
        let h = e.house(p, from)?;
        Ok(if from == "lagna" {
            ("house", format!("in the {} house", ord(h)), format!("{} भाव में", ord_hi(h)))
        } else {
            (
                "house_from",
                format!("in the {} from {}", ord(h), name(from, false)),
                format!("{} से {} में", name(from, true), ord_hi(h)),
            )
        })
    };
    // the houses a planet rules, from the lagna
    let lordship = |e: &mut rules::Engine, p: &str| -> Result<(String, String), rules::E> {
        let mut hs = vec![];
        for h in 1..=12 {
            if e.lord(h, "lagna")? == p {
                hs.push(h)
            }
        }
        Ok((
            format!("lord of the {}", and_list(&hs.iter().map(|&h| ord(h)).collect::<Vec<_>>(), false)),
            format!("{} भाव का स्वामी", and_list(&hs.iter().map(|&h| ord_hi(h).to_string()).collect::<Vec<_>>(), true)),
        ))
    };
    // a planet list as the condition writes it: a set ("a natural malefic") or planets and lords ("Venus (the 10th lord)")
    let label = |e: &mut rules::Engine, spec: &Value, hits: &[String], hi: bool| -> String {
        if let Some(l) = spec.as_array() {
            let mut xs = vec![];
            for x in l {
                let (Some(s), Ok(q)) = (x.as_str(), r(e, x)) else { continue };
                if !hits.is_empty() && !hits.contains(&q) {
                    continue;
                }
                xs.push(match s.strip_prefix("lord_").and_then(|n| n.parse::<i64>().ok()) {
                    Some(n) if hi => format!("{} ({}ेश)", name(&q, true), ord_hi(n)),
                    Some(n) => format!("{} (the {} lord)", name(&q, false), ord(n)),
                    None => name(&q, hi),
                });
            }
            return and_list(&xs, hi);
        }
        if !hits.is_empty() {
            return and_list(&hits.iter().map(|q| name(q, hi)).collect::<Vec<_>>(), hi);
        }
        match (spec.as_str(), hi) {
            (Some("natural_malefics"), false) => "a natural malefic".into(),
            (Some("natural_malefics"), true) => "किसी पाप ग्रह".into(),
            (Some("natural_benefics"), false) => "a natural benefic".into(),
            (Some("natural_benefics"), true) => "किसी शुभ ग्रह".into(),
            (_, false) => "any of them".into(),
            (_, true) => "किसी ग्रह".into(),
        }
    };
    match k {
        "house_of" if p != from => {
            let (kind, en, hi) = house(e, &p, &from)?;
            push(&p, kind, en, hi)
        }
        "lord_in" => {
            let l = e.lord(a["lord_of"].as_i64().unwrap_or(1), &from)?.to_string();
            let (en, hi) = lordship(e, &l)?;
            push(&l, "lord", en, hi);
            let (kind, en, hi) = house(e, &l, &from)?;
            push(&l, kind, en, hi);
        }
        "owns" => {
            let (en, hi) = lordship(e, &p)?;
            push(&p, "lord", en, hi)
        }
        "dignity" | "navamsa_dignity" => {
            let nav = k == "navamsa_dignity";
            let s = if nav { e.navamsa(&p)? } else { e.sign(&p)? };
            let d = e.dignities(&p, nav.then_some(s))?;
            let (se, sh) = (SIGN_EN[s], SIGN_HI[s]);
            let (en, hi) = match ["exalted", "debilitated", "moolatrikona", "own", "friend", "enemy", "neutral"]
                .into_iter()
                .find(|x| d.contains(x))
            {
                Some("exalted") => (format!("exalted in {se}"), format!("{sh} राशि में उच्च")),
                Some("debilitated") => (format!("debilitated in {se}"), format!("{sh} राशि में नीच")),
                Some("moolatrikona") => (format!("in its moolatrikona sign {se}"), format!("मूलत्रिकोण राशि {sh} में")),
                Some("own") => (format!("in its own sign {se}"), format!("स्वराशि {sh} में")),
                Some("friend") => (format!("in a friend's sign, {se}"), format!("मित्र राशि {sh} में")),
                Some("enemy") => (format!("in an enemy's sign, {se}"), format!("शत्रु राशि {sh} में")),
                Some(_) => (format!("in {se}, a neutral sign"), format!("सम राशि {sh} में")),
                None => (format!("in {se}"), format!("{sh} राशि में")),
            };
            if nav {
                push(&p, "navamsa", format!("{en} in the navamsa"), format!("नवांश में {hi}"))
            } else {
                push(&p, "dignity", en, hi)
            }
        }
        "joined" | "aspected_by" => {
            let spec = &a[if k == "joined" { "with" } else { "by" }];
            let rs = e.ref_(spec)?;
            let ps = e.planets(&rs)?;
            let ts = e.sign(&p)?;
            let mut hits = vec![];
            for q in ps {
                if q == p || hits.contains(&q) {
                    continue;
                }
                if if k == "joined" { e.sign(&q)? == ts } else { e.aspected_signs(&q)?.contains(&ts) } {
                    hits.push(q)
                }
            }
            let (le, lh) = (label(e, spec, &hits, false), label(e, spec, &hits, true));
            let (en, hi) = match (k, hits.is_empty()) {
                ("joined", false) => (format!("with {le}"), format!("{lh} के साथ")),
                ("joined", true) => (format!("not joined by {le}"), format!("{lh} के साथ नहीं")),
                (_, false) => (format!("aspected by {le}"), format!("{lh} की दृष्टि में")),
                (_, true) => (format!("not aspected by {le}"), format!("{lh} की दृष्टि से रहित")),
            };
            push(&p, if k == "joined" { "joined" } else { "aspected_by" }, en, hi)
        }
        "sign_count" => {
            let ss = e.signs(&a["signs"])?;
            let rs = e.ref_(&a["planets"])?;
            let mut ps = vec![];
            for q in e.planets(&rs)? {
                let s = e.sign(&q)?;
                ps.push((q, s))
            }
            let any_in = ps.iter().any(|x| ss.contains(&x.1));
            for (q, s) in ps {
                if any_in && !ss.contains(&s) {
                    continue;
                }
                if q == "lagna" {
                    push(&q, "sign", SIGN_EN[s].into(), format!("{} राशि का", SIGN_HI[s]))
                } else {
                    push(&q, "sign", format!("in {}", SIGN_EN[s]), format!("{} राशि में", SIGN_HI[s]))
                }
            }
        }
        "degree_in_sign" => {
            let l = e.lon(&p)?;
            let (s, d) = ((l / 30.0) as usize % 12, (l % 30.0) as i64);
            push(&p, "degree", format!("at {d}° of {}", SIGN_EN[s]), format!("{} राशि के {d}° पर", SIGN_HI[s]))
        }
        "moon_phase" => {
            let waxing = (e.lon("moon")? - e.lon("sun")?).rem_euclid(360.0) < 180.0;
            let (en, hi) = if waxing {
                ("waxing", "शुक्ल पक्ष का")
            } else {
                ("waning", "कृष्ण पक्ष का")
            };
            push("moon", "phase", en.into(), hi.into())
        }
        "combust" | "strong" | "weak" => {
            let yes = e.eval(&serde_json::json!({ (if k == "weak" { "strong" } else { k }): { "point": p } }))?;
            let (en, hi) = match (k, yes) {
                ("combust", true) => ("combust", "अस्त"),
                ("combust", false) => ("not combust", "अस्त नहीं"),
                (_, true) => ("strong by shadbala", "षड्बल में बली"),
                (_, false) => ("weak by shadbala", "षड्बल में निर्बल"),
            };
            push(&p, if k == "combust" { "combust" } else { "strength" }, en.into(), hi.into())
        }
        "exchange" => {
            let ns = |v: &Value| v.as_array().into_iter().flatten().filter_map(|x| x.as_i64()).collect::<Vec<_>>();
            for i in ns(&a["a"]) {
                for j in ns(&a["b"]) {
                    if i != j && e.eval(&serde_json::json!({"exchange": {"a": [i], "b": [j]}})) == Ok(true) {
                        push(
                            "",
                            "exchange",
                            format!("the {} and {} lords have exchanged signs", ord(i), ord(j)),
                            format!("{} और {} भाव के स्वामियों में राशि परिवर्तन", ord_hi(i), ord_hi(j)),
                        );
                    }
                }
            }
        }
        "count" => {
            let hs = e.houses(&a["in"])?;
            let rs = e.ref_(&a["planets"])?;
            for q in e.planets(&rs)? {
                if hs.contains(&e.house(&q, &from)?) {
                    let (kind, en, hi) = house(e, &q, &from)?;
                    push(&q, kind, en, hi)
                }
            }
        }
        "same_sign" => {
            let ps: Vec<String> =
                a["planets"].as_array().into_iter().flatten().filter_map(|x| x.as_str().map(String::from)).collect();
            if let [p, rest @ ..] = ps.as_slice() {
                let names = |hi| and_list(&rest.iter().map(|q| name(q, hi)).collect::<Vec<_>>(), hi);
                push(p, "joined", format!("with {}", names(false)), format!("{} के साथ", names(true)));
            }
        }
        _ => {}
    }
    Ok(())
}

/// The facts as one line per language, one clause per subject: "Saturn is debilitated in Aries, in the 11th house",
/// "शनि मेष राशि में नीच, एकादश भाव में". `skip`: (subject, kind) pairs the heading already states.
fn reason(e: &mut rules::Engine, cond: &Value, skip: &[(&str, &str)]) -> (String, String) {
    let mut fs = vec![];
    explain(e, cond, &mut fs);
    fs.retain(|f| !skip.contains(&(f.who.as_str(), f.kind)));
    // a dignity already names the sign
    let dig: Vec<String> = fs.iter().filter(|f| f.kind == "dignity").map(|f| f.who.clone()).collect();
    fs.retain(|f| !(f.kind == "sign" && dig.contains(&f.who)));
    let mut who: Vec<&str> = vec![];
    for f in &fs {
        if !who.contains(&f.who.as_str()) {
            who.push(&f.who)
        }
    }
    let (mut en, mut hi) = (vec![], vec![]);
    for w in who {
        let (pe, ph): (Vec<&str>, Vec<&str>) =
            fs.iter().filter(|f| f.who == w).map(|f| (f.en.as_str(), f.hi.as_str())).unzip();
        if w.is_empty() {
            en.push(pe.join("; "));
            hi.push(ph.join("; "));
            continue;
        }
        en.push(format!("{} is {}", name(w, false), pe.join(", ")));
        hi.push(format!("{} {}", name(w, true), ph.join(", ")));
    }
    let en = en.join("; ");
    let mut cs = en.chars();
    (cs.next().map_or(String::new(), |c| c.to_uppercase().chain(cs).collect()), hi.join("; "))
}
