//! Dashas (BPHS ch. 46 nakshatra dashas, sub-periods, Kalachakra, Kala, Chakra).
//! Tables: content/reference/dashas.yaml (verse refs below). Years are f64, not exact fractions
//! (error ~1e-13 years, microseconds), except that the janma nakshatra, pada and Abhijit arc are found exactly.

use crate::*;
use std::collections::HashMap;

pub const NAKS: [&str; 27] = NAKSHATRAS;
pub const LEVELS: [&str; 5] = ["maha", "antar", "pratyantar", "sookshma", "prana"]; // BPHS 51.1-2, 61.1, 62.1, 63.1

enum Start {
    From(&'static str),
    To(&'static str),
    Add(usize),
    Groups(&'static [&'static [&'static str]]),
}
pub struct System {
    lords: &'static [&'static str],
    years: &'static [u32],
    total: u32,
    start: Start,
}

const SEVEN_LORDS: [&str; 7] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"];
const ASHTOTTARI_LORDS: [&str; 8] = ["sun", "moon", "mars", "mercury", "saturn", "jupiter", "rahu", "venus"];
const ASHTOTTARI_YEARS: [u32; 8] = [6, 15, 8, 17, 10, 19, 12, 21];
const YOGINI_LORDS: [&str; 8] = ["moon", "sun", "jupiter", "mars", "mercury", "saturn", "venus", "rahu"];

/// dashas.yaml systems (BPHS 46.12-43, 46.195-199; Mishra ed. 45.15-36, 47.52-56). Years are aligned with lords.
pub fn system(name: &str) -> Option<System> {
    Some(match name {
        "vimshottari" => System {
            lords: &["sun", "moon", "mars", "rahu", "jupiter", "saturn", "mercury", "ketu", "venus"],
            years: &[6, 10, 7, 18, 16, 19, 17, 7, 20],
            total: 120,
            start: Start::From("krittika"),
        },
        "ashtottari" => System {
            lords: &ASHTOTTARI_LORDS,
            years: &ASHTOTTARI_YEARS,
            total: 108,
            start: Start::Groups(&[
                &["ardra", "punarvasu", "pushya", "ashlesha"],
                &["magha", "purva_phalguni", "uttara_phalguni"],
                &["hasta", "chitra", "swati", "vishakha"],
                &["anuradha", "jyeshtha", "mula"],
                &["purva_ashadha", "uttara_ashadha", "abhijit", "shravana"],
                &["dhanishtha", "shatabhisha", "purva_bhadrapada"],
                &["uttara_bhadrapada", "revati", "ashvini", "bharani"],
                &["krittika", "rohini", "mrigashira"],
            ]),
        },
        "ashtottari_krittika" => System {
            lords: &ASHTOTTARI_LORDS,
            years: &ASHTOTTARI_YEARS,
            total: 108,
            start: Start::Groups(&[
                &["krittika", "rohini", "mrigashira", "ardra"],
                &["punarvasu", "pushya", "ashlesha"],
                &["magha", "purva_phalguni", "uttara_phalguni", "hasta"],
                &["chitra", "swati", "vishakha"],
                &["anuradha", "jyeshtha", "mula", "purva_ashadha"],
                &["uttara_ashadha", "abhijit", "shravana"],
                &["dhanishtha", "shatabhisha", "purva_bhadrapada", "uttara_bhadrapada"],
                &["revati", "ashvini", "bharani"],
            ]),
        },
        "shodashottari" => System {
            lords: &["sun", "mars", "jupiter", "saturn", "ketu", "moon", "mercury", "venus"],
            years: &[11, 12, 13, 14, 15, 16, 17, 18],
            total: 116,
            start: Start::From("pushya"),
        },
        "dwadashottari" => System {
            lords: &["sun", "jupiter", "ketu", "mercury", "rahu", "mars", "saturn", "moon"],
            years: &[7, 9, 11, 13, 15, 17, 19, 21],
            total: 112,
            start: Start::To("revati"),
        },
        "panchottari" => System {
            lords: &["sun", "mercury", "saturn", "mars", "venus", "moon", "jupiter"],
            years: &[12, 13, 14, 15, 16, 17, 18],
            total: 105,
            start: Start::From("anuradha"),
        },
        "shatabdika" => System {
            lords: &["sun", "moon", "venus", "mercury", "jupiter", "mars", "saturn"],
            years: &[5, 5, 10, 10, 20, 20, 30],
            total: 100,
            start: Start::From("revati"),
        },
        "chaturashiti_sama" => System { lords: &SEVEN_LORDS, years: &[12; 7], total: 84, start: Start::From("swati") },
        "dwisaptati_sama" => System {
            lords: &["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn", "rahu"],
            years: &[9; 8],
            total: 72,
            start: Start::From("mula"),
        },
        "shat_trimsha_sama" => {
            System { lords: &YOGINI_LORDS, years: &[1, 2, 3, 4, 5, 6, 7, 8], total: 36, start: Start::From("shravana") }
        }
        "yogini" => System { lords: &YOGINI_LORDS, years: &[1, 2, 3, 4, 5, 6, 7, 8], total: 36, start: Start::Add(3) },
        "shashtihayani" => System {
            lords: &["jupiter", "sun", "mars", "moon", "mercury", "venus", "saturn", "rahu"],
            years: &[10, 10, 10, 6, 6, 6, 6, 6],
            total: 60,
            start: Start::Groups(&[
                &["ashvini", "bharani", "krittika"],
                &["rohini", "mrigashira", "ardra", "punarvasu"],
                &["pushya", "ashlesha", "magha"],
                &["purva_phalguni", "uttara_phalguni", "hasta", "chitra"],
                &["swati", "vishakha", "anuradha"],
                &["jyeshtha", "mula", "purva_ashadha", "uttara_ashadha"],
                &["abhijit", "shravana", "dhanishtha"],
                &["shatabhisha", "purva_bhadrapada", "uttara_bhadrapada", "revati"],
            ]),
        },
        _ => return None,
    })
}

impl System {
    fn years_of(&self, lord: &str) -> u32 {
        self.years[self.lords.iter().position(|&l| l == lord).unwrap()]
    }
}

/// Exact floor(x * num / den) for a finite x >= 0 (x is a dyadic rational, so this is integer arithmetic).
pub(crate) fn floor_mul(x: f64, num: u128, den: u128) -> i64 {
    if x < 1e-3 {
        return (x * num as f64 / den as f64).floor() as i64;
    } // no boundary this small for our tables
    let bits = x.to_bits();
    let (exp, mant) = (((bits >> 52) & 0x7ff) as i32, (bits & ((1 << 52) - 1)) | (1 << 52));
    let e = exp - 1075; // x = mant * 2^e, e in -63..=0 for 1e-3 <= x < 2^53
    if e >= 0 {
        return ((mant as u128) << e) as i64 * num as i64 / den as i64;
    }
    ((mant as u128 * num) / (den << (-e))) as i64
}

/// Exact x >= p/q for x >= 0.
fn ge_frac(x: f64, p: u128, q: u128) -> bool {
    // x >= p/q  <=>  floor(x*q / p) >= 1 (p > 0)
    p == 0 || floor_mul(x, q, p) >= 1
}

const NAK_F: f64 = 40.0 / 3.0;

/// (lord, arc start, arc end, years done in earlier nakshatras of the lord, years this arc carries).
fn birth_dasha(s: &System, lon: f64) -> (&'static str, f64, f64, f64, f64) {
    let lon = pymod(lon, 360.0);
    if let Start::Groups(groups) = s.start {
        // BPHS 46.17-22: 28 arcs with Abhijit from Uttara Ashadha 3/4 (830/3 deg) to Shravana 1/15 (2528/9 deg)
        let mut segs: Vec<(&str, (u128, u128), (u128, u128))> =
            (0..27).map(|i| (NAKS[i], (40 * i as u128, 3), (40 * (i as u128 + 1), 3))).collect();
        segs[20].2 = (830, 3);
        segs[21].1 = (2528, 9);
        segs.insert(21, ("abhijit", (830, 3), (2528, 9)));
        let &(name, a, b) =
            segs.iter().find(|x| ge_frac(lon, x.1 .0, x.1 .1) && !ge_frac(lon, x.2 .0, x.2 .1)).unwrap();
        let gi = groups.iter().position(|g| g.contains(&name)).unwrap();
        let lord = s.lords[gi];
        let share = s.years[gi] as f64 / groups[gi].len() as f64;
        let k = groups[gi].iter().position(|&x| x == name).unwrap();
        return (lord, a.0 as f64 / a.1 as f64, b.0 as f64 / b.1 as f64, share * k as f64, share);
    }
    let n = floor_mul(lon, 3, 40) as usize;
    let ix = |x: &str| NAKS.iter().position(|&y| y == x).unwrap();
    let c = match s.start {
        Start::From(x) => (n + 27 - ix(x)) % 27 + 1,
        Start::To(x) => (ix(x) + 27 - n) % 27 + 1,
        Start::Add(k) => n + 1 + k,
        Start::Groups(_) => unreachable!(),
    };
    let lord = s.lords[(c - 1) % s.lords.len()];
    (lord, n as f64 * NAK_F, (n + 1) as f64 * NAK_F, 0.0, s.years_of(lord) as f64)
}

// --- years -> Julian days --------------------------------------------------------------------------
type Angle = fn(f64) -> (f64, f64);

/// Sidereal mode codes for the KP ayanamsas (the mean formula in lib.rs, not a Swiss Ephemeris mode).
pub const SID_KP_NEW: i32 = -1;
pub const SID_KP_OLD: i32 = -2;

/// The sid_mode for balance "time" and solar-return years that matches a chart's ayanamsa.
pub fn sid_mode_of(aya: Ayanamsa) -> i32 {
    match aya {
        Ayanamsa::Lahiri => SE_SIDM_LAHIRI,
        Ayanamsa::Raman => SE_SIDM_RAMAN,
        Ayanamsa::KpNew => SID_KP_NEW,
        Ayanamsa::KpOld => SID_KP_OLD,
    }
}

// The sid_mode of the running computation (set under the ephemeris lock): the angle functions are plain fns.
static MODE: std::sync::atomic::AtomicI32 = std::sync::atomic::AtomicI32::new(SE_SIDM_LAHIRI);

fn set_mode(sid_mode: i32) {
    MODE.store(sid_mode, std::sync::atomic::Ordering::Relaxed);
    if sid_mode >= 0 {
        set_sid_mode(sid_mode)
    }
}

/// Sidereal longitude and speed. The dates were range-checked ([check_range]), so the ephemeris answers.
fn sid_angle(jd: f64, body: i32) -> (f64, f64) {
    let mode = MODE.load(std::sync::atomic::Ordering::Relaxed);
    if mode >= 0 {
        let r = calc(jd, body, SEFLG_SWIEPH | SEFLG_SIDEREAL | SEFLG_SPEED).expect("range-checked");
        return (r[0], r[3]);
    }
    // KP: as kp.chart, mean-equinox longitude minus the KP ayanamsa
    let r = calc(jd, body, SEFLG_SWIEPH | SEFLG_NONUT | SEFLG_SPEED).expect("range-checked");
    (pymod(r[0] - ayanamsa_locked(jd, if mode == SID_KP_NEW { Ayanamsa::KpNew } else { Ayanamsa::KpOld }), 360.0), r[3])
}
fn sun_angle(jd: f64) -> (f64, f64) {
    sid_angle(jd, SE_SUN)
}
fn moon_angle(jd: f64) -> (f64, f64) {
    sid_angle(jd, SE_MOON)
}

/// Every instant a timeline from birth + lo to birth + hi years can reach must be in the ephemeris files: solar-return
/// and tithi years and balance "time" read the Sun and Moon there (they used to panic).
fn check_range(birth_jd: f64, lo_years: f64, hi_years: f64) -> Result<(), String> {
    let (a, b) = (birth_jd + lo_years * 366.0 - 30.0, birth_jd + hi_years * 366.0 + 30.0);
    if a < julday(1800, 1, 1, 0.0) || b > julday(2399, 12, 31, 0.0) {
        return Err(
            "solar-return and tithi years need every period inside 1800-2399; choose a year length in days".into()
        );
    }
    Ok(())
}
fn elong_angle(jd: f64) -> (f64, f64) {
    let m = calc(jd, SE_MOON, SEFLG_SPEED).expect("range-checked");
    let s = calc(jd, SE_SUN, SEFLG_SPEED).expect("range-checked");
    (pymod(m[0] - s[0], 360.0), m[3] - s[3])
}

/// Newton: the JD near jd where angle == want (mod 360).
fn solve(angle: Angle, want: f64, mut jd: f64) -> f64 {
    for _ in 0..30 {
        let (lon, spd) = angle(jd);
        let d = pymod(want - lon + 180.0, 360.0) - 180.0;
        jd += d / spd;
        if d.abs() < 1e-8 {
            break;
        }
    }
    jd
}

/// Elapsed years -> JD for a year defined by a turning angle (solar return, tithi year).
struct Clock {
    angle: Angle,
    rate: f64,
    a0: f64,
    deg: Vec<f64>,
    jd: Vec<f64>,
}

impl Clock {
    fn new(angle: Angle, jd0: f64, rate: f64) -> Self {
        Clock { angle, rate, a0: angle(jd0).0, deg: vec![0.0], jd: vec![jd0] }
    }
    fn at(&mut self, years: f64) -> f64 {
        let target = years * self.rate;
        let i = self.deg.partition_point(|&d| d <= target).saturating_sub(1);
        let (mut deg, mut jd) = (self.deg[i], self.jd[i]);
        while (target - deg).abs() > 1e-9 {
            let step = (target - deg).clamp(-90.0, 90.0);
            jd = solve(self.angle, pymod(self.a0 + deg + step, 360.0), jd + step / (self.angle)(jd).1);
            deg += step;
            let k = self.deg.partition_point(|&d| d <= deg);
            self.deg.insert(k, deg);
            self.jd.insert(k, jd);
        }
        jd
    }
}

/// A year length: a key of dashas.yaml year_lengths, or a number of days.
#[derive(Clone, Debug, PartialEq)]
pub enum Year {
    Days(f64),
    SolarReturn,
    Tithi,
}

/// Year-length ids saved by older versions, and the id each now has (charts and settings saved before the rename).
pub fn canonical_year(s: &str) -> &str {
    match s {
        "jh_tropical" => "tropical_year",
        "jh_sidereal" => "sidereal_year",
        s => s,
    }
}

impl Year {
    pub fn parse(s: &str) -> Result<Year, String> {
        Ok(Year::Days(match canonical_year(s) {
            "savana" => 360.0,       // SS 1.12-13
            "saura" => 365.2422,     // CRC 1955 p.198-199
            "sidereal" => 365.25636, // CRC 1955 pp.205-206
            // Mean tropical and sidereal years at J2000.0 from the VSOP87 mean elements, Simon et al. (1994), A&A 282,
            // 663: 365.242190 and 365.256363 days (content/reference/dashas.yaml). 365.256364 is the value earlier
            // versions shipped, kept so saved charts keep their dates (0.1 s a year from 365.256363).
            "tropical_year" => 365.24219,
            "sidereal_year" => 365.256364,
            "solar_return" => return Ok(Year::SolarReturn), // SS 1.13
            "tithi" => return Ok(Year::Tithi),              // SS 1.13
            _ => return Err(format!("unknown year length {s:?}")),
        }))
    }
}

enum Conv {
    Days(f64, f64),
    Clock(Clock, HashMap<u64, f64>),
}

impl Conv {
    /// Years from birth lo..hi will be converted (for the range check).
    fn new(year: &Year, birth_jd: f64, lo: f64, hi: f64) -> Result<Conv, String> {
        if !matches!(year, Year::Days(_)) {
            check_range(birth_jd, lo, hi)?
        }
        Ok(match year {
            Year::Days(d) => Conv::Days(birth_jd, *d),
            Year::SolarReturn => Conv::Clock(Clock::new(sun_angle, birth_jd, 360.0), HashMap::new()),
            Year::Tithi => Conv::Clock(Clock::new(elong_angle, birth_jd, 360.0 * 12.0), HashMap::new()),
        })
    }
    fn jd(&mut self, y: f64) -> f64 {
        match self {
            Conv::Days(b, d) => *b + y * *d,
            Conv::Clock(c, cache) => *cache.entry(y.to_bits()).or_insert_with(|| c.at(y)),
        }
    }
}

/// Elapsed part of the arc [a, b) at birth: by arc, or by the Moon's time in it (bhayat / bhabhog, BPHS 46.16).
fn frac(moon_lon: f64, a: f64, b: f64, birth_jd: f64, balance: &str) -> Result<f64, String> {
    match balance {
        "longitude" => Ok((pymod(moon_lon, 360.0) - a) / (b - a)),
        "time" => {
            check_range(birth_jd, -0.1, 0.1)?;
            let here = moon_angle(birth_jd).0;
            if !(a <= here && here < b) {
                return Err(format!("ephemeris Moon {here:.4} is outside the janma nakshatra arc; check ayanamsa"));
            }
            let t0 = solve(moon_angle, a, birth_jd - (here - a) / moon_angle(birth_jd).1);
            let t1 = solve(moon_angle, pymod(b, 360.0), birth_jd + (b - here) / moon_angle(birth_jd).1);
            Ok((birth_jd - t0) / (t1 - t0))
        }
        _ => Err("balance must be 'longitude' or 'time'".into()),
    }
}

/// "YYYY-MM-DD HH:MM UT" (minutes rounded half to even).
pub fn date_str(jd: f64) -> String {
    let (y, m, d, h) = revjul(jd);
    let mins = (h * 60.0).round_ties_even() as i64;
    format!("{y:04}-{m:02}-{d:02} {:02}:{:02} UT", mins / 60, mins % 60)
}

#[derive(Clone, Debug)]
pub struct Period {
    pub lord: &'static str,
    pub level: usize,
    pub years: f64,
    pub start_jd: f64,
    pub end_jd: f64,
    pub sub: Vec<Period>,
}

fn build(
    s: &System, lord: &'static str, start: f64, span: f64, level: usize, levels: usize, conv: &mut Conv,
) -> Period {
    let start_jd = conv.jd(start);
    let mut sub = vec![];
    if level + 1 < levels {
        let i = s.lords.iter().position(|&l| l == lord).unwrap();
        let mut t = start;
        for k in 0..s.lords.len() {
            let l = s.lords[(i + k) % s.lords.len()];
            let child = build(s, l, t, span * s.years_of(l) as f64 / s.total as f64, level + 1, levels, conv);
            t += child.years;
            sub.push(child);
        }
    }
    Period { lord, level, years: span, start_jd, end_jd: conv.jd(start + span), sub }
}

pub struct Timeline {
    pub lord_at_birth: &'static str,
    pub balance_years: f64,
    pub periods: Vec<Period>,
}

/// One full cycle of the system's maha dashas, `levels` deep. sid_mode: Swiss sidereal
/// mode for balance "time" and solar_return (default Lahiri = 1).
pub fn dasha_timeline(
    moon_lon: f64, birth_jd: f64, system_name: &str, levels: usize, year: &Year, balance: &str, sid_mode: i32,
) -> Result<Timeline, String> {
    let s = system(system_name).ok_or_else(|| format!("{system_name}: not computable (unknown system)"))?;
    if !(1..=LEVELS.len()).contains(&levels) {
        return Err(format!("levels must be 1-{}", LEVELS.len()));
    }
    let _g = swe_lock();
    set_mode(sid_mode);
    let (lord, a, b, done, share) = birth_dasha(&s, moon_lon);
    let expired = done + frac(moon_lon, a, b, birth_jd, balance)? * share;
    let mut conv = Conv::new(year, birth_jd, -expired, s.total as f64 - expired)?;
    let i = s.lords.iter().position(|&l| l == lord).unwrap();
    let (mut t, mut periods) = (-expired, vec![]);
    for k in 0..s.lords.len() {
        let l = s.lords[(i + k) % s.lords.len()];
        periods.push(build(&s, l, t, s.years_of(l) as f64, 0, levels, &mut conv));
        t += s.years_of(l) as f64;
    }
    Ok(Timeline { lord_at_birth: lord, balance_years: s.years_of(lord) as f64 - expired, periods })
}

/// The running period at each level for jd: [maha, antar, ...]; empty outside the cycle.
pub fn current_periods(periods: &[Period], jd: f64) -> Vec<&Period> {
    let (mut out, mut nodes) = (vec![], periods);
    while let Some(hit) = nodes.iter().find(|p| p.start_jd <= jd && jd < p.end_jd) {
        out.push(hit);
        nodes = &hit.sub;
    }
    out
}

// --- rasi and time-based dashas ------------------------------------------------------------------
/// A sign or lord period laid end to end: (sign index or lord, years, start_jd, end_jd).
#[derive(Clone, Debug)]
pub struct Span {
    pub key: String,
    pub years: f64,
    pub start_jd: f64,
    pub end_jd: f64,
}

fn spans(items: Vec<(String, f64)>, mut start: f64, conv: &mut Conv) -> Vec<Span> {
    items
        .into_iter()
        .map(|(key, y)| {
            let sp = Span { key, years: y, start_jd: conv.jd(start), end_jd: conv.jd(start + y) };
            start += y;
            sp
        })
        .collect()
}

const KC_SIGN_YEARS: [u32; 12] = [7, 16, 9, 21, 5, 9, 16, 7, 10, 4, 4, 10]; // Mishra ed. 46.5-43

/// Kalachakra type of a nakshatra and its four pada sequences (Mishra ed. 46.9-29; dashas.yaml notes the two readings).
fn kc_type(n: usize) -> (&'static str, [[usize; 9]; 4]) {
    const A: [usize; 10] = [0, 2, 6, 8, 12, 14, 18, 20, 24, 26];
    const B: [usize; 5] = [1, 7, 13, 19, 25];
    const R: [usize; 4] = [3, 9, 15, 21];
    if A.contains(&n) {
        (
            "ashvini",
            [
                [0, 1, 2, 3, 4, 5, 6, 7, 8],
                [9, 10, 11, 7, 6, 5, 3, 4, 2],
                [1, 0, 11, 10, 9, 8, 0, 1, 2],
                [3, 4, 5, 6, 7, 8, 9, 10, 11],
            ],
        )
    } else if B.contains(&n) {
        (
            "bharani",
            [
                [7, 6, 5, 3, 4, 2, 1, 0, 11],
                [10, 9, 8, 0, 1, 2, 3, 4, 5],
                [6, 7, 8, 9, 10, 11, 7, 6, 5],
                [3, 4, 2, 1, 0, 11, 10, 9, 8],
            ],
        )
    } else if R.contains(&n) {
        (
            "rohini",
            [
                [8, 9, 10, 11, 0, 1, 2, 4, 3],
                [5, 6, 7, 11, 10, 9, 8, 7, 6],
                [5, 4, 3, 2, 1, 0, 8, 9, 10],
                [11, 0, 1, 2, 4, 3, 5, 6, 7],
            ],
        )
    } else {
        (
            "mrigashira",
            [
                [11, 10, 9, 8, 7, 6, 5, 4, 3],
                [2, 1, 0, 8, 9, 10, 11, 0, 1],
                [2, 4, 3, 5, 6, 7, 11, 10, 9],
                [8, 7, 6, 5, 4, 3, 2, 1, 0],
            ],
        )
    }
}

pub struct Kalachakra {
    pub kind: &'static str,
    pub pada: usize,
    pub purna_ayu: f64,
    pub expired: f64,
    pub periods: Vec<Span>,
}

/// The nine sign dashas of the birth pada (Mishra ed. 46.33-43). balance "longitude" (46.41) or "time" (46.40).
pub fn kalachakra(
    moon_lon: f64, birth_jd: f64, year: &Year, balance: &str, sid_mode: i32,
) -> Result<Kalachakra, String> {
    let _g = swe_lock();
    set_mode(sid_mode);
    let lon = pymod(moon_lon, 360.0);
    let n = floor_mul(lon, 3, 40) as usize;
    let pada = floor_mul(lon, 3, 10) as usize - 4 * n;
    let (kind, seqs) = kc_type(n);
    let items: Vec<(String, f64)> = seqs[pada].iter().map(|&s| (s.to_string(), KC_SIGN_YEARS[s] as f64)).collect();
    let total: f64 = items.iter().map(|x| x.1).sum();
    let (a, q) = (n as f64 * NAK_F, NAK_F / 4.0);
    let f = if balance == "time" {
        // shortcut: time and arc can disagree on the pada at its edges; clamped
        (frac(moon_lon, a, (n + 1) as f64 * NAK_F, birth_jd, "time")? * 4.0 - pada as f64).clamp(0.0, 1.0)
    } else {
        frac(moon_lon, a + pada as f64 * q, a + (pada + 1) as f64 * q, birth_jd, balance)?
    };
    let mut conv = Conv::new(year, birth_jd, -f * total, total - f * total)?;
    let periods = spans(items, -f * total, &mut conv);
    Ok(Kalachakra { kind, pada: pada + 1, purna_ayu: total, expired: f * total, periods })
}

/// (segment, elapsed ghatis) for Mishra ed. 45.39-42: khanda/sudha = 5 ghatis either side of sunrise/sunset,
/// purna = rest of the day, mugdha = rest of the night. Lock held.
fn sandhya_segment(birth_jd: f64, lat: f64, lon: f64, sunrise: &str) -> Result<(&'static str, f64), String> {
    let (mut ev, mut t) = (vec![], birth_jd - 1.5);
    for _ in 0..4 {
        let (rise, sset, _) = panchang::sun_events_locked(t, lat, lon, sunrise)?;
        ev.push((rise, true));
        ev.push((sset, false));
        t = rise + 0.01;
    }
    ev.sort_by(|a, b| a.partial_cmp(b).unwrap());
    let g = 1.0 / 60.0;
    for w in ev.windows(2) {
        let ((t, rise), (t2, _)) = (w[0], w[1]);
        for (name, a, b) in [
            (if rise { "khanda" } else { "sudha" }, t - 5.0 * g, t + 5.0 * g),
            (if rise { "purna" } else { "mugdha" }, t + 5.0 * g, t2 - 5.0 * g),
        ] {
            if a <= birth_jd && birth_jd < b {
                return Ok((name, (birth_jd - a) / g));
            }
        }
    }
    Err("no sunrise/sunset found near birth (polar day or night?)".into())
}

pub struct KalaDasha {
    pub segment: &'static str,
    pub ghatis: f64,
    pub unit_years: f64,
    pub periods: Vec<Span>,
}

/// Mishra ed. 45.39-44: X = elapsed ghatis x 2/15 (purna, mugdha) or x 4/15 (sandhyas); planet k gets k x X years.
pub fn kala_dasha(birth_jd: f64, lat: f64, lon: f64, year: &Year) -> Result<KalaDasha, String> {
    const LORDS: [&str; 9] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn", "rahu", "ketu"];
    let _g = swe_lock();
    let (seg, gh) = sandhya_segment(birth_jd, lat, lon, "crc")?;
    let x = gh * if matches!(seg, "purna" | "mugdha") { 2.0 } else { 4.0 } / 15.0;
    let items: Vec<(String, f64)> =
        LORDS.iter().enumerate().map(|(k, p)| (p.to_string(), x * (k + 1) as f64)).collect();
    set_mode(SE_SIDM_LAHIRI); // Kala dasha years are counted on Lahiri
    let total = items.iter().map(|x| x.1).sum();
    let periods = spans(items, 0.0, &mut Conv::new(year, birth_jd, 0.0, total)?);
    Ok(KalaDasha { segment: seg, ghatis: gh, unit_years: x, periods })
}

/// Mishra ed. 45.45-46: from the lagna (night), the lagna lord's sign (day) or the 2nd (sandhya); 10 years each.
pub fn chakra_dasha(
    birth_jd: f64, lat: f64, lon: f64, lagna_sign: usize, lagna_lord_sign: usize, year: &Year,
) -> Result<(&'static str, Vec<Span>), String> {
    let _g = swe_lock();
    let (seg, _) = sandhya_segment(birth_jd, lat, lon, "crc")?;
    let first = match seg {
        "mugdha" => lagna_sign,
        "purna" => lagna_lord_sign,
        _ => (lagna_sign + 1) % 12,
    };
    let items = (0..12).map(|k| (((first + k) % 12).to_string(), 10.0)).collect();
    set_mode(SE_SIDM_LAHIRI);
    Ok((seg, spans(items, 0.0, &mut Conv::new(year, birth_jd, 0.0, 120.0)?)))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn floor_mul_exact() {
        assert_eq!(floor_mul(13.333333333333332, 3, 40), 0); // the double just below 40/3
        assert_eq!(floor_mul(40.0 / 3.0, 3, 40), 1); // 40/3 rounds up
        assert_eq!(floor_mul(80.0, 3, 40), 6);
        assert!(ge_frac(830.0 / 3.0 + 1e-13, 830, 3));
    }

    #[test]
    fn old_year_ids_still_parse() {
        assert_eq!(Year::parse("jh_sidereal"), Year::parse("sidereal_year"));
        assert_eq!(Year::parse("jh_tropical"), Ok(Year::Days(365.24219)));
        assert_eq!(canonical_year("jh_sidereal"), "sidereal_year");
        assert_eq!(canonical_year("saura"), "saura");
    }
}

#[cfg(test)]
mod edge_case_tests {
    use super::*;

    #[test]
    fn solar_return_years_near_the_ephemeris_ends_error_cleanly() {
        // a birth in 1805 used to panic with a temp path in the message
        let e = dasha_timeline(146.0, julday(1805, 6, 1, 6.0), "vimshottari", 1, &Year::SolarReturn, "longitude", 1)
            .err()
            .unwrap();
        assert!(e.contains("1800-2399") && !e.contains('/'), "{e}");
        assert!(dasha_timeline(
            146.0,
            julday(1805, 6, 1, 6.0),
            "vimshottari",
            1,
            &Year::Days(365.2422),
            "longitude",
            1
        )
        .is_ok());
        assert!(dasha_timeline(146.0, julday(1990, 6, 1, 6.0), "vimshottari", 1, &Year::Tithi, "longitude", 1).is_ok());
        assert!(kalachakra(146.0, julday(2385, 6, 1, 6.0), &Year::SolarReturn, "longitude", 1).is_err());
    }

    #[test]
    fn balance_by_time_follows_the_charts_ayanamsa() {
        // 15 Aug 1984 05:00 UT, Delhi, Raman: by time 12.20 y on Lahiri's Moon, 10.15 y on Raman's
        let jd = julday(1984, 8, 15, 5.0);
        for aya in [Ayanamsa::Raman, Ayanamsa::KpNew, Ayanamsa::Lahiri] {
            let moon = chart(jd, 28.6, 77.2, aya).unwrap().planets[1].lon;
            let by = |b| {
                dasha_timeline(moon, jd, "vimshottari", 1, &Year::Days(365.2422), b, sid_mode_of(aya))
                    .unwrap()
                    .balance_years
            };
            assert!((by("time") - by("longitude")).abs() < 0.2, "{aya:?}: {} vs {}", by("time"), by("longitude"));
        }
        // KP New with the Moon in the first minutes of a nakshatra: it errored ("outside the janma nakshatra arc")
        let start = (0..2000)
            .map(|k| jd + k as f64 * 0.01)
            .find(|&t| {
                let m = chart(t, 28.6, 77.2, Ayanamsa::KpNew).unwrap().planets[1].lon;
                m % (40.0 / 3.0) < 0.05
            })
            .unwrap();
        let moon = chart(start, 28.6, 77.2, Ayanamsa::KpNew).unwrap().planets[1].lon;
        assert!(dasha_timeline(moon, start, "vimshottari", 1, &Year::Days(365.2422), "time", SID_KP_NEW).is_ok());
    }
}
