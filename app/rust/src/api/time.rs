//! Bridge API for the Dasha, Transit and Panchang views. Thin: all astrology is in engine_rs; this file validates
//! input, converts times to the place's wall clock (engine_rs::atlas) and names things from the UI glossary.
use engine_rs::{
    self as core, ashtakavarga as akv, atlas, dasha, jaimini, panchang as pc, rectification as rect, transits as tr,
};
use std::collections::HashMap;
use std::sync::{Arc, Mutex, OnceLock};

/// A natal chart as these views need it. tz: IANA zone of the place; None = times shown in UT.
/// country (ISO code) and admin1 (GeoNames state) of the place select the South Asian regional-time rules
/// (data/geo/tz_overrides_south_asia.yaml); None where unknown.
pub struct TimeChart {
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
    pub ayanamsa: String,
    pub true_node: bool,
    pub tz: Option<String>,
    pub country: Option<String>,
    pub admin1: Option<String>,
}

/// A moment: UT Julian day, and the wall clock at the place as naive seconds since 1970-01-01 (UT when no zone).
pub struct Moment {
    pub jd: f64,
    pub local: i64,
}

pub(crate) fn check_place(lat: f64, lon: f64) -> Result<(), String> {
    if !(-90.0..=90.0).contains(&lat) || !(-180.0..=180.0).contains(&lon) {
        return Err("latitude must be -90..90 and longitude -180..180".into());
    }
    Ok(())
}

/// Wall-clock converter for a place, and the zone label at `jd`. With the place's country and admin1 the South Asian
/// regional rules apply as on the birth form (LMT before 1906, Bombay and Calcutta time, war time), each date by
/// the rule's default reading.
/// tz: an IANA zone, a fixed offset "UTC+05:30" (charts with a typed offset store the zone "manual"), or None (UT).
fn clock(
    lat: f64, lon: f64, tz: &Option<String>, country: &Option<String>, admin1: &Option<String>, jd: f64,
) -> Result<(impl Fn(f64) -> Moment, String), String> {
    let fixed = tz.as_deref().and_then(fixed_offset);
    let place = tz.as_ref().filter(|_| fixed.is_none()).map(|tz| atlas::Place {
        id: 0,
        name: String::new(),
        admin1: admin1.clone(),
        admin2: None,
        country: country.clone(),
        lat,
        lon,
        elevation: None,
        population: 0,
        tz: tz.clone(),
        matched: None,
        name_hi: None,
        admin1_hi: None,
    });
    let zone = match (&place, fixed) {
        (Some(p), _) => atlas::from_ut(atlas::utc_from_jd(jd), p, None)?.reading.zone_name,
        (None, Some(_)) => tz.clone().unwrap(),
        _ => "UT".into(),
    };
    Ok((
        move |jd: f64| {
            let utc = atlas::utc_from_jd(jd);
            let local = place
                .as_ref()
                .and_then(|p| atlas::from_ut(utc, p, None).ok())
                .map_or(utc + fixed.unwrap_or(0), |r| r.reading.local);
            Moment { jd, local }
        },
        zone,
    ))
}

/// "UTC+05:30" or "UTC-03:00:00" as seconds east of UT; None for anything else.
fn fixed_offset(tz: &str) -> Option<i64> {
    let s = tz.strip_prefix("UTC")?;
    let sign = match s.chars().next()? {
        '+' => 1,
        '-' => -1,
        _ => return None,
    };
    let p: Vec<i64> = s[1..].split(':').map(|x| x.parse().ok()).collect::<Option<_>>()?;
    if p.is_empty() || p.len() > 3 {
        return None;
    }
    Some(sign * (p[0] * 3600 + p.get(1).unwrap_or(&0) * 60 + p.get(2).unwrap_or(&0)))
}

fn natal(c: &TimeChart) -> Result<(core::Chart, core::Ayanamsa), String> {
    check_place(c.lat, c.lon)?;
    let aya = core::Ayanamsa::parse(&c.ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    Ok((core::chart_node(c.jd_ut, c.lat, c.lon, aya, c.true_node)?, aya))
}

/// English UI label from content/i18n/glossary.yaml; key = the engine's name, lower case, spaces as underscores.
fn term(section: &str, name: &str) -> String {
    static G: OnceLock<HashMap<(String, String), String>> = OnceLock::new();
    let g = G.get_or_init(|| {
        let doc =
            &yaml_rust2::YamlLoader::load_from_str(include_str!("../../../../content/i18n/glossary.yaml")).unwrap()[0];
        let mut m = HashMap::new();
        for (sec, body) in doc.as_hash().unwrap() {
            for it in body["items"].as_vec().into_iter().flatten() {
                if let (Some(s), Some(id), Some(en)) = (sec.as_str(), it["id"].as_str(), it["en"].as_str()) {
                    m.insert((s.to_string(), id.to_string()), en.to_string());
                }
            }
        }
        m
    });
    let id = name.to_lowercase().replace(' ', "_");
    g.get(&(section.to_string(), id)).cloned().unwrap_or_else(|| name.to_string())
}

// --- dashas ---------------------------------------------------------------------------------------

const NAKSHATRA_SYSTEMS: [&str; 12] = [
    "vimshottari",
    "ashtottari",
    "ashtottari_krittika",
    "shodashottari",
    "dwadashottari",
    "panchottari",
    "shatabdika",
    "chaturashiti_sama",
    "dwisaptati_sama",
    "shat_trimsha_sama",
    "yogini",
    "shashtihayani",
];

/// Every system the engine computes: the nakshatra systems, then Kalachakra, Kala, Chakra and Jaimini Chara.
#[flutter_rust_bridge::frb(sync)]
pub fn dasha_systems() -> Vec<String> {
    NAKSHATRA_SYSTEMS.iter().chain(&["kalachakra", "kala", "chakra", "chara"]).map(|s| s.to_string()).collect()
}

/// One period. lord: a planet id ("saturn") or, in rasi dashas, a sign id ("cancer").
pub struct DashaRow {
    pub lord: String,
    pub years: f64,
    pub start: Moment,
    pub end: Moment,
    pub has_sub: bool,
}

pub struct DashaView {
    /// Children of the node at `path` (the maha dashas for an empty path).
    pub rows: Vec<DashaRow>,
    /// Index at each level of the period running at `at_jd`, maha first; empty outside the cycle.
    pub now: Vec<u32>,
    /// Years of the first maha dasha left at birth (systems that start before birth).
    pub balance_years: Option<f64>,
    /// System facts the engine reports (Kalachakra group and pada, Kala segment, ...); empty when none.
    pub detail: String,
    pub zone: String,
}

struct Node {
    lord: String,
    years: f64,
    start: f64,
    end: f64,
    sub: Vec<Node>,
}
struct Tree {
    nodes: Vec<Node>,
    balance: Option<f64>,
    detail: String,
}

fn period(p: &dasha::Period) -> Node {
    Node {
        lord: p.lord.into(),
        years: p.years,
        start: p.start_jd,
        end: p.end_jd,
        sub: p.sub.iter().map(period).collect(),
    }
}

fn spans(v: &[dasha::Span], signs: bool) -> Vec<Node> {
    v.iter()
        .map(|s| Node {
            lord: if signs { core::SIGNS[s.key.parse::<usize>().unwrap()].into() } else { s.key.clone() },
            years: s.years,
            start: s.start_jd,
            end: s.end_jd,
            sub: vec![],
        })
        .collect()
}

fn build_tree(c: &TimeChart, system: &str, year: &str, balance: &str) -> Result<Tree, String> {
    let (ch, aya) = natal(c)?;
    let sid = dasha::sid_mode_of(aya);
    let y = match year.parse::<f64>() {
        Ok(d) if d > 0.0 => dasha::Year::Days(d),
        _ => dasha::Year::parse(year)?,
    };
    let moon = ch.planets[1].lon;
    let lagna = ch.cusps[0].lords.sign as usize;
    let sign_of = |p: &str| ch.planets.iter().find(|b| b.name == p).unwrap().lords.sign as usize;
    Ok(match system {
        "kalachakra" => {
            let k = dasha::kalachakra(moon, c.jd_ut, &y, balance, sid)?;
            Tree {
                balance: Some(k.periods[0].years - k.expired),
                nodes: spans(&k.periods, true),
                detail: format!("{} group, pada {}, full span {} years", cap(k.kind), k.pada, k.purna_ayu),
            }
        }
        "kala" => {
            let k = dasha::kala_dasha(c.jd_ut, c.lat, c.lon, &y)?;
            Tree {
                balance: None,
                nodes: spans(&k.periods, false),
                detail: format!(
                    "Born in the {} part, {:.2} ghatis in; unit {:.4} years",
                    k.segment, k.ghatis, k.unit_years
                ),
            }
        }
        "chakra" => {
            let (seg, v) = dasha::chakra_dasha(c.jd_ut, c.lat, c.lon, lagna, sign_of(core::SIGN_LORDS[lagna]), &y)?;
            Tree { balance: None, nodes: spans(&v, true), detail: format!("Born in the {seg} part") }
        }
        "chara" => {
            let dasha::Year::Days(days) = y else { return Err("Chara dasha needs a year length in days".into()) };
            let pos = |lon: f64| jaimini::Pos { sign: (lon / 30.0).floor() as usize % 12, deg: lon % 30.0 };
            let sc = jaimini::SChart {
                lagna: pos(ch.cusps[0].lon),
                planets: ch.planets.iter().map(|b| (b.name, pos(b.lon))).collect(),
            };
            let mut t = c.jd_ut;
            let nodes: Vec<Node> = jaimini::chara_dasha(&sc, "minus_one", 2)
                .into_iter()
                .map(|(s, yrs)| {
                    let n = Node {
                        lord: core::SIGNS[s].into(),
                        years: yrs as f64,
                        start: t,
                        end: t + yrs as f64 * days,
                        sub: vec![],
                    };
                    t = n.end;
                    n
                })
                .collect();
            let detail = if nodes.len() == 12 {
                "One cycle: a sign has 13 years (own sign and exalted lord), and the sources give no second-cycle rule for it"
            } else {
                "Two cycles from birth; count rule: minus one"
            };
            Tree { balance: None, nodes, detail: detail.into() }
        }
        _ => {
            let t = dasha::dasha_timeline(moon, c.jd_ut, system, 5, &y, balance, sid)?;
            Tree {
                balance: Some(t.balance_years),
                nodes: t.periods.iter().map(period).collect(),
                detail: String::new(),
            }
        }
    })
}

fn cap(s: &str) -> String {
    s[..1].to_uppercase() + &s[1..]
}

/// The dasha tree for a chart and options, built once and kept (the last 8 option sets).
fn tree(chart: &TimeChart, system: &str, year: &str, balance: &str) -> Result<Arc<Tree>, String> {
    static CACHE: Mutex<Vec<(String, Arc<Tree>)>> = Mutex::new(Vec::new());
    let key = format!(
        "{} {} {} {} {} {system} {year} {balance}",
        chart.jd_ut, chart.lat, chart.lon, chart.ayanamsa, chart.true_node
    );
    if let Some((_, t)) = CACHE.lock().unwrap_or_else(|e| e.into_inner()).iter().find(|(k, _)| *k == key) {
        return Ok(t.clone());
    }
    let t = Arc::new(build_tree(chart, system, year, balance)?); // outside the lock: other views keep reading
    let mut c = CACHE.lock().unwrap_or_else(|e| e.into_inner());
    if c.len() >= 8 {
        c.remove(0);
    }
    c.push((key, t.clone()));
    Ok(t)
}

/// Builds and caches the tree [dasha] reads. Async: runs on a bridge worker thread, not the UI thread.
pub fn dasha_prepare(chart: TimeChart, system: String, year: String, balance: String) -> Result<(), String> {
    tree(&chart, &system, &year, &balance).map(|_| ())
}

/// Periods of `system` under `path` (indices from the maha level down), and the path running at `at_jd`.
/// year: a dashas.yaml year length key or a number of days; balance: longitude | time.
/// The whole tree (5 levels for nakshatra systems) is built once per chart and options and kept for the next call.
/// ~40 ms with a year in days but ~3 s with solar_return/tithi years (a Newton solve per boundary): the UI awaits
/// [dasha_prepare] (async, off the UI thread) first, so this sync call only reads the cached tree.
#[flutter_rust_bridge::frb(sync)]
pub fn dasha(
    chart: TimeChart, system: String, year: String, balance: String, path: Vec<u32>, at_jd: f64,
) -> Result<DashaView, String> {
    let tree = tree(&chart, &system, &year, &balance)?;
    let mut nodes = &tree.nodes;
    for &i in &path {
        nodes = &nodes.get(i as usize).ok_or("no such period")?.sub;
    }
    let (mut now, mut level) = (vec![], &tree.nodes);
    while let Some(i) = level.iter().position(|n| n.start <= at_jd && at_jd < n.end) {
        now.push(i as u32);
        level = &level[i].sub;
    }
    let (at, zone) = clock(chart.lat, chart.lon, &chart.tz, &chart.country, &chart.admin1, at_jd)?;
    Ok(DashaView {
        rows: nodes
            .iter()
            .map(|n| DashaRow {
                lord: n.lord.clone(),
                years: n.years,
                start: at(n.start),
                end: at(n.end),
                has_sub: !n.sub.is_empty(),
            })
            .collect(),
        now,
        balance_years: tree.balance,
        detail: tree.detail.clone(),
        zone,
    })
}

/// The time bar's dasha step: the next (back: previous) start or end of a period down to `depth` levels (1 = maha,
/// 3 = pratyantar), 1e-7 day past it; None outside the tree. Same tree, options and cache as [dasha].
#[flutter_rust_bridge::frb(sync)]
pub fn dasha_boundary(
    chart: TimeChart, system: String, year: String, balance: String, at_jd: f64, back: bool, depth: u32,
) -> Result<Option<f64>, String> {
    fn walk(v: &[Node], depth: u32, out: &mut Vec<f64>) {
        for n in v {
            out.extend([n.start, n.end]);
            if depth > 1 {
                walk(&n.sub, depth - 1, out)
            }
        }
    }
    let mut all = vec![];
    walk(&tree(&chart, &system, &year, &balance)?.nodes, depth, &mut all);
    let b = if back {
        all.into_iter().filter(|&t| t < at_jd - 1e-6).reduce(f64::max)
    } else {
        all.into_iter().filter(|&t| t > at_jd + 1e-6).reduce(f64::min)
    };
    Ok(b.map(|t| t + 1e-7))
}

// --- time bar and rectification -------------------------------------------------------------------

/// The time bar's event steps (engine rectification::next_boundary): kind lagna_sign | d9_lagna | tithi | nakshatra |
/// sign:N (N = 0 Sun .. 8 Ketu); the instant just after the next (back: previous) change, None beyond 1100 days.
#[flutter_rust_bridge::frb(sync)]
pub fn next_boundary(chart: TimeChart, kind: String, at_jd: f64, back: bool) -> Result<Option<f64>, String> {
    let (_, aya) = natal(&chart)?;
    rect::next_boundary(&kind, at_jd, back, chart.lat, chart.lon, aya)
}

/// One change near the birth time. kind: lagna_sign | d9_lagna (from/to: sign ids) | moon_pada (from/to: 0-107,
/// nakshatra * 4 + pada - 1) | antardasha (from/to: planet ids).
pub struct BoundaryEvent {
    pub kind: String,
    pub at: Moment,
    pub from: String,
    pub to: String,
    /// Minutes from the birth time.
    pub offset_min: f64,
}

/// The rectification hints: every change of lagna sign, navamsa lagna, Moon pada and
/// antardasha lord within the birth time +- window_min, in time order.
#[flutter_rust_bridge::frb(sync)]
pub fn boundary_scan(chart: TimeChart, window_min: f64) -> Result<Vec<BoundaryEvent>, String> {
    let (_, aya) = natal(&chart)?;
    let (at, _) = clock(chart.lat, chart.lon, &chart.tz, &chart.country, &chart.admin1, chart.jd_ut)?;
    let val = |kind: &str, v: &rect::Val| match v {
        rect::Val::N(n) if kind != "moon_pada" => core::SIGNS[*n as usize].to_string(),
        rect::Val::N(n) => n.to_string(),
        rect::Val::L(l) => l.to_string(),
    };
    Ok(rect::boundary_scan(chart.jd_ut, chart.lat, chart.lon, window_min, aya)?
        .iter()
        .map(|e| BoundaryEvent {
            kind: e.kind.into(),
            at: at(e.jd),
            from: val(e.kind, &e.from),
            to: val(e.kind, &e.to),
            offset_min: (e.jd - chart.jd_ut) * 1440.0,
        })
        .collect())
}

// --- transits -------------------------------------------------------------------------------------

pub struct Position {
    pub id: String,
    pub lon: f64,
    pub retro: bool,
}

pub struct TransitRow {
    pub id: String,
    pub lon: f64,
    pub retro: bool,
    pub nakshatra: String,
    pub pada: u8,
    pub house_from_moon: u8,
    pub house_from_lagna: u8,
    pub favourable_house: bool,
    /// favourable | unfavourable | obstructed | relieved (PD 26.3-8)
    pub status: String,
    pub vedha_house: Option<u8>,
    pub vedha_by: Vec<String>,
    /// The body's own ashtakavarga points in the sign (the seven only), and the sign's sarva total.
    pub bindus: Option<u32>,
    pub sav: u32,
}

pub struct Ingress {
    pub id: String,
    pub sign: u8,
    pub at: Moment,
}

pub struct TransitView {
    pub asc_lon: f64,
    pub natal: Vec<Position>,
    pub rows: Vec<TransitRow>,
    /// Saturn from the natal Moon: Sade Sati phase 1-3 (12th, 1st, 2nd), 0 = none; ashtama = 8th; kantaka = 4th,
    /// 7th or 10th. A popular convention: transits.yaml notes Sade Sati is not in the classics it checked.
    pub sade_sati_phase: u8,
    pub ashtama: bool,
    pub kantaka: bool,
    /// When Sade Sati next begins (phase 0) or ends (Saturn enters the 3rd from the Moon); None beyond 40 years.
    pub sade_sati_change: Option<Moment>,
    /// Next sign change of Mars, Jupiter, Saturn, Rahu and Ketu after at_jd.
    pub ingresses: Vec<Ingress>,
    pub zone: String,
}

/// Transits at `at_jd` against the natal chart. table: bphs | bj (ashtakavarga); vedha: pd | raman.
/// Async (~0.4 s on an M-series Mac, the ingress scans): runs on a bridge worker thread.
pub fn transits(chart: TimeChart, at_jd: f64, table: String, vedha: String) -> Result<TransitView, String> {
    let (ch, aya) = natal(&chart)?;
    let now = core::chart_node(at_jd, chart.lat, chart.lon, aya, chart.true_node)?;
    let lagna = ch.cusps[0].lords.sign;
    let moon = ch.planets[1].lords.sign as usize;
    let signs: akv::Signs =
        std::array::from_fn(|i| if i < 7 { ch.planets[i].lords.sign as usize } else { lagna as usize });
    let rows = tr::transits(&signs, at_jd, aya, chart.true_node, &table, &vedha)?;
    let (at, zone) = clock(chart.lat, chart.lon, &chart.tz, &chart.country, &chart.admin1, at_jd)?;
    let sat = rows[6].g.house;
    let phase = match sat {
        12 => 1,
        1 => 2,
        2 => 3,
        _ => 0,
    };
    let target = if phase == 0 { (moon + 11) % 12 } else { (moon + 2) % 12 };
    let mut ingresses = vec![];
    for b in [2usize, 4, 6, 7, 8] {
        let s = now.planets[b].lords.sign as usize;
        // Saturn can stay ~2.7 years in a sign; the mean nodes never move forward, so the +1 search just runs out.
        let next = [(s + 1) % 12, (s + 11) % 12]
            .into_iter()
            .filter_map(|t| {
                tr::next_ingress(b, t, at_jd, aya, chart.true_node, 1100.0, 1e-7)
                    .transpose()
                    .map(|r| r.map(|jd| (t, jd)))
            })
            .collect::<Result<Vec<_>, _>>()?;
        if let Some(&(t, jd)) = next.iter().min_by(|a, b| a.1.total_cmp(&b.1)) {
            ingresses.push(Ingress { id: core::PLANETS[b].into(), sign: t as u8, at: at(jd) });
        }
    }
    ingresses.sort_by(|a, b| a.at.jd.total_cmp(&b.at.jd));
    Ok(TransitView {
        asc_lon: ch.cusps[0].lon,
        natal: ch.planets.iter().map(|b| Position { id: b.name.into(), lon: b.lon, retro: b.retro }).collect(),
        rows: rows
            .iter()
            .zip(&now.planets)
            .map(|(r, b)| TransitRow {
                id: b.name.into(),
                lon: b.lon,
                retro: b.retro,
                nakshatra: term("nakshatras", pc::NAK_NAMES[b.lords.nakshatra as usize]),
                pada: b.lords.pada,
                house_from_moon: r.g.house,
                house_from_lagna: (r.sign as u8 + 12 - lagna) % 12 + 1,
                favourable_house: r.g.favourable_house,
                status: r.g.status.into(),
                vedha_house: r.g.vedha_house,
                vedha_by: r.g.vedha_by.iter().map(|s| s.to_string()).collect(),
                bindus: r.bindus,
                sav: r.sav,
            })
            .collect(),
        sade_sati_phase: phase,
        ashtama: sat == 8,
        kantaka: [4, 7, 10].contains(&sat),
        sade_sati_change: tr::next_ingress(6, target, at_jd, aya, chart.true_node, 40.0 * 365.25, 1e-7)?.map(&at),
        ingresses,
        zone,
    })
}

// --- panchang -------------------------------------------------------------------------------------

pub struct Limb {
    pub number: u32,
    pub name: String,
    pub start: Moment,
    pub end: Moment,
}

pub struct DayPart {
    /// rahu_kalam | yamagandam | gulika_kalam, or a planet id for the eighths of day and night.
    pub id: String,
    pub start: Moment,
    pub end: Moment,
}

pub struct PanchangView {
    /// Civil date at the place, "YYYY-MM-DD"; the Hindu day runs from its sunrise to the next.
    pub date: String,
    pub zone: String,
    pub sunrise: Moment,
    pub sunset: Moment,
    pub next_sunrise: Moment,
    pub vara: String,
    pub vara_lord: String,
    pub tithi: Vec<Limb>,
    /// Paksha of each tithi segment.
    pub paksha: Vec<String>,
    pub nakshatra: Vec<Limb>,
    pub yoga: Vec<Limb>,
    pub karana: Vec<Limb>,
    pub kalas: Vec<DayPart>,
    pub day_eighths: Vec<DayPart>,
    pub night_eighths: Vec<DayPart>,
    /// The 24 horas from sunrise by the `hora` method: id = the hora lord.
    pub horas: Vec<DayPart>,
    /// On the civil date; None when the Moon does not rise or set that day.
    pub moonrise: Option<Moment>,
    pub moonset: Option<Moment>,
    /// At `at_jd`, from the natal Moon (when a natal chart is given): MC 4.11-12 and MC 4.1, in the panchang's ayanamsa.
    pub tara: Option<TaraBala>,
    pub chandra: Option<ChandraBala>,
    pub month: String,
    pub adhika: bool,
    pub samvatsara: String,
    pub saka: i64,
}

pub struct TaraBala {
    /// 1-9 and its name (janma .. atimaitra), the round 1-3, and good | bad | mixed.
    pub tara: u32,
    pub name: String,
    pub round: u32,
    pub verdict: String,
}

pub struct ChandraBala {
    /// House of the Moon from the natal Moon's sign; good in 1, 3, 6, 7, 10, 11 (vedha not applied).
    pub house: u32,
    pub good: bool,
}

/// Panchang of the civil date at the place on which `at_jd` falls. sunrise: crc | hindu | astronomical;
/// month: amanta | purnimanta; karana: brihat_samhita | surya_siddhanta; ayanamsa: the chart's (lahiri | raman |
/// kp_new | kp_old). country/admin1: as TimeChart. hora: equal | kala (engine_rs::panchang::horas).
#[allow(clippy::too_many_arguments)]
#[flutter_rust_bridge::frb(sync)]
pub fn panchang(
    lat: f64, lon: f64, tz: Option<String>, at_jd: f64, sunrise: String, month: String, karana: String, abhijit: bool,
    natal_jd: Option<f64>, ayanamsa: String, country: Option<String>, admin1: Option<String>, hora: String,
) -> Result<PanchangView, String> {
    check_place(lat, lon)?;
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let (at, zone) = clock(lat, lon, &tz, &country, &admin1, at_jd)?;
    let here = at(at_jd);
    let (y, m, d, ..) = atlas::ymdhms(here.local);
    // shortcut: one UT offset for the whole day (the cursor's); a DST change inside the day shifts the midnight used
    // to find sunrise by an hour, which never moves sunrise itself.
    let tz_h = (here.local - atlas::utc_from_jd(at_jd)) as f64 / 3600.0;
    let (y, m, d) = (y as i32, m as i32, d as i32);
    let p = pc::panchang(y, m, d, lat, lon, tz_h, &sunrise, &karana, abhijit, &month, aya)?;
    let (rise, set) = pc::moon_events(y, m, d, lat, lon, tz_h)?;
    // the natal Moon in the panchang's ayanamsa, as its own Moon
    let moon = natal_jd.map(|jd| core::chart(jd, lat, lon, aya).map(|c| c.planets[1].lon)).transpose()?;
    let sid = dasha::sid_mode_of(aya);
    let tara = moon.map(|nm| pc::tara_bala(at_jd, nm, sid)).transpose()?.map(|(tara, name, round, verdict)| TaraBala {
        tara: tara as u32,
        name: name.to_lowercase(),
        round: round as u32,
        verdict: verdict.into(),
    });
    let chandra = moon
        .map(|nm| pc::chandra_bala(at_jd, nm, sid))
        .transpose()?
        .map(|(house, good)| ChandraBala { house: house as u32, good });
    let limbs = |v: &[pc::Segment], sec: &str| {
        v.iter()
            .map(|s| Limb { number: s.number as u32, name: term(sec, &s.name), start: at(s.start), end: at(s.end) })
            .collect()
    };
    let parts = pc::day_parts(p.vara.0 - 1, p.sunrise, p.sunset, p.next_sunrise);
    let eighths =
        |v: &[(&str, f64, f64)]| v.iter().map(|x| DayPart { id: x.0.into(), start: at(x.1), end: at(x.2) }).collect();
    let kala = |id: &str, (a, b): (f64, f64)| DayPart { id: id.into(), start: at(a), end: at(b) };
    Ok(PanchangView {
        date: format!("{y:04}-{m:02}-{d:02}"),
        zone,
        sunrise: at(p.sunrise),
        sunset: at(p.sunset),
        next_sunrise: at(p.next_sunrise),
        vara: term("varas", p.vara.1),
        vara_lord: p.vara.2.into(),
        tithi: limbs(&p.tithi, "tithis"),
        paksha: p.paksha.iter().map(|s| term("pakshas", s)).collect(),
        nakshatra: limbs(&p.nakshatra, "nakshatras"),
        yoga: limbs(&p.yoga, "yogas"),
        karana: limbs(&p.karana, "karanas"),
        kalas: vec![
            kala("rahu_kalam", p.rahu_kalam),
            kala("yamagandam", p.yamagandam),
            kala("gulika_kalam", p.gulika_kalam),
        ],
        day_eighths: eighths(&parts[0]),
        night_eighths: eighths(&parts[1]),
        horas: eighths(&pc::horas(y, m, d, lat, lon, tz_h, &sunrise, &hora)?),
        moonrise: rise.map(&at),
        moonset: set.map(&at),
        tara,
        chandra,
        month: p.lunar_month.name.into(),
        adhika: p.lunar_month.adhika,
        samvatsara: p.samvatsara.1.into(),
        saka: p.samvatsara.2,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn chart(tz: &str) -> TimeChart {
        TimeChart {
            jd_ut: 2451545.0,
            lat: 13.0,
            lon: 77.58,
            ayanamsa: "lahiri".into(),
            true_node: false,
            tz: Some(tz.into()),
            country: None,
            admin1: None,
        }
    }

    fn pan(tz: Option<&str>, natal: Option<f64>) -> PanchangView {
        panchang(
            13.0,
            77.58,
            tz.map(String::from),
            2461000.0,
            "crc".into(),
            "amanta".into(),
            "brihat_samhita".into(),
            false,
            natal,
            "lahiri".into(),
            None,
            None,
            "equal".into(),
        )
        .unwrap()
    }

    fn vim(c: TimeChart, at: f64) -> DashaView {
        dasha(c, "vimshottari".into(), "saura".into(), "longitude".into(), vec![], at).unwrap()
    }

    #[test]
    fn a_fixed_offset_reads_as_its_zone() {
        // a chart with a typed offset (zone "manual"): the views pass "UTC+05:30" and get IST's wall clock
        assert_eq!(fixed_offset("UTC+05:30"), Some(19800));
        assert_eq!(fixed_offset("UTC-03:00:30"), Some(-10830));
        assert_eq!(fixed_offset("Asia/Kolkata"), None);
        let (a, b) = (vim(chart("UTC+05:30"), 2461000.0), vim(chart("Asia/Kolkata"), 2461000.0));
        assert_eq!(a.zone, "UTC+05:30");
        let starts = |v: &DashaView| v.rows.iter().map(|r| r.start.local).collect::<Vec<_>>();
        assert_eq!(starts(&a), starts(&b));
        let (p, q) = (pan(Some("UTC+05:30"), None), pan(Some("Asia/Kolkata"), None));
        assert_eq!((p.date, p.sunrise.local), (q.date, q.sunrise.local));
        assert!(transits(chart("UTC+05:30"), 2461000.0, "bphs".into(), "pd".into()).is_ok());
    }

    #[test]
    fn old_bombay_dates_read_bombay_time() {
        // 1 Jan 1900, Bombay: IANA alone gives Madras railway time (+05:21:10); the regional rule gives Bombay time
        // (+04:51:00, tz_overrides_south_asia.yaml bombay_time_pre1906) once the place's country is known
        let at = core::julday(1900, 1, 1, 6.0);
        let p = |country: Option<&str>| {
            panchang(
                18.94,
                72.84,
                Some("Asia/Kolkata".into()),
                at,
                "crc".into(),
                "amanta".into(),
                "brihat_samhita".into(),
                false,
                None,
                "lahiri".into(),
                country.map(String::from),
                Some("Maharashtra".into()),
                "equal".into(),
            )
            .unwrap()
        };
        let (iana, bombay) = (p(None), p(Some("IN")));
        assert!((iana.sunrise.jd - bombay.sunrise.jd).abs() < 1e-6); // the same sunrise (searched from another local midnight)
                                                                     // +05:21:10 - +04:51:00 = 30 min 10 s, give or take the rounding of each local second
        assert!(
            (iana.sunrise.local - bombay.sunrise.local - (30 * 60 + 10)).abs() <= 1,
            "{} / {}",
            iana.zone,
            bombay.zone
        );
        assert!(bombay.zone.contains("Bombay"), "{}", bombay.zone);
        let mut c = chart("Asia/Kolkata");
        (c.lat, c.lon, c.jd_ut, c.country, c.admin1) =
            (18.94, 72.84, at, Some("IN".into()), Some("Maharashtra".into()));
        let d = vim(c, at + 1.0);
        assert!(d.zone.contains("Bombay"), "{}", d.zone);
    }

    #[test]
    fn true_node_reaches_dasha_and_transits() {
        let mut c = chart("Asia/Kolkata");
        let mean = transits(chart("Asia/Kolkata"), 2461000.0, "bphs".into(), "pd".into()).unwrap();
        c.true_node = true;
        let tru = transits(c, 2461000.0, "bphs".into(), "pd".into()).unwrap();
        assert!((mean.rows[7].lon - tru.rows[7].lon).abs() > 0.01, "Rahu");
        assert!((mean.natal[7].lon - tru.natal[7].lon).abs() > 0.01, "natal Rahu");
        assert_eq!(mean.rows[0].lon, tru.rows[0].lon);
        // panchang in another ayanamsa: same tithi, the nakshatra ends move
        let k = panchang(
            13.0,
            77.58,
            Some("Asia/Kolkata".into()),
            2461000.0,
            "crc".into(),
            "amanta".into(),
            "brihat_samhita".into(),
            false,
            None,
            "kp_new".into(),
            None,
            None,
            "equal".into(),
        )
        .unwrap();
        let l = pan(Some("Asia/Kolkata"), None);
        assert_eq!(k.tithi[0].end.jd, l.tithi[0].end.jd);
        assert_ne!(k.nakshatra[0].end.jd, l.nakshatra[0].end.jd);
    }

    #[test]
    fn panchang_brings_horas_moon_and_balas() {
        let p = pan(Some("Asia/Kolkata"), Some(2451545.0));
        assert_eq!(p.horas.len(), 24);
        assert_eq!(p.horas[0].id, p.vara_lord); // the first hora is the day lord's (MM vivaha 32)
        assert_eq!(p.horas[0].start.jd, p.sunrise.jd);
        assert!(p.moonrise.is_some() || p.moonset.is_some());
        let t = p.tara.unwrap();
        assert!((1..=9).contains(&t.tara) && (1..=3).contains(&t.round));
        assert!((1..=12).contains(&p.chandra.unwrap().house));
        assert!(pan(None, None).tara.is_none());
        // equal horas: the 12th ends at sunset; kala horas follow the lagna and do not
        assert_eq!(p.horas[11].end.jd, p.sunset.jd);
        let kala = panchang(
            13.0,
            77.58,
            Some("Asia/Kolkata".into()),
            2461000.0,
            "crc".into(),
            "amanta".into(),
            "brihat_samhita".into(),
            false,
            None,
            "lahiri".into(),
            None,
            None,
            "kala".into(),
        )
        .unwrap();
        assert_eq!(
            (kala.horas.len(), kala.horas[0].start.jd, kala.horas[23].end.jd),
            (24, p.sunrise.jd, p.next_sunrise.jd)
        );
        assert_ne!(kala.horas[11].end.jd, p.sunset.jd);
    }

    #[test]
    fn time_bar_steps() {
        let c = || chart("Asia/Kolkata");
        let b = next_boundary(c(), "tithi".into(), 2461000.0, false).unwrap().unwrap();
        assert!(b > 2461000.0 && b < 2461000.0 + 1.2);
        let d = |at, back| {
            dasha_boundary(c(), "vimshottari".into(), "saura".into(), "longitude".into(), at, back, 3).unwrap().unwrap()
        };
        let (n, p) = (d(2461000.0, false), d(2461000.0, true));
        assert!(p < 2461000.0 && 2461000.0 < n);
        assert_ne!(vim(c(), n).now, vim(c(), n - 2e-7).now); // a new period runs from the step's instant
        let ev = boundary_scan(c(), 120.0).unwrap();
        assert!(ev.iter().any(|e| e.kind == "lagna_sign" && core::SIGNS.contains(&e.from.as_str())));
        assert!(ev.windows(2).all(|w| w[0].offset_min <= w[1].offset_min));
    }
}
