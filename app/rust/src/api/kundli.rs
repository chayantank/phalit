//! Bridge API for charts. All astrology lives in engine_rs; this file only maps types.
use engine_rs as core;
use engine_rs::{dasha, panchang, vargas};

pub struct PlanetRow {
    pub name: String,
    pub lon: f64,
    pub sign: u8,
    pub retro: bool,
    pub nakshatra: String,
    pub pada: u8,
    pub star_lord: String,
    pub sub_lord: String,
    /// Combust (engine_rs::combust, Surya Siddhanta orbs); never for the lagna, Sun and nodes.
    pub combust: bool,
    /// Sripati bhava 1-12 (between its arambha sandhis; the lagna: 1).
    pub bhava: u8,
}

pub struct ChartDashaRow {
    pub lord: String,
    pub start_jd: f64,
    pub end_jd: f64,
}

pub struct ChartView {
    pub jd_ut: f64,
    pub ayanamsa: f64,
    /// The ascendant (name "lagna"), then Sun .. Ketu.
    pub asc: PlanetRow,
    pub planets: Vec<PlanetRow>,
    /// Running Vimshottari periods at `now_jd`: maha, antar, pratyantar (empty outside the 120-year cycle).
    pub dasha: Vec<ChartDashaRow>,
    /// Sripati bhava madhyas and arambha sandhis, house 1 first (Raman, Manual Art. 83-90): the Bhava Chalit chart.
    pub madhyas: Vec<f64>,
    pub sandhis: Vec<f64>,
}

fn row(name: &str, lon: f64, retro: bool, l: &core::Lords, sun: f64, sandhis: &[f64; 12]) -> PlanetRow {
    PlanetRow {
        name: name.into(),
        lon,
        sign: l.sign,
        retro,
        nakshatra: core::NAKSHATRAS[l.nakshatra as usize].into(),
        pada: l.pada,
        star_lord: l.star_lord.into(),
        sub_lord: l.sub_lord.into(),
        combust: core::combust(name, lon, sun, retro),
        bhava: if name == "lagna" { 1 } else { core::shadbala::bhava_of(lon, sandhis) },
    }
}

/// Chart for a UT moment and place. `ayanamsa`: lahiri | raman | kp_new | kp_old. `year`: a dashas.yaml year length
/// (saura, sidereal, sidereal_year, savana, ...). Dasha balance by longitude.
#[flutter_rust_bridge::frb(sync)]
pub fn compute(
    jd_ut: f64, lat: f64, lon: f64, ayanamsa: String, true_node: bool, now_jd: f64, year: String,
) -> Result<ChartView, String> {
    if !(-90.0..=90.0).contains(&lat) || !(-180.0..=180.0).contains(&lon) {
        return Err("latitude must be -90..90 and longitude -180..180".into());
    }
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or(format!("ayanamsa {ayanamsa}: not in the engine yet"))?;
    let c = core::chart_node(jd_ut, lat, lon, aya, true_node)?;
    let (madhyas, sandhis) = core::shadbala::sripati(jd_ut, lat, lon, aya)?;
    let sun = c.planets[0].lon;
    // sid_mode only matters for balance "time" and solar-return years, neither used here
    let t =
        dasha::dasha_timeline(c.planets[1].lon, jd_ut, "vimshottari", 3, &dasha::Year::parse(&year)?, "longitude", 1)?;
    Ok(ChartView {
        jd_ut,
        ayanamsa: c.ayanamsa,
        asc: row("lagna", c.cusps[0].lon, false, &c.cusps[0].lords, sun, &sandhis),
        planets: c.planets.iter().map(|b| row(b.name, b.lon, b.retro, &b.lords, sun, &sandhis)).collect(),
        dasha: dasha::current_periods(&t.periods, now_jd)
            .iter()
            .map(|p| ChartDashaRow { lord: p.lord.into(), start_jd: p.start_jd, end_jd: p.end_jd })
            .collect(),
        madhyas: madhyas.to_vec(),
        sandhis: sandhis.to_vec(),
    })
}

/// Sign (0 = Aries) of each longitude in varga D`n` (BPHS scheme). Err for D2/D30 (lord-based, no sign).
#[flutter_rust_bridge::frb(sync)]
pub fn varga_signs(lons: Vec<f64>, n: u32) -> Result<Vec<u8>, String> {
    if lons.iter().any(|l| !l.is_finite()) {
        return Err("longitudes must be finite numbers".into());
    }
    lons.iter()
        .map(|&l| vargas::varga(l.rem_euclid(360.0), n, "bphs")?.sign.ok_or(format!("D{n} gives lords, not signs")))
        .collect()
}

pub struct BirthPanchang {
    pub vara: String,
    pub tithi: String,
    pub paksha: String,
    pub nakshatra: String,
    pub yoga: String,
    pub karana: String,
    pub sunrise_jd: f64,
    pub sunset_jd: f64,
}

/// Panchang elements running at `jd_ut` (the Hindu day starts at sunrise). `sunrise`: crc | hindu | astronomical;
/// `ayanamsa` (the chart's) places the nakshatra and yoga.
#[flutter_rust_bridge::frb(sync)]
pub fn birth_panchang(
    jd_ut: f64, lat: f64, lon: f64, utc_offset_s: i64, sunrise: String, ayanamsa: String,
) -> Result<BirthPanchang, String> {
    super::time::check_place(lat, lon)?;
    let aya = core::Ayanamsa::parse(&ayanamsa).ok_or("ayanamsa: lahiri, raman, kp_new or kp_old")?;
    let tz = utc_offset_s as f64 / 3600.0;
    let (y, m, d, _) = core::revjul(jd_ut + tz / 24.0);
    let mut p = panchang::panchang(y, m, d, lat, lon, tz, &sunrise, "brihat_samhita", false, "amanta", aya)?;
    if jd_ut < p.sunrise {
        // before sunrise: still the previous Hindu day
        let (y, m, d, _) = core::revjul(jd_ut + tz / 24.0 - 1.0);
        p = panchang::panchang(y, m, d, lat, lon, tz, &sunrise, "brihat_samhita", false, "amanta", aya)?;
    }
    let at = |s: &[panchang::Segment]| s.iter().position(|x| x.start <= jd_ut && jd_ut < x.end).unwrap_or(0);
    let ti = at(&p.tithi);
    Ok(BirthPanchang {
        vara: p.vara.1.into(),
        tithi: p.tithi[ti].name.clone(),
        paksha: p.paksha[ti].into(),
        nakshatra: p.nakshatra[at(&p.nakshatra)].name.clone(),
        yoga: p.yoga[at(&p.yoga)].name.clone(),
        karana: p.karana[at(&p.karana)].name.clone(),
        sunrise_jd: p.sunrise,
        sunset_jd: p.sunset,
    })
}

/// Unpack the embedded Swiss Ephemeris files under `dir` (an app-writable directory). Call once before `compute`:
/// on Android the OS temp dir the core would otherwise use is not writable.
#[flutter_rust_bridge::frb(sync)]
pub fn init_ephemeris(dir: String) -> Result<(), String> {
    core::init_ephemeris(std::path::Path::new(&dir))
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rows_carry_the_engines_combustion_and_sripati_bhava() {
        for i in 0..50 {
            let jd = 2440000.5 + i as f64 * 173.7;
            let v = compute(jd, 19.0, 72.8, "raman".into(), false, jd, "saura".into()).unwrap();
            let s: [f64; 12] = v.sandhis.clone().try_into().unwrap();
            assert_eq!(v.madhyas.len(), 12);
            assert!((v.madhyas[0] - v.asc.lon).abs() < 1e-6, "madhya 1 is the lagna");
            let sun = v.planets[0].lon;
            for p in &v.planets {
                assert_eq!(p.bhava, core::shadbala::bhava_of(p.lon, &s));
                assert_eq!(p.combust, core::combust(&p.name, p.lon, sun, p.retro));
                // inside its bhava: past its sandhi by less than the bhava's span
                let b = p.bhava as usize - 1;
                let (from, span) = ((p.lon - s[b]).rem_euclid(360.0), (s[(b + 1) % 12] - s[b]).rem_euclid(360.0));
                assert!(from < span, "{} {i}", p.name);
            }
            assert!(!v.planets[0].combust && !v.asc.combust);
        }
    }
}
