//! Shadbala, bhava bala and ishta/kashta: BPHS ch. 26-28 (constants from
//! content/reference/shadbala.yaml, verse refs below). Strengths in virupas. Planet order: vargas::SEVEN.
//! Cheshta of Mars-Saturn uses Surya Siddhanta (Burgess 1860) mean places and sighrocca.

use crate::vargas::{idx, relationship, varga, SEVEN};
use crate::*;

pub const SAPTA: [u32; 7] = [1, 2, 3, 7, 9, 12, 30];
const SIGN_NAMES: [&str; 12] = SIGNS;
/// Exaltation (sign, degree), BPHS 3.49-50 (core.yaml); debilitation is 180 deg away.
const EXALT: [(usize, f64); 7] = [(0, 10.0), (1, 3.0), (9, 28.0), (5, 15.0), (3, 5.0), (11, 27.0), (6, 20.0)];
/// Moolatrikona (sign, from, to deg), BPHS 3.51-54.
const MT: [(usize, f64, f64); 7] =
    [(4, 0.0, 20.0), (1, 3.0, 30.0), (0, 0.0, 12.0), (5, 15.0, 20.0), (8, 0.0, 10.0), (6, 0.0, 15.0), (10, 0.0, 20.0)];

fn exalt_point(p: usize) -> f64 {
    (30 * EXALT[p].0) as f64 + EXALT[p].1
}
pub fn debilitation_point(p: usize) -> f64 {
    exalt_point(p) + 180.0
}

/// Shorter arc between two longitudes, 0-180.
pub fn arc(a: f64, b: f64) -> f64 {
    let d = pymod(a - b, 360.0);
    if d > 180.0 {
        360.0 - d
    } else {
        d
    }
}

/// Longitudes: the seven (SEVEN order), then rahu, ketu.
pub type Lons9 = [f64; 9];
fn seven(l: &Lons9) -> [f64; 7] {
    l[..7].try_into().unwrap()
}
fn sign_of(x: f64) -> usize {
    pyfloordiv(x, 30.0) as usize
}

// --- Sthana bala ---------------------------------------------------------------------------------
/// 27.1: (longitude - deep debilitation point) reduced to <= 180, / 3.
pub fn uchcha(p: usize, lon: f64) -> f64 {
    arc(lon, exalt_point(p) + 180.0) / 3.0
}

/// Dignity in varga Dn (3.51-58, 45.8-10); exaltation adds exalted/debilitated (28.7-9).
pub fn dignity(p: usize, n: u32, lons: &Lons9, exaltation: bool) -> &'static str {
    let v = varga(lons[p], n, "bphs").expect("bphs varga");
    if let Some(s) = v.sign {
        let (s, deg) = (s as usize, pymod(lons[p], 30.0));
        if exaltation && s == EXALT[p].0 && !(n == 1 && (p == 1 || p == 3) && deg >= EXALT[p].1) {
            return "exalted";
        }
        if exaltation && s == (EXALT[p].0 + 6) % 12 {
            return "debilitated";
        }
        if s == MT[p].0 && (n != 1 || (MT[p].1 <= deg && deg < MT[p].2)) {
            return "moolatrikona";
        }
    }
    relationship(SEVEN[p], v.lord, &seven(lons))
}

fn sapta_points(d: &str) -> f64 {
    // 27.2-4: moolatrikona 45, own 30, great friend 20, friend 15, neutral 10, enemy 4, great enemy 2
    match d {
        "moolatrikona" => 45.0,
        "own" => 30.0,
        "great_friend" => 20.0,
        "friend" => 15.0,
        "neutral" => 10.0,
        "enemy" => 4.0,
        _ => 2.0,
    }
}

pub fn saptavargaja(p: usize, lons: &Lons9) -> [f64; 7] {
    SAPTA.map(|n| sapta_points(dignity(p, n, lons, false)))
}

/// 27.4.5: Moon and Venus 15 each for an even rasi and navamsa; the others for odd ones.
pub fn ojayugma(p: usize, lon: f64) -> f64 {
    let want_even = p == 1 || p == 5;
    [sign_of(lon), varga(lon, 9, "bphs").unwrap().sign.unwrap() as usize]
        .iter()
        .filter(|&&s| (s % 2 == 1) == want_even)
        .count() as f64
        * 15.0
}

/// 27.5: kendra 60, panaphara 30, apoklima 15 (whole signs from the lagna).
pub fn kendradi(lon: f64, asc: f64) -> f64 {
    match (sign_of(lon) + 12 - sign_of(asc)) % 12 + 1 {
        1 | 4 | 7 | 10 => 60.0,
        2 | 5 | 8 | 11 => 30.0,
        _ => 15.0,
    }
}

/// Mishra ed. 43.18: male (Sun, Mars, Jupiter) 1st decanate, neuter (Mercury, Saturn) 2nd, female 3rd: 15.
pub fn drekkana(p: usize, lon: f64) -> f64 {
    let part = pyfloordiv(pymod(lon, 30.0), 10.0) as usize;
    let want = match p {
        0 | 2 | 4 => 0,
        3 | 6 => 1,
        _ => 2,
    };
    if part == want {
        15.0
    } else {
        0.0
    }
}

// --- Dig bala ------------------------------------------------------------------------------------
/// 27.7: weak point IC (Sun, Mars), descendant (Jupiter, Mercury), MC (Venus, Moon), lagna (Saturn).
pub fn dig(p: usize, lon: f64, asc: f64, mc: f64) -> f64 {
    let point = match p {
        0 | 2 => mc + 180.0,
        4 | 3 => asc + 180.0,
        5 | 1 => mc,
        _ => asc,
    };
    arc(lon, point) / 3.0
}

// --- Kala bala -----------------------------------------------------------------------------------
/// 27.8-9: Moon, Mars, Saturn 2 x nata; Sun, Jupiter, Venus 60 - 2 x nata; Mercury 60.
pub fn nathonnata(p: usize, apparent_hours: f64) -> f64 {
    let h = pymod(apparent_hours, 24.0);
    let nata = 30.0 - h.min(24.0 - h) * 2.5;
    match p {
        3 => 60.0,
        1 | 2 | 6 => 2.0 * nata,
        _ => 60.0 - 2.0 * nata,
    }
}

/// 3.11 benefic: not Sun/Mars/Saturn/nodes; Moon waxing; Mercury not in a malefic's sign. `planet`: 0-8.
pub fn is_benefic(p: usize, lons: &Lons9) -> bool {
    match p {
        0 | 2 | 6 | 7 | 8 => false,
        1 => pymod(lons[1] - lons[0], 360.0) < 180.0,
        3 => {
            let s = sign_of(lons[3]);
            !(0..9).any(|q| q != 3 && sign_of(lons[q]) == s && !is_benefic(q, lons))
        }
        _ => true,
    }
}

/// 27.10-11 paksha bala. rule "verse" (Moon, Mercury, Jupiter, Venus benefic) or "3.11".
pub fn paksha(p: usize, lons: &Lons9, rule: &str) -> f64 {
    let b = arc(lons[1], lons[0]) / 3.0;
    let benefic = if rule == "verse" { matches!(p, 1 | 3 | 4 | 5) } else { is_benefic(p, lons) };
    if benefic {
        b
    } else {
        60.0 - b
    }
}

/// 27.12: Mercury/Sun/Saturn in the day thirds, Moon/Venus/Mars in the night thirds; Jupiter always.
pub fn tribhaga(p: usize, jd: f64, sunrise: f64, sunset: f64, next_sunrise: f64) -> f64 {
    if p == 4 {
        return 60.0;
    }
    let day = jd < sunset;
    let (a, b) = if day { (sunrise, sunset) } else { (sunset, next_sunrise) };
    let third = ((3.0 * (jd - a) / (b - a)) as i64).min(2) as usize;
    let lord = if day { [3, 0, 6][third] } else { [1, 5, 2][third] };
    if lord == p {
        60.0
    } else {
        0.0
    }
}

/// 27.13: days from Creation, 714,404,108,573 at 1 Jan 1860 (JDN 2400411).
pub fn ahargana(jdn: i64) -> i64 {
    714_404_108_573 + jdn - 2_400_411
}

fn weekday(rem: i64) -> usize {
    (rem - 1).rem_euclid(7) as usize
}

/// 27.13 lords of year, month, day, hora (indices into SEVEN, which starts on Sunday's lord).
pub fn kala_lords(jd: f64, sunrise: f64, next_sunrise: f64, jdn: i64) -> [usize; 4] {
    let a = ahargana(jdn);
    let day = weekday(a.rem_euclid(7));
    let k = ((24.0 * (jd - sunrise) / (next_sunrise - sunrise)) as i64).min(23) as usize;
    [
        weekday((a.div_euclid(360) * 3 + 1).rem_euclid(7)),
        weekday((a.div_euclid(30) * 2 + 1).rem_euclid(7)),
        day,
        (day + 5 * k) % 7,
    ]
}

pub fn varsha_masa_dina_hora(p: usize, lords: &[usize; 4]) -> f64 {
    lords.iter().zip([15.0, 30.0, 45.0, 60.0]).filter(|(l, _)| **l == p).map(|x| x.1).sum::<f64>()
}

/// 27.15-17 Notes: 60 x (23.45 +/- kranti) / 46.9.
pub fn ayana_base(p: usize, decl: f64) -> f64 {
    let e = 23.45;
    let signed = if p == 3 {
        decl.abs()
    } else if matches!(p, 0 | 2 | 4 | 5) {
        decl
    } else {
        -decl
    };
    60.0 * (e + signed) / (2.0 * e)
}

/// Mishra ed. 43.27-29: khandas 45, 33, 12 per 30 deg of bhuja.
pub fn ayana_verse(p: usize, sayana_lon: f64) -> f64 {
    let lon = pymod(sayana_lon, 360.0);
    let b = pymod(lon, 180.0).min(180.0 - pymod(lon, 180.0));
    let k = [45.0, 33.0, 12.0];
    let i = (pyfloordiv(b, 30.0) as usize).min(2);
    let x = k[..i].iter().sum::<f64>() + (b - (30 * i) as f64) * k[i] / 30.0;
    let south = lon >= 180.0;
    let plus = if p == 3 {
        true
    } else if p == 1 || p == 6 {
        south
    } else {
        !south
    };
    (if plus { 90.0 + x } else { 90.0 - x }) / 3.0
}

/// Ayana bala; method "verse" (default) or "declination"; double_sun doubles the Sun's.
pub fn ayana(p: usize, decl: f64, sayana_lon: f64, method: &str, double_sun: bool) -> f64 {
    let v = if method == "verse" { ayana_verse(p, sayana_lon) } else { ayana_base(p, decl) };
    v * if p == 0 && double_sun { 2.0 } else { 1.0 }
}

/// 27.14: 60/7 x sevenths (Saturn 1 ... Sun 7).
pub fn naisargika(p: usize) -> f64 {
    60.0 * [7.0, 6.0, 2.0, 3.0, 4.0, 5.0, 1.0][p] / 7.0
}

// --- Drishti -------------------------------------------------------------------------------------
/// Aspect value of planet p on a point d deg ahead (26.6-12; Jupiter per Mishra ed. 43.11).
pub fn drishti(p: usize, d: f64) -> f64 {
    let d = pymod(d, 360.0);
    let (s, x) = (pyfloordiv(d, 30.0) as i64, pymod(d, 30.0));
    let r = match (p, s) {
        (6, 1) => Some(2.0 * x),
        (6, 9) => Some(2.0 * (30.0 - x)),
        (6, 2) => Some(60.0 - x / 2.0),
        (6, 8) => Some(x + 30.0),
        (2, 3) | (2, 7) => Some(60.0 - x),
        (2, 2) => Some(1.5 * x + 15.0),
        (2, 6) => Some(60.0),
        (4, 3) | (4, 7) => Some(x / 2.0 + 45.0),
        (4, 4) | (4, 8) => Some(60.0 - 2.0 * x),
        _ => None,
    };
    if let Some(r) = r {
        return r;
    }
    if (6..=9).contains(&s) {
        return (300.0 - d) / 2.0;
    }
    match s {
        5 => 2.0 * x,
        4 => 30.0 - x,
        3 => 30.0 + (30.0 - x) / 2.0,
        2 => x + 15.0,
        1 => x / 2.0,
        _ => 0.0,
    }
}

/// 27.19: +1/4 benefic drishti, -1/4 malefic, plus the whole of Mercury's and Jupiter's.
fn aspect_sum(target: f64, lons: &Lons9, skip: Option<usize>) -> f64 {
    let mut total = 0.0;
    for q in 0..7 {
        if Some(q) == skip {
            continue;
        }
        let v = drishti(q, target - lons[q]);
        total += if is_benefic(q, lons) { v / 4.0 } else { -v / 4.0 };
        if q == 3 || q == 4 {
            total += v;
        }
    }
    total
}

pub fn drik(p: usize, lons: &Lons9) -> f64 {
    aspect_sum(lons[p], lons, Some(p))
}

// --- Cheshta of Mars-Saturn (27.24-25) from the Surya Siddhanta -----------------------------------
const AGE: i128 = 1_577_917_828; // SS 1.37 civil days per Age
const EPOCH_DAYS: i128 = 714_404_108_572; // days from creation at 1 Jan 1860 Ujjayini midnight (Burgess p.34)

/// (mean, sighrocca, mandocca) for Mars..Saturn (index 2-6), SS 1.29-53.
pub fn ss_elements(p: usize, jd_ut: f64) -> (f64, f64, f64) {
    let days = jd_ut + 75.78333 / 360.0 - 2400410.5;
    let lon = |revs: i128, period: i128| {
        pymod(((revs * EPOCH_DAYS % period) as f64 + revs as f64 * days) / period as f64, 1.0) * 360.0
    };
    let sun = lon(4_320_000, AGE);
    let own = match p {
        2 => lon(2_296_832, AGE),
        4 => lon(364_220, AGE),
        6 => lon(146_568, AGE),
        _ => sun,
    };
    let sighra = match p {
        3 => lon(17_937_060, AGE),
        5 => lon(7_022_376, AGE),
        _ => sun,
    };
    let apsis = [0, 0, 204, 368, 900, 535, 39][p]; // revolutions per Aeon of 1000 Ages, SS 1.41-42
    (own, sighra, lon(apsis, AGE * 1000))
}

/// SS 2.34-45 equation of the apsis (manda) or conjunction (sighra), degrees.
pub fn ss_equation(p: usize, sighra: bool, kendra: f64) -> f64 {
    // epicycles (even, odd quadrant), SS 2.34-38
    let (even, odd) = if sighra {
        [(0, 0), (0, 0), (235, 232), (133, 132), (70, 72), (262, 260), (39, 40)][p]
    } else {
        [(0, 0), (0, 0), (75, 72), (30, 28), (33, 32), (12, 11), (49, 48)][p]
    };
    let (s, c) = (kendra.to_radians().sin(), kendra.to_radians().cos());
    let pp = even as f64 + (odd - even) as f64 * s.abs();
    let hyp = if sighra { (1.0 + pp / 360.0 * c).hypot(pp / 360.0 * s) } else { 1.0 };
    (pp / 360.0 * s / hyp).asin().to_degrees()
}

/// SS 2.43-44 true longitude (Burgess p.71).
pub fn ss_true(p: usize, mean: f64, sighrocca: f64, mandocca: f64) -> f64 {
    let eq = |sighra: bool, apex: f64, lon: f64| ss_equation(p, sighra, apex - lon);
    let p1 = mean + eq(true, sighrocca, mean) / 2.0;
    let p2 = p1 + eq(false, mandocca, p1) / 2.0;
    let p3 = mean + eq(false, mandocca, p2);
    pymod(p3 + eq(true, sighrocca, p3), 360.0)
}

/// 27.24-25 cheshta kendra; true_lon None = SS true longitude.
pub fn sighra_kendra(p: usize, jd_ut: f64, true_lon: Option<f64>) -> f64 {
    let (mean, sighra, mandocca) = ss_elements(p, jd_ut);
    let t = true_lon.unwrap_or_else(|| ss_true(p, mean, sighra, mandocca));
    pymod(sighra - mean - (pymod(t - mean + 180.0, 360.0) - 180.0) / 2.0, 360.0)
}

pub fn cheshta_bala(kendra: f64) -> f64 {
    arc(kendra, 0.0) / 3.0
}

// --- inputs and totals ---------------------------------------------------------------------------
#[derive(Clone, Debug)]
pub struct ShadChart {
    pub jd: f64,
    pub lon: Lons9,
    pub decl: [f64; 7],
    pub asc: f64,
    pub mc: f64,
    pub madhyas: [f64; 12],
    pub ayanamsa: f64,
    pub cheshta_kendra: Option<[f64; 5]>,
    pub sunrise: f64,
    pub sunset: f64,
    pub next_sunrise: f64,
    pub jdn: i64,
    pub apparent_hours: f64,
}

/// The shadbala chart from the ephemeris (Lahiri, mean node; cheshta "surya_siddhanta" or "modern").
pub fn chart_from_ephemeris(jd: f64, lat: f64, lon_east: f64, cheshta: &str) -> Result<ShadChart, String> {
    chart_with(jd, lat, lon_east, cheshta, Ayanamsa::Lahiri, false)
}

/// Sripati bhava madhyas (12, house 1 first), the ascendant and the MC, sidereal in `aya`: the quadrants trisected
/// in longitude (Raman, Manual Ch. X Art. 83-88 pp.68-71), which is Swiss Ephemeris's Porphyry 'O'
/// (tested against Raman's printed madhyas). Defined at every latitude. Lock held.
pub(crate) fn madhyas_locked(jd: f64, lat: f64, lon_east: f64, aya: Ayanamsa) -> ([f64; 12], f64, f64) {
    let shift = sid_shift_locked(jd, aya);
    let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
    unsafe {
        ffi::swe_houses_ex(
            jd,
            SEFLG_SWIEPH | SEFLG_SIDEREAL,
            lat,
            lon_east,
            b'O' as std::os::raw::c_int,
            c.as_mut_ptr(),
            ascmc.as_mut_ptr(),
        )
    };
    let sid = |x: f64| pymod(x + shift, 360.0);
    (std::array::from_fn(|i| sid(c[i + 1])), sid(ascmc[0]), sid(ascmc[1]))
}

/// Arambha (starting) sandhi of each bhava: the mid-point of the previous madhya and its own (Raman, Manual Art.
/// 89-90 pp.72-74). A bhava runs from its sandhi to the next one.
pub fn sandhis(m: &[f64; 12]) -> [f64; 12] {
    std::array::from_fn(|i| {
        let a = m[(i + 11) % 12];
        pymod(a + pymod(m[i] - a, 360.0) / 2.0, 360.0)
    })
}

/// Bhava 1-12 of a longitude: the one whose arambha sandhi it has passed and whose next sandhi it has not (Raman,
/// Manual Art. 89-90: a planet's bhava is decided by the sandhis, not by the sign).
pub fn bhava_of(lon: f64, sandhis: &[f64; 12]) -> u8 {
    (0..12).find(|&i| pymod(lon - sandhis[i], 360.0) < pymod(sandhis[(i + 1) % 12] - sandhis[i], 360.0)).unwrap_or(0)
        as u8
        + 1
}

/// Sripati bhavas (bhava chalit) of a moment and place in `aya`: (madhyas, arambha sandhis), house 1 first.
pub fn sripati(jd: f64, lat: f64, lon_east: f64, aya: Ayanamsa) -> Result<([f64; 12], [f64; 12]), String> {
    in_ephe_range(jd)?;
    let _g = swe_lock();
    let (m, _, _) = madhyas_locked(jd, lat, lon_east, aya);
    Ok((m, sandhis(&m)))
}

/// As chart_from_ephemeris in ayanamsa `aya`, with the true node when `true_node`. Lahiri + mean node is exactly
/// the default chart; other ayanamsas shift every longitude, cusp and the ayanamsa itself (sid_shift_locked).
pub fn chart_with(
    jd: f64, lat: f64, lon_east: f64, cheshta: &str, aya: Ayanamsa, true_node: bool,
) -> Result<ShadChart, String> {
    if cheshta != "surya_siddhanta" && cheshta != "modern" {
        return Err(format!("cheshta: {cheshta}"));
    }
    let _g = swe_lock();
    let shift = sid_shift_locked(jd, aya);
    let sid = |x: f64| pymod(x + shift, 360.0);
    let flg = SEFLG_SWIEPH | SEFLG_SIDEREAL;
    let mut lons = [0.0; 9];
    let mut decl = [0.0; 7];
    for (i, &id) in PLANET_IDS.iter().enumerate() {
        lons[i] = sid(calc(jd, id, flg)?[0]);
        decl[i] = calc(jd, id, SEFLG_SWIEPH | SEFLG_EQUATORIAL)?[1];
    }
    lons[7] = sid(calc(jd, if true_node { SE_TRUE_NODE } else { SE_MEAN_NODE }, flg)?[0]);
    lons[8] = pymod(lons[7] + 180.0, 360.0);
    let (madhyas, asc, mc) = madhyas_locked(jd, lat, lon_east, aya);
    // rise_trans defaults: no pressure/temperature; the return code is not checked
    let ev = |t: f64, kind: i32| panchang::rise_trans_raw(t, kind | panchang::BIT_DISC_CENTER, lat, lon_east, 0.0, 0.0);
    // the latest sunrise at or before jd (as upagraha::day_frame): sunrise to sunrise can exceed 24 h
    let mut sr = ev(jd - 1.0, 1)?;
    if sr > jd {
        sr = ev(jd - 2.0, 1)?;
    }
    for _ in 0..3 {
        let next = ev(sr + 0.1, 1)?;
        if next > jd {
            break;
        }
        sr = next;
    }
    let mut e = 0.0;
    unsafe { ffi::swe_time_equ(jd, &mut e, [0 as std::os::raw::c_char; 256].as_mut_ptr()) };
    let ck =
        [2, 3, 4, 5, 6].map(|p| sighra_kendra(p, jd, if cheshta == "surya_siddhanta" { None } else { Some(lons[p]) }));
    Ok(ShadChart {
        jd,
        lon: lons,
        decl,
        asc,
        mc,
        madhyas,
        ayanamsa: get_ayanamsa_ut(jd) - shift,
        cheshta_kendra: Some(ck),
        sunrise: sr,
        sunset: ev(sr, 2)?,
        next_sunrise: ev(sr + 0.1, 1)?,
        jdn: (sr + 0.5 + lon_east / 360.0) as i64,
        apparent_hours: pymod(pymod(jd + 0.5, 1.0) * 24.0 + lon_east / 15.0 + e * 24.0, 24.0),
    })
}

#[derive(Clone, Debug)]
pub struct Strength {
    pub sthana_parts: [f64; 5],
    pub saptavargaja_parts: [f64; 7],
    pub kala_parts: [f64; 5],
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
    /// sthana, dig, kala, cheshta, ayana (27.34-36)
    pub component_ok: [Option<bool>; 5],
}

pub struct Options<'a> {
    pub paksha_rule: &'a str,
    pub ayana_method: &'a str,
    pub double_sun_ayana: bool,
    pub cheshta_override: &'a [(usize, f64)],
}

impl Default for Options<'_> {
    fn default() -> Self {
        Options { paksha_rule: "verse", ayana_method: "verse", double_sun_ayana: false, cheshta_override: &[] }
    }
}

fn sum(v: &[f64]) -> f64 {
    v.iter().fold(0.0, |a, b| a + b)
}

/// The six balas for the seven planets.
pub fn shadbala(c: &ShadChart, o: &Options) -> [Strength; 7] {
    let lons = &c.lon;
    let lords = kala_lords(c.jd, c.sunrise, c.next_sunrise, c.jdn);
    std::array::from_fn(|p| {
        let lon = lons[p];
        let sv = saptavargaja(p, lons);
        let sayana = pymod(lon + c.ayanamsa, 360.0);
        let sthana = [uchcha(p, lon), sum(&sv), ojayugma(p, lon), kendradi(lon, c.asc), drekkana(p, lon)];
        let kala = [
            nathonnata(p, c.apparent_hours),
            paksha(p, lons, o.paksha_rule),
            tribhaga(p, c.jd, c.sunrise, c.sunset, c.next_sunrise),
            varsha_masa_dina_hora(p, &lords),
            ayana(p, c.decl[p], sayana, o.ayana_method, o.double_sun_ayana),
        ];
        let cheshta = match p {
            0 => Some(ayana(0, c.decl[0], sayana, o.ayana_method, false)), // 27.18: Sun = undoubled ayana
            1 => Some(kala[1]),                                            // Moon = paksha
            _ => o
                .cheshta_override
                .iter()
                .find(|x| x.0 == p)
                .map(|x| x.1)
                .or_else(|| cheshta_kendra(p, c).map(cheshta_bala)),
        };
        let (st, dg, kl, ns, dk) = (sum(&sthana), dig(p, lon, c.asc, c.mc), sum(&kala), naisargika(p), drik(p, lons));
        let total = sum(&[st, dg, kl].into_iter().chain(cheshta).chain([ns, dk]).collect::<Vec<_>>());
        let need = [390.0, 360.0, 300.0, 420.0, 390.0, 330.0, 300.0][p]; // 27.32-33
        let comp = match p {
            0 | 3 | 4 => [165.0, 35.0, 50.0, 112.0, 30.0],
            1 | 5 => [133.0, 50.0, 30.0, 100.0, 40.0],
            _ => [96.0, 30.0, 40.0, 67.0, 20.0],
        };
        let have = [Some(st), Some(dg), Some(kl), cheshta, Some(kala[4])];
        Strength {
            sthana_parts: sthana,
            saptavargaja_parts: sv,
            kala_parts: kala,
            sthana: st,
            dig: dg,
            kala: kl,
            cheshta,
            naisargika: ns,
            drik: dk,
            total,
            rupas: total / 60.0,
            required: need,
            strong: cheshta.map(|_| total >= need),
            component_ok: std::array::from_fn(|i| have[i].map(|h| h >= comp[i])),
        }
    })
}

/// 27.20: the difference of the two totals moves from the vanquished to the victor.
pub fn apply_war(totals: &mut [f64; 7], victor: usize, vanquished: usize) {
    let diff = (totals[victor] - totals[vanquished]).abs();
    totals[victor] += diff;
    totals[vanquished] -= diff;
}

// --- Bhava bala ----------------------------------------------------------------------------------
fn bhava_point(lon: f64, c: &ShadChart) -> f64 {
    let s = sign_of(lon);
    let first = pymod(lon, 30.0) < 15.0;
    // 27.26-29: by sign (Sagittarius and Capricorn split at 15 deg)
    match (SIGN_NAMES[s], first) {
        ("virgo" | "gemini" | "libra" | "aquarius", _) | ("sagittarius", true) => c.asc + 180.0,
        ("aries" | "taurus" | "leo", _) | ("capricorn", true) | ("sagittarius", false) => c.mc + 180.0,
        ("cancer" | "scorpio", _) => c.asc,
        _ => c.mc, // capricorn second half, pisces
    }
}

/// 27.26-31 bhava bala of the 12 madhyas; birth_period: "day" | "twilight" | "night".
pub fn bhava_bala(c: &ShadChart, totals: &[f64; 7], birth_period: &str) -> [f64; 12] {
    let m = &c.madhyas;
    let start = sandhis(m);
    let bonus: &[usize] = match birth_period {
        "day" => &[2, 4, 5, 6, 7, 10, 11], // head-rising (ch. 4)
        "twilight" => &[2, 5, 8, 11],      // dual
        _ => &[0, 1, 3, 8, 9, 11],         // back-rising
    };
    std::array::from_fn(|i| {
        let lon = m[i];
        let s = sign_of(lon);
        let lord = idx(SIGN_LORDS[s]);
        let mut val = arc(lon, bhava_point(lon, c)) / 3.0 + aspect_sum(lon, &c.lon, None) + totals[lord];
        let width = pymod(start[(i + 1) % 12] - start[i], 360.0);
        for p in 0..7 {
            if pymod(c.lon[p] - start[i], 360.0) < width {
                val += match p {
                    4 | 3 => 60.0,
                    6 | 2 | 0 => -60.0,
                    _ => 0.0,
                };
            }
        }
        if bonus.contains(&s) {
            val += 15.0;
        }
        val
    })
}

/// 'day' | 'twilight' | 'night'; twilight 3 ghatis around sunrise and sunset (9.14).
pub fn birth_period(jd: f64, _sunrise: f64, sunset: f64, next_sunrise: f64) -> &'static str {
    let tw = 3.0 / 60.0;
    if jd < sunset {
        "day"
    } else if jd < sunset + tw || jd >= next_sunrise - tw {
        "twilight"
    } else {
        "night"
    }
}

// --- Ishta / Kashta ------------------------------------------------------------------------------
pub fn rasmi(kendra: f64) -> f64 {
    arc(kendra, 0.0) / 30.0 + 1.0
}

/// 28.2-6: (uchcha rasmi, cheshta rasmi, subha, asubha, ishta, kashta).
pub fn ishta_kashta(uchcha_kendra: f64, cheshta_kendra: f64) -> [f64; 6] {
    let (u, ch) = (rasmi(uchcha_kendra), rasmi(cheshta_kendra));
    let ishta = ((u - 1.0) * 10.0 + (ch - 1.0) * 10.0) / 2.0;
    [u, ch, (u + ch) / 2.0, 8.0 - (u + ch) / 2.0, ishta, 60.0 - ishta]
}

/// 28.3-4 for Sun and Moon; Mars-Saturn from c.cheshta_kendra.
pub fn cheshta_kendra(p: usize, c: &ShadChart) -> Option<f64> {
    match p {
        0 => Some(c.lon[0] + c.ayanamsa + 90.0),
        1 => Some(c.lon[1] - c.lon[0]),
        _ => c.cheshta_kendra.map(|k| k[p - 2]),
    }
}

/// 28.7-9 subhanka per saptavarga (halved outside the rasi).
pub fn subhanka(p: usize, lons: &Lons9) -> [f64; 7] {
    SAPTA.map(|n| {
        let v = match dignity(p, n, lons, true) {
            "exalted" => 60.0,
            "moolatrikona" => 45.0,
            "own" => 30.0,
            "great_friend" => 22.0,
            "friend" => 15.0,
            "neutral" => 8.0,
            "enemy" => 4.0,
            "great_enemy" => 2.0,
            _ => 0.0,
        };
        v / if n == 1 { 1.0 } else { 2.0 }
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn polar_day_is_an_error_not_a_hang() {
        // Tromso at midsummer: the Sun never sets (this used to loop forever holding the lock)
        let e = chart_from_ephemeris(julday(2024, 6, 21, 12.0), 69.65, 18.96, "surya_siddhanta").unwrap_err();
        assert!(e.contains("does not rise"), "{e}");
        assert!(chart_from_ephemeris(julday(2024, 6, 21, 12.0), 28.6, 77.2, "surya_siddhanta").is_ok());
    }

    #[test]
    fn chart_follows_the_ayanamsa_and_node() {
        let jd = julday(1990, 5, 17, 3.25);
        let lahiri = chart_with(jd, 19.07, 72.88, "surya_siddhanta", Ayanamsa::Lahiri, false).unwrap();
        let old = chart_from_ephemeris(jd, 19.07, 72.88, "surya_siddhanta").unwrap();
        assert_eq!(format!("{lahiri:?}"), format!("{old:?}"), "Lahiri + mean node is the default chart, bit for bit");
        for aya in [Ayanamsa::Raman, Ayanamsa::KpNew, Ayanamsa::KpOld] {
            let c = chart_with(jd, 19.07, 72.88, "surya_siddhanta", aya, false).unwrap();
            let k = chart(jd, 19.07, 72.88, aya).unwrap(); // the main chart: mean-equinox longitude minus the ayanamsa
            for p in 0..9 {
                assert!(arc(c.lon[p], k.planets[p].lon) < 1e-6, "{aya:?} {p}: {} {}", c.lon[p], k.planets[p].lon);
            }
            assert!((c.ayanamsa - k.ayanamsa).abs() < 1e-6, "{aya:?}");
            assert!(arc(c.asc, k.cusps[0].lon) < 1e-6, "{aya:?} lagna");
            // the shift moves every point by the same amount; sayana longitudes do not move
            assert!(arc(c.lon[0] + c.ayanamsa, lahiri.lon[0] + lahiri.ayanamsa) < 1e-9);
            assert!(arc(c.madhyas[4] - c.lon[0], lahiri.madhyas[4] - lahiri.lon[0]) < 1e-9);
        }
        let t = chart_with(jd, 19.07, 72.88, "surya_siddhanta", Ayanamsa::Lahiri, true).unwrap();
        let k = chart_node(jd, 19.07, 72.88, Ayanamsa::Lahiri, true).unwrap();
        assert!(arc(t.lon[7], k.planets[7].lon) < 1e-6 && arc(t.lon[7], lahiri.lon[7]) > 0.01, "true node");
        assert_eq!(t.lon[..7], lahiri.lon[..7]);
    }

    #[test]
    fn sripati_bhavas() {
        let jd = julday(1990, 5, 17, 3.25);
        let c = chart_from_ephemeris(jd, 19.07, 72.88, "surya_siddhanta").unwrap();
        let (m, s) = sripati(jd, 19.07, 72.88, Ayanamsa::Lahiri).unwrap();
        assert_eq!(m, c.madhyas, "the bhava bala madhyas");
        assert!(arc(m[0], c.asc) < 1e-9 && arc(m[9], c.mc) < 1e-9, "madhya 1 = lagna, 10 = MC (Raman Art. 83-84)");
        // quadrant trisection (Art. 88): 2 and 3 split lagna..IC in three
        let a = pymod(m[3] - m[0], 360.0);
        assert!(arc(m[1], m[0] + a / 3.0) < 1e-9 && arc(m[2], m[0] + 2.0 * a / 3.0) < 1e-9);
        for i in 0..12 {
            assert!(arc(s[i], m[(i + 11) % 12] + pymod(m[i] - m[(i + 11) % 12], 360.0) / 2.0) < 1e-9, "sandhi {i}");
            assert_eq!(bhava_of(m[i], &s), i as u8 + 1, "a madhya is in its own bhava");
            assert_eq!(bhava_of(s[i], &s), i as u8 + 1, "the arambha sandhi opens the bhava");
            assert_eq!(bhava_of(s[i] - 1e-7, &s), ((i + 11) % 12) as u8 + 1);
        }
        assert!(sripati(julday(1700, 1, 1, 0.0), 19.07, 72.88, Ayanamsa::Lahiri).is_err());
        // Porphyry is defined at every latitude: no fallback above the polar circle
        assert!(sripati(jd, 78.2, 15.6, Ayanamsa::KpNew).is_ok());
    }

    #[test]
    fn birth_just_before_sunrise_belongs_to_the_night() {
        // Delhi, 15 Nov 2024, 30 s before sunrise: sunrise to sunrise is over 24 h there
        let s = chart_from_ephemeris(julday(2024, 11, 15, 6.0), 28.6, 77.2, "surya_siddhanta").unwrap().sunrise;
        let jd = s - 30.0 / 86400.0;
        let c = chart_from_ephemeris(jd, 28.6, 77.2, "surya_siddhanta").unwrap();
        assert!(c.sunrise < jd && jd < c.next_sunrise, "{} {jd} {}", c.sunrise, c.next_sunrise);
        assert!((c.next_sunrise - s).abs() < 1e-6);
    }
}
