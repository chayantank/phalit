//! Panchang. The day runs sunrise to sunrise; each limb is the list of its segments
//! overlapping that day. Names and tables: Sewell & Dikshit (S&D), CRC, SS, BS, BPHS.
//! Times are UT Julian days.
//! shortcut: tz is a fixed offset in hours east of UT; IANA zone names are resolved by the caller.

use crate::*;

const NAK: f64 = 40.0 / 3.0;
pub const VARA_NAMES: [&str; 7] = ["Ravi", "Soma", "Mangala", "Budha", "Guru", "Sukra", "Sani"]; // S&D Art. 5
pub const VARA_LORDS: [&str; 7] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"];
const TITHI: [&str; 14] = [
    "Pratipada",
    "Dvitiya",
    "Tritiya",
    "Chaturthi",
    "Panchami",
    "Shashthi",
    "Saptami",
    "Ashtami",
    "Navami",
    "Dasami",
    "Ekadasi",
    "Dvadasi",
    "Trayodasi",
    "Chaturdasi",
]; // S&D Art. 29
pub const NAK_NAMES: [&str; 27] = [
    "Asvini",
    "Bharani",
    "Krittika",
    "Rohini",
    "Mrigasiras",
    "Ardra",
    "Punarvasu",
    "Pushya",
    "Aslesha",
    "Magha",
    "Purva Phalguni",
    "Uttara Phalguni",
    "Hasta",
    "Chitra",
    "Svati",
    "Visakha",
    "Anuradha",
    "Jyeshtha",
    "Mula",
    "Purva Ashadha",
    "Uttara Ashadha",
    "Sravana",
    "Dhanishtha",
    "Satabhishaj",
    "Purva Bhadrapada",
    "Uttara Bhadrapada",
    "Revati",
]; // S&D Table VIII
const YOGA: [&str; 27] = [
    "Vishkambha",
    "Priti",
    "Ayushmat",
    "Saubhagya",
    "Sobhana",
    "Atiganda",
    "Sukarman",
    "Dhriti",
    "Sula",
    "Ganda",
    "Vriddhi",
    "Dhruva",
    "Vyaghata",
    "Harshana",
    "Vajra",
    "Siddhi",
    "Vyatipata",
    "Variyas",
    "Parigha",
    "Siva",
    "Siddha",
    "Sadhya",
    "Subha",
    "Sukla",
    "Brahman",
    "Indra",
    "Vaidhriti",
]; // SS 2.65, S&D Table VIII
const KARANA_MOVABLE: [&str; 7] = ["Bava", "Balava", "Kaulava", "Taitila", "Gara", "Vanij", "Vishti"]; // BS 99.1-2
const MONTHS: [&str; 12] = [
    "Chaitra",
    "Vaisakha",
    "Jyeshtha",
    "Ashadha",
    "Sravana",
    "Bhadrapada",
    "Asvina",
    "Karttika",
    "Margasirsha",
    "Pausha",
    "Magha",
    "Phalguna",
]; // S&D Art. 41
const SAMVATSARA: [&str; 60] = [
    "Prabhava",
    "Vibhava",
    "Sukla",
    "Pramoda",
    "Prajapati",
    "Angiras",
    "Srimukha",
    "Bhava",
    "Yuvan",
    "Dhatri",
    "Isvara",
    "Bahudhanya",
    "Pramathin",
    "Vikrama",
    "Vrisha",
    "Chitrabhanu",
    "Subhanu",
    "Tarana",
    "Parthiva",
    "Vyaya",
    "Sarvajit",
    "Sarvadharin",
    "Virodhin",
    "Vikrita",
    "Khara",
    "Nandana",
    "Vijaya",
    "Jaya",
    "Manmatha",
    "Durmukha",
    "Hemalamba",
    "Vilamba",
    "Vikarin",
    "Sarvari",
    "Plava",
    "Subhakrit",
    "Sobhana",
    "Krodhin",
    "Visvavasu",
    "Parabhava",
    "Plavanga",
    "Kilaka",
    "Saumya",
    "Sadharana",
    "Virodhakrit",
    "Paridhavin",
    "Pramadin",
    "Ananda",
    "Rakshasa",
    "Anala",
    "Pingala",
    "Kalayukta",
    "Siddharthin",
    "Raudra",
    "Durmati",
    "Dundubhi",
    "Rudhirodgarin",
    "Raktaksha",
    "Krodhana",
    "Kshaya",
]; // S&D Table XII
const RAHU_KALAM_PART: [usize; 7] = [8, 2, 7, 5, 6, 4, 3]; // 1-based eighth of daytime, Sunday..Saturday

const CALC_RISE: i32 = 1;
const CALC_SET: i32 = 2;
pub(crate) const BIT_DISC_CENTER: i32 = 256;
const BIT_NO_REFRACTION: i32 = 512;
const BIT_HINDU_RISING: i32 = 896;

/// Sunrise conventions (rsmi bits, horizon height; None = Swiss default with 1013.25 mbar, 15 C).
fn sunrise_rule(conv: &str) -> Result<(i32, Option<f64>), String> {
    match conv {
        "crc" => Ok((BIT_DISC_CENTER | BIT_NO_REFRACTION, Some(-0.5))), // CRC p.40 (5): centre, 30' refraction
        "hindu" => Ok((BIT_HINDU_RISING, Some(0.0))),                   // Raman 1935 Art. 56
        "astronomical" => Ok((0, None)),                                // upper limb, standard refraction
        _ => Err(format!("sunrise must be crc, hindu or astronomical, not {conv}")),
    }
}

/// swe_rise_trans for the Sun (lock held). Err when the event does not happen (circumpolar).
pub(crate) fn rise_trans(jd: f64, rsmi: i32, lat: f64, lon: f64, hor: Option<f64>) -> Result<f64, String> {
    let mut geo = [lon, lat, 0.0];
    let mut tret = [0.0; 10];
    let mut serr = [0 as std::os::raw::c_char; 256];
    let res = unsafe {
        match hor {
            None => ffi::swe_rise_trans(
                jd,
                SE_SUN,
                std::ptr::null_mut(),
                SEFLG_SWIEPH,
                rsmi,
                geo.as_mut_ptr(),
                1013.25,
                15.0,
                tret.as_mut_ptr(),
                serr.as_mut_ptr(),
            ),
            Some(h) => ffi::swe_rise_trans_true_hor(
                jd,
                SE_SUN,
                std::ptr::null_mut(),
                SEFLG_SWIEPH,
                rsmi,
                geo.as_mut_ptr(),
                0.0,
                0.0,
                h,
                tret.as_mut_ptr(),
                serr.as_mut_ptr(),
            ),
        }
    };
    if res != 0 {
        return Err("Sun does not rise/set on this day at this latitude".into());
    }
    Ok(tret[0])
}

/// pyswisseph `rise_trans(jd, SUN, rsmi, (lon, lat, 0), atpress, attemp)[1][0]`; Err when the event does not happen
/// (polar day or night: Swiss Ephemeris then leaves tret at 0.0, which callers would loop on).
pub(crate) fn rise_trans_raw(jd: f64, rsmi: i32, lat: f64, lon: f64, atpress: f64, attemp: f64) -> Result<f64, String> {
    crate::in_ephe_range(jd)?;
    crate::in_ephe_range(jd + 2.0)?; // it searches forward up to a day or so
    let (mut geo, mut tret, mut serr) = ([lon, lat, 0.0], [0.0; 10], [0 as std::os::raw::c_char; 256]);
    let res = unsafe {
        ffi::swe_rise_trans(
            jd,
            SE_SUN,
            std::ptr::null_mut(),
            SEFLG_SWIEPH,
            rsmi,
            geo.as_mut_ptr(),
            atpress,
            attemp,
            tret.as_mut_ptr(),
            serr.as_mut_ptr(),
        )
    };
    if res != 0 {
        return Err("Sun does not rise/set on this day at this latitude".into());
    }
    Ok(tret[0])
}

/// Next sunrise after jd0, the sunset after it, and the sunrise after that (lock held).
pub(crate) fn sun_events_locked(jd0: f64, lat: f64, lon: f64, conv: &str) -> Result<(f64, f64, f64), String> {
    let (rsmi, hor) = sunrise_rule(conv)?;
    let rise = rise_trans(jd0, CALC_RISE | rsmi, lat, lon, hor)?;
    Ok((
        rise,
        rise_trans(rise, CALC_SET | rsmi, lat, lon, hor)?,
        rise_trans(rise + 0.01, CALC_RISE | rsmi, lat, lon, hor)?,
    ))
}

pub fn sun_events(jd0: f64, lat: f64, lon: f64, conv: &str) -> Result<(f64, f64, f64), String> {
    let _g = swe_lock();
    sun_events_locked(jd0, lat, lon, conv)
}

/// Sidereal longitude in `aya` (the CRC's own is Lahiri, p.7 rec. (7)). Lock held.
fn sid_lon(jd: f64, body: i32, aya: Ayanamsa) -> f64 {
    let shift = sid_shift_locked(jd, aya);
    pymod(calc(jd, body, SEFLG_SIDEREAL).expect("swe_calc_ut")[0] + shift, 360.0)
}

pub(crate) fn elongation(jd: f64) -> f64 {
    let f = SEFLG_SWIEPH | SEFLG_SPEED; // pyswisseph's default flags
    pymod(calc(jd, SE_MOON, f).expect("moon")[0] - calc(jd, SE_SUN, f).expect("sun")[0], 360.0)
}

/// First time from jd (forward if step > 0) at which the increasing angle f reaches target; 40 bisections.
pub(crate) fn cross(f: &dyn Fn(f64) -> f64, target: f64, jd: f64, step: f64) -> f64 {
    let g = |t: f64| pymod(f(t) - target + 180.0, 360.0) - 180.0;
    let mut a = jd;
    let b = loop {
        let b = a + step;
        let (gb, ga) = (g(b), g(a));
        if (gb >= 0.0) != (ga >= 0.0) && (gb - ga).abs() < 180.0 {
            break b;
        }
        a = b;
    };
    let (mut lo, mut hi) = if step > 0.0 { (a, b) } else { (b, a) };
    for _ in 0..40 {
        let mid = (lo + hi) / 2.0;
        if g(mid) >= 0.0 {
            hi = mid
        } else {
            lo = mid
        }
    }
    hi
}

#[derive(Clone, Debug)]
pub struct Segment {
    pub number: usize,
    pub name: String,
    pub start: f64,
    pub end: f64,
}

fn segments(f: &dyn Fn(f64) -> f64, edges: &[f64], names: &[String], t0: f64, t1: f64) -> Vec<Segment> {
    let (mut out, mut t) = (vec![], t0);
    let x = f(t0);
    let mut i = edges.partition_point(|&e| e <= x) - 1; // bisect_right - 1
    let mut start = cross(f, edges[i], t0, -0.1);
    while t < t1 {
        let end = cross(f, pymod(edges[i + 1], 360.0), t + 1e-7, 0.1);
        out.push(Segment { number: i + 1, name: names[i].clone(), start, end });
        start = end;
        t = end;
        i = (i + 1) % (edges.len() - 1);
    }
    out
}

/// n = 1..30.
pub fn tithi_name(n: usize) -> &'static str {
    let k = (n - 1) % 15;
    if k == 14 {
        if n == 15 {
            "Purnima"
        } else {
            "Amavasya"
        }
    } else {
        TITHI[k]
    }
}

/// 60 half-tithi names. scheme: brihat_samhita (default) or surya_siddhanta (S&D Table VIII; SS 2.67-69).
pub fn karana_names(scheme: &str) -> Result<Vec<String>, String> {
    let last: [&str; 3] = match scheme {
        "brihat_samhita" => ["Sakuni", "Chatushpada", "Naga"],
        "surya_siddhanta" => ["Sakuni", "Naga", "Chatushpada"],
        _ => return Err(format!("unknown karana scheme {scheme}")),
    };
    let mut v = vec!["Kimstughna".to_string()];
    v.extend((0..56).map(|i| KARANA_MOVABLE[i % 7].to_string()));
    v.extend(last.iter().map(|s| s.to_string()));
    Ok(v)
}

pub fn nakshatra_edges(abhijit: bool) -> (Vec<f64>, Vec<String>) {
    let mut names: Vec<String> = NAK_NAMES.iter().map(|s| s.to_string()).collect();
    let mut edges: Vec<f64> = (0..28).map(|i| i as f64 * NAK).collect();
    if abhijit {
        // S&D Table VIII col. 8, indices in 1/10000 of the circle
        edges.splice(21..22, [7685.0 * 0.036, 7802.0 * 0.036]);
        names.insert(21, "Abhijit".into());
    }
    (edges, names)
}

/// BPHS 3.66-69: for day and night, (lord, start, end) of the first seven eighths, first match per lord.
pub fn day_parts(weekday: usize, rise: f64, sset: f64, next_rise: f64) -> [Vec<(&'static str, f64, f64)>; 2] {
    let part = |a: f64, b: f64, first: usize| {
        let step = (b - a) / 8.0;
        let mut v: Vec<(&'static str, f64, f64)> = vec![];
        for i in 0..7 {
            let l = VARA_LORDS[(first + i) % 7];
            if !v.iter().any(|x| x.0 == l) {
                v.push((l, a + i as f64 * step, a + (i + 1) as f64 * step));
            }
        }
        v
    };
    [part(rise, sset, weekday), part(sset, next_rise, (weekday + 4) % 7)]
}

pub(crate) fn part_of(parts: &[(&'static str, f64, f64)], lord: &str) -> (f64, f64) {
    let p = parts.iter().find(|x| x.0 == lord).expect("lord in day parts");
    (p.1, p.2)
}

#[derive(Clone, Debug)]
pub struct LunarMonth {
    pub index: usize,
    pub name: &'static str,
    pub adhika: bool,
    pub scheme: String,
    pub amanta_start: f64,
    pub amanta_end: f64,
    pub amanta_index: usize,
}

/// Amanta month by the sankranti rule (S&D Art. 14, 45), purnimanta per S&D Art. 51 (lock held).
fn lunar_month(jd: f64, scheme: &str, aya: Ayanamsa) -> LunarMonth {
    let nm0 = cross(&elongation, 0.0, jd, -0.5);
    let nm1 = cross(&elongation, 0.0, jd, 0.5);
    let (s0, s1) =
        (pyfloordiv(sid_lon(nm0, SE_SUN, aya), 30.0) as usize, pyfloordiv(sid_lon(nm1, SE_SUN, aya), 30.0) as usize);
    let mut idx = (s0 + 1) % 12;
    if scheme == "purnimanta" && elongation(jd) >= 180.0 {
        idx = (s1 + 1) % 12;
    }
    LunarMonth {
        index: idx,
        name: MONTHS[idx],
        adhika: s0 == s1,
        scheme: scheme.into(),
        amanta_start: nm0,
        amanta_end: nm1,
        amanta_index: (s0 + 1) % 12,
    }
}

/// Southern 60-year cycle, S&D Art. 62; (number 1-60, name, saka_expired).
fn samvatsara(m: &LunarMonth) -> (i64, &'static str, i64) {
    let (y, mo, _, _) = revjul(m.amanta_start);
    let saka = y as i64 - 78 - if m.amanta_index >= 9 && mo <= 6 { 1 } else { 0 };
    let n = match (saka + 12).rem_euclid(60) {
        0 => 60,
        n => n,
    };
    (n, SAMVATSARA[n as usize - 1], saka)
}

/// UT JD of local midnight opening the civil date, to the minute (fixed offset tz hours).
fn midnight(y: i32, m: i32, d: i32, tz: f64) -> f64 {
    let utc_s = -(tz * 3600.0).round() as i64;
    let (uy, um, ud, _) = revjul(julday(y, m, d, 12.0) + utc_s.div_euclid(86400) as f64);
    let sec = utc_s.rem_euclid(86400);
    julday(uy, um, ud, (sec / 3600) as f64 + ((sec / 60) % 60) as f64 / 60.0)
}

fn weekday(y: i32, m: i32, d: i32) -> usize {
    ((julday(y, m, d, 12.0) + 1.5).floor() as i64).rem_euclid(7) as usize
} // 0 = Sunday

// --- muhurta. MC = Muhurta Chintamani, MM = Muhurta Martanda, KPk = Kalaprakasika.
pub const TARAS: [&str; 9] =
    ["Janma", "Sampat", "Vipat", "Kshema", "Pratyari", "Sadhaka", "Vadha", "Maitra", "Atimaitra"]; // MC 4.12
const TARA_VERDICT: [&str; 9] = ["mixed", "good", "bad", "good", "bad", "good", "bad", "good", "good"]; // PD on MC 4.12; KPk p.167
const CHANDRA_GOOD: [usize; 6] = [1, 3, 6, 7, 10, 11]; // MC 4.1
pub const HORA_ORDER: [&str; 7] = ["sun", "venus", "mercury", "moon", "saturn", "jupiter", "mars"]; // MM vivaha 32

/// The Moon's sidereal longitude in a Swiss Ephemeris sid_mode, or KP's (dasha::SID_KP_NEW / SID_KP_OLD). Lock held.
fn moon_sid_mode(jd: f64, sid_mode: i32) -> Result<f64, String> {
    let kp = match sid_mode {
        dasha::SID_KP_NEW => Some(Ayanamsa::KpNew),
        dasha::SID_KP_OLD => Some(Ayanamsa::KpOld),
        _ => None,
    };
    let shift = match kp {
        Some(a) => sid_shift_locked(jd, a),
        None => {
            set_sid_mode(sid_mode);
            0.0
        }
    };
    Ok(pymod(calc(jd, SE_MOON, SEFLG_SIDEREAL)?[0] + shift, 360.0))
}

/// (tara 1-9, name, round 1-3, verdict) of the Moon's nakshatra at jd counted from the natal Moon's (MC 4.11-12).
pub fn tara_bala(
    jd: f64, natal_moon: f64, sid_mode: i32,
) -> Result<(usize, &'static str, usize, &'static str), String> {
    let _g = swe_lock();
    let n = (pyfloordiv(moon_sid_mode(jd, sid_mode)?, NAK) as i64 - pyfloordiv(natal_moon, NAK) as i64).rem_euclid(27)
        as usize;
    Ok((n % 9 + 1, TARAS[n % 9], n / 9 + 1, TARA_VERDICT[n % 9]))
}

/// (house of the Moon at jd from the natal Moon's sign, good per MC 4.1); vedha not applied.
pub fn chandra_bala(jd: f64, natal_moon: f64, sid_mode: i32) -> Result<(usize, bool), String> {
    let _g = swe_lock();
    let h = (pyfloordiv(moon_sid_mode(jd, sid_mode)?, 30.0) as i64 - pyfloordiv(natal_moon, 30.0) as i64).rem_euclid(12)
        as usize
        + 1;
    Ok((h, CHANDRA_GOOD.contains(&h)))
}

/// The 24 horas (lord, start, end UT JDs) of the Hindu day opening at sunrise on the civil date, lords from the day
/// lord (MM vivaha 32). `method` "equal": day and night each in 12 equal parts (almanac convention, no verse found);
/// "kala": by the rising ecliptic, 15° of lagna minus Sun each (MM vivaha 32; Vivaha Vrindavana in PD on MC 1.55).
#[allow(clippy::too_many_arguments)]
pub fn horas(
    y: i32, m: i32, d: i32, lat: f64, lon: f64, tz: f64, sunrise: &str, method: &str,
) -> Result<Vec<(&'static str, f64, f64)>, String> {
    let _g = swe_lock();
    let (rise, set, next_rise) = sun_events_locked(midnight(y, m, d, tz), lat, lon, sunrise)?;
    let first = HORA_ORDER.iter().position(|&l| l == VARA_LORDS[weekday(y, m, d)]).unwrap();
    let mut ends: Vec<f64> = match method {
        "equal" => (1..24)
            .map(|k| {
                if k <= 12 {
                    rise + (set - rise) * k as f64 / 12.0
                } else {
                    set + (next_rise - set) * (k - 12) as f64 / 12.0
                }
            })
            .collect(),
        "kala" => {
            let f = |t: f64| {
                let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
                unsafe {
                    ffi::swe_houses_ex(t, 0, lat, lon, b'P' as std::os::raw::c_int, c.as_mut_ptr(), ascmc.as_mut_ptr())
                };
                pymod(ascmc[0] - calc(t, SE_SUN, SEFLG_SWIEPH | SEFLG_SPEED).expect("sun")[0], 360.0)
            };
            (1..24).map(|k| cross(&f, 15.0 * k as f64, rise, 1.0 / 96.0)).collect()
        }
        o => return Err(format!("hora method {o}: equal or kala")),
    };
    ends.push(next_rise);
    let mut start = rise;
    Ok(ends
        .iter()
        .enumerate()
        .map(|(k, &e)| {
            let h = (HORA_ORDER[(first + k) % 7], start, e);
            start = e;
            h
        })
        .collect())
}

/// (moonrise, moonset) on the civil date, UT JDs, None if none that day; upper limb, standard refraction.
pub fn moon_events(y: i32, m: i32, d: i32, lat: f64, lon: f64, tz: f64) -> Result<(Option<f64>, Option<f64>), String> {
    let _g = swe_lock();
    let jd0 = midnight(y, m, d, tz);
    let ev = |kind: i32| -> Result<Option<f64>, String> {
        let (mut geo, mut tret, mut serr) = ([lon, lat, 0.0], [0.0; 10], [0 as std::os::raw::c_char; 256]);
        let res = unsafe {
            ffi::swe_rise_trans(
                jd0,
                SE_MOON,
                std::ptr::null_mut(),
                SEFLG_SWIEPH,
                kind,
                geo.as_mut_ptr(),
                1013.25,
                15.0,
                tret.as_mut_ptr(),
                serr.as_mut_ptr(),
            )
        };
        if res == -1 {
            return Err(unsafe { std::ffi::CStr::from_ptr(serr.as_ptr()) }.to_string_lossy().into());
        }
        Ok(if res == 0 && tret[0] < jd0 + 1.0 { Some(tret[0]) } else { None })
    };
    Ok((ev(CALC_RISE)?, ev(CALC_SET)?))
}

#[derive(Clone, Debug)]
pub struct Panchang {
    pub sunrise: f64,
    pub sunset: f64,
    pub next_sunrise: f64,
    pub vara: (usize, &'static str, &'static str),
    pub tithi: Vec<Segment>,
    pub paksha: Vec<&'static str>,
    pub nakshatra: Vec<Segment>,
    pub yoga: Vec<Segment>,
    pub karana: Vec<Segment>,
    pub rahu_kalam: (f64, f64),
    pub yamagandam: (f64, f64),
    pub gulika_kalam: (f64, f64),
    pub lunar_month: LunarMonth,
    pub samvatsara: (i64, &'static str, i64),
}

/// Panchang for the Hindu day that begins at sunrise on the civil date (y, m, d) at a place with UT offset tz hours.
/// Defaults: ayanamsa Lahiri, sunrise "crc", karana "brihat_samhita", amanta months.
/// `aya` moves the nakshatra, yoga and solar-month limbs; tithi and karana are Moon minus Sun and do not depend on it.
pub fn panchang(
    y: i32, m: i32, d: i32, lat: f64, lon: f64, tz: f64, sunrise: &str, karana_scheme: &str, abhijit: bool,
    month_scheme: &str, aya: Ayanamsa,
) -> Result<Panchang, String> {
    let _g = swe_lock();
    let (rise, sset, next_rise) = sun_events_locked(midnight(y, m, d, tz), lat, lon, sunrise)?;

    let tnames: Vec<String> = (1..=30).map(|n| tithi_name(n).to_string()).collect();
    let (nedges, nnames) = nakshatra_edges(abhijit);
    let ynames: Vec<String> = YOGA.iter().map(|s| s.to_string()).collect();
    let tithi = segments(&elongation, &(0..31).map(|i| 12.0 * i as f64).collect::<Vec<_>>(), &tnames, rise, next_rise);
    let moon_sid = |t: f64| sid_lon(t, SE_MOON, aya);
    let yoga_sum = |t: f64| pymod(sid_lon(t, SE_SUN, aya) + sid_lon(t, SE_MOON, aya), 360.0);
    let nakshatra = segments(&moon_sid, &nedges, &nnames, rise, next_rise);
    let yoga = segments(&yoga_sum, &(0..28).map(|i| i as f64 * NAK).collect::<Vec<_>>(), &ynames, rise, next_rise);
    let karana = segments(
        &elongation,
        &(0..61).map(|i| 6.0 * i as f64).collect::<Vec<_>>(),
        &karana_names(karana_scheme)?,
        rise,
        next_rise,
    );
    let weekday = weekday(y, m, d);
    let parts = &day_parts(weekday, rise, sset, next_rise)[0];
    let k = (RAHU_KALAM_PART[weekday] - 1) as f64;
    let step = (sset - rise) / 8.0;
    let month = lunar_month(rise, month_scheme, aya);
    Ok(Panchang {
        sunrise: rise,
        sunset: sset,
        next_sunrise: next_rise,
        vara: (weekday + 1, VARA_NAMES[weekday], VARA_LORDS[weekday]),
        paksha: tithi.iter().map(|s| if s.number <= 15 { "sukla" } else { "krishna" }).collect(),
        tithi,
        nakshatra,
        yoga,
        karana,
        rahu_kalam: (rise + k * step, rise + (k + 1.0) * step),
        yamagandam: part_of(parts, "jupiter"),
        gulika_kalam: part_of(parts, "saturn"),
        samvatsara: samvatsara(&month),
        lunar_month: month,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ayanamsa_moves_the_sidereal_limbs_only() {
        let p = |aya| panchang(2024, 3, 10, 19.07, 72.88, 5.5, "crc", "brihat_samhita", false, "amanta", aya).unwrap();
        let (l, k) = (p(Ayanamsa::Lahiri), p(Ayanamsa::KpNew));
        let ends = |v: &[Segment]| v.iter().map(|s| s.end).collect::<Vec<_>>();
        assert_eq!(ends(&l.tithi), ends(&k.tithi), "tithi is Moon minus Sun");
        assert_eq!(ends(&l.karana), ends(&k.karana));
        // KP New is ~6' less than Lahiri: the Moon reaches a nakshatra edge earlier, by about 6' / 13 deg a day
        let d = (l.nakshatra[0].end - k.nakshatra[0].end) * 1440.0;
        assert!((5.0..20.0).contains(&d), "{d} min");
        let _g = swe_lock();
        assert!(
            (moon_sid_mode(2460380.0, dasha::SID_KP_NEW).unwrap() - sid_lon(2460380.0, SE_MOON, Ayanamsa::KpNew)).abs()
                < 1e-9
        );
    }
}
