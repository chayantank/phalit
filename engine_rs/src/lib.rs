//! Phalit core: sidereal chart with KP lords, and Vimshottari maha dashas.
//! Chart, lords and ayanamsa; Vimshottari maha dashas (levels=1, balance by longitude).
//! Conventions: longitudes are referred to the MEAN equinox (tropical without nutation minus a
//! mean ayanamsa); houses are Placidus.
//! Ephemeris: the Swiss Ephemeris files of vendor/ephe (1800-2399), embedded in the binary and unpacked to disk on
//! first use (Swiss Ephemeris reads only files): `init_ephemeris(dir)`, else the OS temp dir.
//! A calculation that falls back to Moshier (date outside the files) is an error, not a silent fallback.

use std::os::raw::{c_char, c_int};
use std::path::Path;
use std::sync::{Mutex, OnceLock};

pub mod ashtakavarga;
pub mod atlas;
pub mod avakhada;
pub mod dasha;
pub mod import;
pub mod jaimini;
pub mod kp;
pub mod kp_events;
pub mod matchmaking;
pub mod panchang;
pub mod rectification;
pub mod rules;
pub mod shadbala;
pub mod transits;
pub mod upagraha;
pub mod vargas;

mod ffi {
    use super::*;
    extern "C" {
        pub fn swe_julday(y: c_int, m: c_int, d: c_int, hour: f64, gregflag: c_int) -> f64;
        pub fn swe_revjul(jd: f64, gregflag: c_int, y: *mut c_int, m: *mut c_int, d: *mut c_int, hour: *mut f64);
        pub fn swe_calc_ut(jd_ut: f64, ipl: i32, iflag: i32, xx: *mut f64, serr: *mut c_char) -> i32;
        pub fn swe_houses_ex(
            jd_ut: f64, iflag: i32, lat: f64, lon: f64, hsys: c_int, cusps: *mut f64, ascmc: *mut f64,
        ) -> c_int;
        pub fn swe_set_sid_mode(sid_mode: i32, t0: f64, ayan_t0: f64);
        pub fn swe_get_ayanamsa_ut(jd_ut: f64) -> f64;
        pub fn swe_rise_trans(
            jd_ut: f64, ipl: i32, star: *mut c_char, epheflag: i32, rsmi: i32, geopos: *mut f64, atpress: f64,
            attemp: f64, tret: *mut f64, serr: *mut c_char,
        ) -> i32;
        pub fn swe_rise_trans_true_hor(
            jd_ut: f64, ipl: i32, star: *mut c_char, epheflag: i32, rsmi: i32, geopos: *mut f64, atpress: f64,
            attemp: f64, horhgt: f64, tret: *mut f64, serr: *mut c_char,
        ) -> i32;
        pub fn swe_houses_armc(armc: f64, lat: f64, eps: f64, hsys: c_int, cusps: *mut f64, ascmc: *mut f64) -> c_int;
        pub fn swe_set_ephe_path(path: *const c_char);
        pub fn swe_time_equ(jd_ut: f64, e: *mut f64, serr: *mut c_char) -> i32;
    }
}

// Swiss Ephemeris keeps global state (sidereal mode, caches) and is not thread-safe.
static SWE: Mutex<()> = Mutex::new(());

static EPHE: OnceLock<Result<(), String>> = OnceLock::new();
const EPHE_FILES: [(&str, &[u8]); 3] = [
    ("sepl_18.se1", include_bytes!("../vendor/ephe/sepl_18.se1")),
    ("semo_18.se1", include_bytes!("../vendor/ephe/semo_18.se1")),
    ("seas_18.se1", include_bytes!("../vendor/ephe/seas_18.se1")),
];

/// Hold this around any sequence of Swiss Ephemeris calls (the `_locked`/raw helpers assume it is held).
/// Panics if the ephemeris files cannot be installed (see `init_ephemeris`).
pub(crate) fn swe_lock() -> std::sync::MutexGuard<'static, ()> {
    let g = SWE.lock().unwrap_or_else(|e| e.into_inner());
    if let Err(e) = EPHE.get_or_init(|| install_ephe(&std::env::temp_dir())) {
        panic!("{e}");
    }
    g
}

/// Unpack the embedded ephemeris files into `dir`/kundli_ephe and point Swiss Ephemeris at them. Call once at
/// startup with an app-writable directory (Android has no usable OS temp dir); later calls return the first result.
pub fn init_ephemeris(dir: &Path) -> Result<(), String> {
    let _g = SWE.lock().unwrap_or_else(|e| e.into_inner());
    EPHE.get_or_init(|| install_ephe(dir)).clone()
}

fn install_ephe(dir: &Path) -> Result<(), String> {
    let dir = dir.join("kundli_ephe");
    let err = |e: std::io::Error| format!("Swiss Ephemeris files in {}: {e}", dir.display());
    std::fs::create_dir_all(&dir).map_err(err)?;
    for (name, bytes) in EPHE_FILES {
        let p = dir.join(name);
        if std::fs::read(&p).ok().as_deref() != Some(bytes) {
            let tmp = dir.join(format!("{name}.{}", std::process::id())); // atomic for concurrent processes
            std::fs::write(&tmp, bytes).and_then(|_| std::fs::rename(&tmp, &p)).map_err(|e| {
                let _ = std::fs::remove_file(&tmp);
                err(e)
            })?;
        }
    }
    let path = std::ffi::CString::new(dir.to_str().ok_or("ephemeris dir: not UTF-8")?).map_err(|e| e.to_string())?;
    unsafe { ffi::swe_set_ephe_path(path.as_ptr()) };
    calc(2451545.0, SE_MOON, 0).map(|_| ()).map_err(|e| format!("{e} (dir {})", dir.display()))
}

pub(crate) fn set_sid_mode(mode: i32) {
    unsafe { ffi::swe_set_sid_mode(mode, 0.0, 0.0) }
}
pub(crate) fn get_ayanamsa_ut(jd: f64) -> f64 {
    unsafe { ffi::swe_get_ayanamsa_ut(jd) }
}

/// Python's float `a % b` for b > 0.
pub(crate) fn pymod(a: f64, b: f64) -> f64 {
    a.rem_euclid(b)
}

/// Python's float `a // b` (CPython float_floor_div: exact, unlike (a / b).floor() near integers).
pub(crate) fn pyfloordiv(a: f64, b: f64) -> f64 {
    let m = a % b;
    let mut div = (a - m) / b;
    if m != 0.0 && ((b < 0.0) != (m < 0.0)) {
        div -= 1.0;
    }
    if div != 0.0 {
        let f = div.floor();
        if div - f > 0.5 {
            f + 1.0
        } else {
            f
        }
    } else {
        0.0f64.copysign(a / b)
    }
}

pub(crate) const SE_ECL_NUT: i32 = -1;
pub(crate) const SE_MEAN_NODE: i32 = 10;
pub(crate) const SE_TRUE_NODE: i32 = 11;
pub(crate) const SEFLG_SPEED: i32 = 256;
pub(crate) const SEFLG_NONUT: i32 = 64;
pub(crate) const SEFLG_SWIEPH: i32 = 2;
pub(crate) const SEFLG_SIDEREAL: i32 = 65536;
pub(crate) const SEFLG_EQUATORIAL: i32 = 2048;
pub(crate) const SE_SIDM_LAHIRI: i32 = 1;
pub(crate) const SE_SIDM_RAMAN: i32 = 3; // Raman 1935 Art. 49
pub(crate) const SE_SUN: i32 = 0;
pub(crate) const SE_MOON: i32 = 1;
const SE_GREG_CAL: c_int = 1;

/// Vimshottari order; nakshatra n (0 = Ashvini) is ruled by ORDER[n % 9].
pub const ORDER: [&str; 9] = ["ketu", "venus", "sun", "moon", "mars", "rahu", "jupiter", "saturn", "mercury"];
pub const YEARS: [u32; 9] = [7, 20, 6, 10, 7, 18, 16, 19, 17];
pub const SIGN_LORDS: [&str; 12] =
    ["mars", "venus", "mercury", "moon", "sun", "mercury", "venus", "mars", "jupiter", "saturn", "saturn", "jupiter"];
pub const SIGNS: [&str; 12] = [
    "aries",
    "taurus",
    "gemini",
    "cancer",
    "leo",
    "virgo",
    "libra",
    "scorpio",
    "sagittarius",
    "capricorn",
    "aquarius",
    "pisces",
];
pub const NAKSHATRAS: [&str; 27] = [
    "ashvini",
    "bharani",
    "krittika",
    "rohini",
    "mrigashira",
    "ardra",
    "punarvasu",
    "pushya",
    "ashlesha",
    "magha",
    "purva_phalguni",
    "uttara_phalguni",
    "hasta",
    "chitra",
    "swati",
    "vishakha",
    "anuradha",
    "jyeshtha",
    "mula",
    "purva_ashadha",
    "uttara_ashadha",
    "shravana",
    "dhanishtha",
    "shatabhisha",
    "purva_bhadrapada",
    "uttara_bhadrapada",
    "revati",
];
pub const PLANETS: [&str; 9] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn", "rahu", "ketu"];
pub(crate) const PLANET_IDS: [i32; 7] = [0, 1, 4, 2, 5, 3, 6]; // SE_SUN, SE_MOON, SE_MARS, SE_MERCURY, SE_JUPITER, SE_VENUS, SE_SATURN

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Ayanamsa {
    Lahiri,
    KpNew,
    KpOld,
    Raman,
}

impl Ayanamsa {
    pub fn parse(s: &str) -> Option<Self> {
        match s {
            "lahiri" => Some(Self::Lahiri),
            "kp_new" => Some(Self::KpNew),
            "kp_old" => Some(Self::KpOld),
            "raman" => Some(Self::Raman),
            _ => None,
        }
    }
}

/// Sign (0 = Aries), nakshatra (0 = Ashvini), pada (1-4) and KP lords of a sidereal longitude.
#[derive(Clone, Debug, PartialEq)]
pub struct Lords {
    pub sign: u8,
    pub nakshatra: u8,
    pub pada: u8,
    pub sign_lord: &'static str,
    pub star_lord: &'static str,
    pub sub_lord: &'static str,
    pub subsub_lord: &'static str,
}

#[derive(Clone, Debug)]
pub struct Body {
    pub name: &'static str,
    pub lon: f64,
    pub retro: bool,
    pub lords: Lords,
}

#[derive(Clone, Debug)]
pub struct Cusp {
    pub house: u8,
    pub lon: f64,
    pub lords: Lords,
}

#[derive(Clone, Debug)]
pub struct Chart {
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
    pub ayanamsa: f64,
    pub planets: Vec<Body>,
    pub cusps: Vec<Cusp>,
}

#[derive(Clone, Debug)]
pub struct Dasha {
    pub lord: &'static str,
    pub years: u32,
    pub start_jd: f64,
    pub end_jd: f64,
}

/// Julian day (UT) from a Gregorian date and decimal hour.
pub fn julday(year: i32, month: i32, day: i32, hour: f64) -> f64 {
    unsafe { ffi::swe_julday(year, month, day, hour, SE_GREG_CAL) }
}

/// Gregorian (year, month, day, decimal hour) of a Julian day.
pub fn revjul(jd: f64) -> (i32, i32, i32, f64) {
    let (mut y, mut m, mut d, mut h) = (0, 0, 0, 0.0);
    unsafe { ffi::swe_revjul(jd, SE_GREG_CAL, &mut y, &mut m, &mut d, &mut h) };
    (y, m, d, h)
}

/// JD range of the shipped `*_18.se1` files (1 Jan 1800 to 1 Jan 2400 UT, with a day's margin each side).
pub(crate) const EPHE_JD: (f64, f64) = (2378497.5, 2597640.5);

/// Outside [EPHE_JD] Swiss Ephemeris is never called: a request there leaves its file state broken for every later
/// call in the process on Linux (CI: one out-of-range test failed the next 7), so a user's 1750 birth would break
/// every chart after it.
pub(crate) fn in_ephe_range(jd: f64) -> Result<(), String> {
    if jd.is_finite() && jd >= EPHE_JD.0 && jd < EPHE_JD.1 {
        Ok(())
    } else {
        Err(format!("date outside the ephemeris range 1800-2399 (jd {jd:.1})"))
    }
}

pub(crate) fn calc(jd_ut: f64, ipl: i32, flags: i32) -> Result<[f64; 6], String> {
    in_ephe_range(jd_ut)?;
    let mut xx = [0.0; 6];
    let mut serr = [0 as c_char; 256];
    let r = unsafe { ffi::swe_calc_ut(jd_ut, ipl, flags, xx.as_mut_ptr(), serr.as_mut_ptr()) };
    if r < 0 || r & SEFLG_SWIEPH == 0 {
        // Swiss Ephemeris's reason, without the words that name the temp folder (kept out of what the UI shows)
        let why = unsafe { std::ffi::CStr::from_ptr(serr.as_ptr()) }
            .to_string_lossy()
            .split_whitespace()
            .filter(|w| !w.contains(['/', '\\']))
            .collect::<Vec<_>>()
            .join(" ");
        return Err(format!("Swiss Ephemeris failed (body {ipl}, jd {jd_ut:.1}): {why}"));
    }
    Ok(xx)
}

pub(crate) const YEAR_DAYS_AYA: f64 = 365.2425; // Gregorian mean year for T

/// Mean ayanamsa in degrees.
pub fn ayanamsa(jd_ut: f64, kind: Ayanamsa) -> f64 {
    let _g = swe_lock();
    ayanamsa_locked(jd_ut, kind)
}

pub(crate) fn ayanamsa_locked(jd_ut: f64, kind: Ayanamsa) -> f64 {
    // aya = B + (P*T + A*T^2)/3600, P = 50.2388475"/yr, A = 0.000111"/yr^2
    let (base, epoch) = match kind {
        Ayanamsa::KpOld => (22.0 + 22.0 / 60.0, julday(1900, 1, 1, 0.0)),
        Ayanamsa::KpNew => (22.0 + 22.0 / 60.0 + 30.0 / 3600.0, julday(1900, 4, 15, 0.0)),
        Ayanamsa::Lahiri | Ayanamsa::Raman => unsafe {
            ffi::swe_set_sid_mode(if kind == Ayanamsa::Lahiri { SE_SIDM_LAHIRI } else { SE_SIDM_RAMAN }, 0.0, 0.0);
            return ffi::swe_get_ayanamsa_ut(jd_ut);
        },
    };
    let t = (jd_ut - epoch) / YEAR_DAYS_AYA;
    base + (50.2388475 * t + 0.000111 * t * t) / 3600.0
}

/// Sets Swiss Ephemeris's sidereal mode for `aya` and returns the degrees to add to its SEFLG_SIDEREAL longitudes
/// (and sidereal house cusps) to get `aya`'s. Lahiri and Raman are Swiss Ephemeris modes: 0. KP New and Old are
/// mean formulae (`ayanamsa`), not Swiss modes: Lahiri's longitudes shifted by the difference of the two mean ayanamsas
/// (both are referred to the mean equinox of date, so the shift is exact). Lock held.
pub(crate) fn sid_shift_locked(jd_ut: f64, aya: Ayanamsa) -> f64 {
    match aya {
        Ayanamsa::Lahiri => {
            set_sid_mode(SE_SIDM_LAHIRI);
            0.0
        }
        Ayanamsa::Raman => {
            set_sid_mode(SE_SIDM_RAMAN);
            0.0
        }
        kp => {
            let lahiri = ayanamsa_locked(jd_ut, Ayanamsa::Lahiri);
            lahiri - ayanamsa_locked(jd_ut, kp)
        } // leaves Lahiri set
    }
}

/// Combustion orb from the Sun in degrees: Surya Siddhanta 9.6-9 (tr. Burgess 1860):
/// Jupiter 11, Saturn 15, Mars 17, Venus 8 when retrograde (west setting) else 10, Mercury 12 when retrograde else
/// 14; the Moon 12 (SS 10.1). BPHS and Phaladeepika use "combust" but give no orbs.
/// None for the Sun and the nodes, which are never combust.
pub fn combust_orb(planet: &str, retro: bool) -> Option<f64> {
    match planet {
        "moon" => Some(12.0),
        "mars" => Some(17.0),
        "mercury" => Some(if retro { 12.0 } else { 14.0 }),
        "jupiter" => Some(11.0),
        "venus" => Some(if retro { 8.0 } else { 10.0 }),
        "saturn" => Some(15.0),
        _ => None,
    }
}

/// Whether `planet` at sidereal `lon` is combust (asta): within its orb (combust_orb) of the Sun at `sun`.
/// shortcut: SS 9.4-9 measures the orb in kalamshas (degrees of oblique ascension at the horizon); like the common
/// practice we compare longitudes. Use SS 9.4-5's ascensional difference if the strict rule is needed.
pub fn combust(planet: &str, lon: f64, sun: f64, retro: bool) -> bool {
    let d = (lon - sun).rem_euclid(360.0);
    combust_orb(planet, retro).is_some_and(|orb| d < orb || 360.0 - d < orb)
}

/// Python's `Fraction(x).limit_denominator(max_den)` for a finite x >= 0, as (p, q).
/// Longitudes are snapped this way, so floats within ~1e-12 deg of a boundary land on it.
pub(crate) fn limit_denominator(x: f64, max_den: u128) -> (u128, u128) {
    // exact x = n / d, d a power of two
    let bits = x.to_bits();
    let exp = ((bits >> 52) & 0x7ff) as i32;
    let mant = if exp == 0 { (bits & ((1 << 52) - 1)) << 1 } else { (bits & ((1 << 52) - 1)) | (1 << 52) };
    let e = exp - 1075; // x = mant * 2^e
    let (mut n, mut d): (u128, u128) = if e >= 0 { ((mant as u128) << e, 1) } else { (mant as u128, 1u128 << (-e)) };
    let tz = n.trailing_zeros().min(d.trailing_zeros());
    n >>= tz;
    d >>= tz;
    if d <= max_den {
        return (n, d);
    }
    let den = d;
    let (mut p0, mut q0, mut p1, mut q1) = (0u128, 1u128, 1u128, 0u128);
    loop {
        let a = n / d;
        let q2 = q0 + a * q1;
        if q2 > max_den {
            break;
        }
        (p0, q0, p1, q1) = (p1, q1, p0 + a * p1, q2);
        (n, d) = (d, n - a * d);
    }
    let k = (max_den - q0) / q1;
    if 2 * d * (q0 + k * q1) <= den {
        (p1, q1)
    } else {
        (p0 + k * p1, q0 + k * q1)
    }
}

/// Sign, nakshatra, pada and KP lords, in exact integer arithmetic.
/// Every boundary of the 249 table and of its sub-subs is a multiple of 1/1080 deg
/// (sub = years/9 deg, sub-sub = y1*y2/1080 deg), so we work in units of 1/1080 deg.
pub fn lords(lon: f64) -> Lords {
    const NAK: u128 = 14400; // 13 deg 20' in units
    const FULL: u128 = 360 * 1080;
    let x = lon.rem_euclid(360.0);
    // Below 1e-6 deg there is no boundary to snap to, and the exact denominator would overflow u128.
    let (p, q) = if x < 1e-6 { (0, 1) } else { limit_denominator(x, 1_000_000_000) };
    let u = (p * 1080 / q) % FULL; // floor; a snap onto 360 wraps to 0
    let n = (u / NAK) as usize;
    let mut off = u - n as u128 * NAK;
    let star = n % 9;
    let mut sub = star;
    for k in 0..9 {
        sub = (star + k) % 9;
        let len = YEARS[sub] as u128 * 120;
        if off < len {
            break;
        }
        off -= len;
    }
    let mut subsub = sub;
    for k in 0..9 {
        subsub = (sub + k) % 9;
        let len = (YEARS[sub] * YEARS[subsub]) as u128;
        if off < len {
            break;
        }
        off -= len;
    }
    let sign = (u / 32400) as usize;
    Lords {
        sign: sign as u8,
        nakshatra: n as u8,
        pada: ((u - n as u128 * NAK) / 3600 + 1) as u8,
        sign_lord: SIGN_LORDS[sign],
        star_lord: ORDER[star],
        sub_lord: ORDER[sub],
        subsub_lord: ORDER[subsub],
    }
}

/// Sidereal planets (mean node, Ketu opposite) and Placidus cusps with KP lords (mean node).
/// Above the polar circles Placidus is undefined and Swiss Ephemeris falls back to Porphyry.
pub fn chart(jd_ut: f64, lat: f64, lon: f64, aya: Ayanamsa) -> Result<Chart, String> {
    let _g = swe_lock();
    chart_locked(jd_ut, lat, lon, aya, false)
}

/// As `chart`, with the true node when `true_node`.
pub fn chart_node(jd_ut: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool) -> Result<Chart, String> {
    let _g = swe_lock();
    chart_locked(jd_ut, lat, lon, aya, true_node)
}

/// `chart_node` with the lock held.
pub(crate) fn chart_locked(jd_ut: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool) -> Result<Chart, String> {
    let a = ayanamsa_locked(jd_ut, aya);
    let flags = SEFLG_SPEED | SEFLG_NONUT;
    let mut planets = Vec::with_capacity(9);
    for (i, &pid) in PLANET_IDS.iter().enumerate() {
        let xx = calc(jd_ut, pid, flags)?;
        let l = (xx[0] - a).rem_euclid(360.0);
        planets.push(Body { name: PLANETS[i], lon: l, retro: xx[3] < 0.0, lords: lords(l) });
    }
    let node = calc(jd_ut, if true_node { SE_TRUE_NODE } else { SE_MEAN_NODE }, flags)?;
    for (name, add) in [("rahu", 0.0), ("ketu", 180.0)] {
        let l = (node[0] - a + add).rem_euclid(360.0);
        planets.push(Body { name, lon: l, retro: node[3] < 0.0, lords: lords(l) });
    }
    let nut = calc(jd_ut, SE_ECL_NUT, 0)?[2];
    let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
    unsafe { ffi::swe_houses_ex(jd_ut, 0, lat, lon, b'P' as c_int, c.as_mut_ptr(), ascmc.as_mut_ptr()) };
    let shift = nut + a; // true-equinox cusps -> mean-equinox sidereal
    let cusps = (1..=12)
        .map(|h| {
            let l = (c[h] - shift).rem_euclid(360.0);
            Cusp { house: h as u8, lon: l, lords: lords(l) }
        })
        .collect();
    Ok(Chart { jd_ut, lat, lon, ayanamsa: a, planets, cusps })
}

/// The nine Vimshottari maha dashas from the one running at birth (balance by longitude,
/// year = a number of days). The first starts before birth by its expired part.
/// shortcut: the balance is f64, not an exact fraction; the error is ~1e-13 days. Go exact if sub-periods need it.
pub fn vimshottari_mahadashas(moon_lon: f64, birth_jd: f64, year_days: f64) -> Vec<Dasha> {
    let lon = moon_lon.rem_euclid(360.0);
    let nak = 40.0 / 3.0;
    let n = ((lon * 3.0) / 40.0).floor() as usize;
    let first = n % 9;
    let expired = (lon - n as f64 * nak) / nak * YEARS[first] as f64;
    let mut t = -expired;
    (0..9)
        .map(|k| {
            let i = (first + k) % 9;
            let y = YEARS[i];
            let d = Dasha {
                lord: ORDER[i],
                years: y,
                start_jd: birth_jd + t * year_days,
                end_jd: birth_jd + (t + y as f64) * year_days,
            };
            t += y as f64;
            d
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn table_rows() {
        // row 1, a sign split at 30 deg, and lords(0)
        let l = lords(0.0);
        assert_eq!((l.sign_lord, l.star_lord, l.sub_lord, l.subsub_lord), ("mars", "ketu", "ketu", "ketu"));
        assert_eq!(lords(7.0 / 9.0).sub_lord, "venus"); // row 2 starts at 0deg46'40"
        assert_eq!(lords(7.0 / 9.0 - 1e-9).sub_lord, "ketu");
        assert_eq!(lords(7.0 / 9.0 - 1e-14).sub_lord, "venus"); // snapped onto the boundary
        let r = lords(60.0 + 8.0 + 40.0 / 60.0); // R6 example, row 48
        assert_eq!((r.sign_lord, r.star_lord, r.sub_lord), ("mercury", "rahu", "jupiter"));
        let r = lords(330.0 + 27.0 + 53.0 / 60.0 + 20.0 / 3600.0); // row 249
        assert_eq!(
            (r.sign_lord, r.star_lord, r.sub_lord, r.nakshatra, r.pada),
            ("jupiter", "mercury", "saturn", 26, 4)
        );
        assert_eq!(lords(359.999_999_999_999_9).sign, 0); // snaps onto 360 -> 0
    }

    #[test]
    fn ephemeris_files_no_silent_moshier() {
        assert!(chart(2451545.0, 28.6, 77.2, Ayanamsa::Lahiri).is_ok());
        let e = chart(julday(1700, 1, 1, 0.0), 28.6, 77.2, Ayanamsa::Lahiri).unwrap_err();
        assert!(e.contains("1800-2399"), "{e}");
    }

    #[test]
    fn every_thread_sees_the_ephemeris() {
        // Swiss Ephemeris state must be global (build.rs TLSOFF): the app calls from a thread pool
        assert!(chart(2451545.0, 28.6, 77.2, Ayanamsa::Lahiri).is_ok());
        let others: Vec<_> = (0..4)
            .map(|k| std::thread::spawn(move || chart(2451545.0 + k as f64, 28.6, 77.2, Ayanamsa::Lahiri)))
            .collect();
        for t in others {
            assert!(t.join().unwrap().is_ok());
        }
    }

    #[test]
    fn combustion_orbs() {
        // SS 9.6-9 and 10.1; both sides of the Sun, across 0 deg
        assert!(
            combust("mars", 16.9, 0.0, false)
                && combust("mars", 343.1, 0.0, false)
                && !combust("mars", 17.0, 0.0, false)
        );
        assert!(combust("mercury", 13.0, 0.0, false) && !combust("mercury", 13.0, 0.0, true));
        assert!(
            combust("venus", 359.0, 351.5, true)
                && !combust("venus", 9.5, 1.0, true)
                && combust("venus", 9.5, 1.0, false)
        );
        assert!(
            combust("moon", 111.0, 100.0, false)
                && combust("saturn", 14.9, 0.0, false)
                && !combust("jupiter", 11.0, 0.0, false)
        );
        for p in ["sun", "rahu", "ketu"] {
            assert!(!combust(p, 0.0, 0.0, false));
        }
    }

    #[test]
    fn dashas_sum_to_120_years() {
        let d = vimshottari_mahadashas(100.0, 2451545.0, 365.2422);
        assert!(d[0].start_jd <= 2451545.0 && d[0].end_jd > 2451545.0);
        assert!((d[8].end_jd - d[0].start_jd - 120.0 * 365.2422).abs() < 1e-6);
    }
}
