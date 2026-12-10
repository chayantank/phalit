//! Bridge API for the Vargas, Strength, Ashtakavarga and Jaimini views. One call per view; all astrology in
//! engine_rs. Every view uses the rules-engine birth chart (shadbala::chart_with)
//! in the chart's ayanamsa and node: lahiri | raman | kp_new | kp_old, true_node. Houses are whole
//! signs from the lagna (these methods count signs); bhava bala uses the Sripati madhyas.
use engine_rs::{ashtakavarga as av, jaimini as jm, shadbala as sb, upagraha, vargas, Ayanamsa, PLANETS};

const BODIES: [&str; 10] = ["lagna", "sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn", "rahu", "ketu"];

fn chart(
    jd_ut: f64, lat: f64, lon: f64, cheshta: &str, ayanamsa: &str, true_node: bool,
) -> Result<sb::ShadChart, String> {
    if !(-90.0..=90.0).contains(&lat) || !(-180.0..=180.0).contains(&lon) {
        return Err("latitude must be -90..90 and longitude -180..180".into());
    }
    sb::chart_with(jd_ut, lat, lon, cheshta, aya(ayanamsa)?, true_node)
}

fn aya(s: &str) -> Result<Ayanamsa, String> {
    Ayanamsa::parse(s).ok_or_else(|| format!("ayanamsa {s}: lahiri, raman, kp_new or kp_old"))
}

/// Sidereal longitudes in BODIES order.
fn body_lons(c: &sb::ShadChart) -> [f64; 10] {
    std::array::from_fn(|i| if i == 0 { c.asc } else { c.lon[i - 1] })
}

fn date(jd: f64) -> String {
    let (y, m, d, _) = engine_rs::revjul(jd);
    format!("{y:04}-{m:02}-{d:02}")
}

// --- Vargas --------------------------------------------------------------------------------------
pub struct VargaPos {
    pub body: String,
    /// None where the scheme gives a lord, not a sign (BPHS D2 hora, D30 trimsamsa).
    pub sign: Option<u8>,
    pub lord: String,
    pub part: u32,
    /// Degrees within the D1 sign.
    pub deg: f64,
    /// Seven planets, BPHS schemes only (BPHS 3.49-58 with exaltation).
    pub dignity: Option<String>,
    pub vargottama: bool,
}

pub struct VargaChart {
    pub n: u32,
    pub scheme: String,
    pub rows: Vec<VargaPos>,
}

/// Vimshopaka bala 0-20 of one planet in the shadvarga, dasavarga and shodasavarga schemes (BPHS 7.17-27).
pub struct VimshopakaRow {
    pub planet: String,
    pub shadvarga: f64,
    pub dasavarga: f64,
    pub shodasavarga: f64,
}

pub struct VargasView {
    pub charts: Vec<VargaChart>,
    pub vimshopaka: Vec<VimshopakaRow>,
}

/// All 16 vargas. d2: bphs | count_from_aries; d3: bphs | parivritti; d60: bphs | from_aries.
#[flutter_rust_bridge::frb(sync)]
pub fn vargas_view(
    jd_ut: f64, lat: f64, lon: f64, d2: String, d3: String, d60: String, ayanamsa: String, true_node: bool,
) -> Result<VargasView, String> {
    let c = chart(jd_ut, lat, lon, "surya_siddhanta", &ayanamsa, true_node)?;
    let lons = body_lons(&c);
    let schemes = [(2, d2.as_str()), (3, d3.as_str()), (60, d60.as_str())];
    let scheme = |n: u32| schemes.iter().find(|x| x.0 == n).map_or("bphs", |x| x.1);
    let mut charts = vec![];
    for n in vargas::NUMBERS {
        let sch = scheme(n);
        let rows = BODIES
            .iter()
            .zip(lons)
            .enumerate()
            .map(|(i, (&body, l))| {
                let v = vargas::varga(l, n, sch)?;
                let d1 = vargas::varga(l, 1, "bphs")?.sign;
                Ok(VargaPos {
                    body: body.into(),
                    sign: v.sign,
                    lord: v.lord.into(),
                    part: v.part,
                    deg: l.rem_euclid(30.0),
                    dignity: (sch == "bphs" && (1..=7).contains(&i))
                        .then(|| sb::dignity(i - 1, n, &c.lon, true).into()),
                    vargottama: n != 1 && v.sign.is_some() && v.sign == d1,
                })
            })
            .collect::<Result<_, String>>()?;
        charts.push(VargaChart { n, scheme: sch.into(), rows });
    }
    let seven: vargas::Lons = c.lon[..7].try_into().unwrap();
    let vimshopaka = vargas::SEVEN
        .iter()
        .map(|&p| {
            Ok(VimshopakaRow {
                planet: p.into(),
                shadvarga: vargas::vimshopaka(p, &seven, "shadvarga", &schemes)?,
                dasavarga: vargas::vimshopaka(p, &seven, "dasavarga", &schemes)?,
                shodasavarga: vargas::vimshopaka(p, &seven, "shodasavarga", &schemes)?,
            })
        })
        .collect::<Result<_, String>>()?;
    Ok(VargasView { charts, vimshopaka })
}

// --- Strengths -----------------------------------------------------------------------------------
pub struct ShadbalaRow {
    pub planet: String,
    /// uchcha, saptavargaja, ojayugma, kendradi, drekkana
    pub sthana_parts: Vec<f64>,
    /// saptavargaja per varga D1 D2 D3 D7 D9 D12 D30
    pub saptavargaja_parts: Vec<f64>,
    /// nathonnata, paksha, tribhaga, varsha+masa+dina+hora, ayana
    pub kala_parts: Vec<f64>,
    pub sthana: f64,
    pub dig: f64,
    pub kala: f64,
    pub cheshta: Option<f64>,
    pub naisargika: f64,
    pub drik: f64,
    pub total: f64,
    pub rupas: f64,
    pub required: f64,
    pub ratio: f64,
    pub rank: u8,
    pub strong: Option<bool>,
    /// uchcha rasmi, cheshta rasmi, ishta, kashta (BPHS 28.2-6)
    pub uchcha_rasmi: f64,
    pub cheshta_rasmi: f64,
    pub ishta: f64,
    pub kashta: f64,
}

pub struct BhavaRow {
    pub house: u8,
    pub madhya: f64,
    pub total: f64,
    pub rank: u8,
}

pub struct Upagraha {
    pub name: String,
    pub lon: f64,
}

pub struct StrengthView {
    pub planets: Vec<ShadbalaRow>,
    pub bhavas: Vec<BhavaRow>,
    /// day | twilight | night (bhava bala birth-period addition)
    pub birth_period: String,
    pub upagrahas: Vec<Upagraha>,
    /// Whether the other value of each option would change any total for this chart.
    pub paksha_rule_matters: bool,
    pub ayana_method_matters: bool,
    pub double_sun_ayana_matters: bool,
}

fn rank(xs: &[f64]) -> Vec<u8> {
    xs.iter().map(|x| 1 + xs.iter().filter(|y| *y > x).count() as u8).collect()
}

/// cheshta: surya_siddhanta | modern; paksha_rule: verse | 3.11; ayana_method: verse | declination;
/// sunrise (time-based upagrahas): crc | hindu | astronomical. Planetary war is not applied.
/// Async: shadbala is the slowest of these views, so it runs on a bridge worker thread.
pub fn strength_view(
    jd_ut: f64, lat: f64, lon: f64, cheshta: String, paksha_rule: String, ayana_method: String, double_sun_ayana: bool,
    sunrise: String, ayanamsa: String, true_node: bool,
) -> Result<StrengthView, String> {
    if !["verse", "3.11"].contains(&paksha_rule.as_str()) {
        return Err(format!("paksha_rule: {paksha_rule}"));
    }
    if !["verse", "declination"].contains(&ayana_method.as_str()) {
        return Err(format!("ayana_method: {ayana_method}"));
    }
    let c = chart(jd_ut, lat, lon, &cheshta, &ayanamsa, true_node)?;
    let totals = |p: &str, a: &str, d: bool| {
        sb::shadbala(&c, &sb::Options { paksha_rule: p, ayana_method: a, double_sun_ayana: d, cheshta_override: &[] })
            .map(|s| s.total)
    };
    let st = sb::shadbala(
        &c,
        &sb::Options {
            paksha_rule: &paksha_rule,
            ayana_method: &ayana_method,
            double_sun_ayana,
            cheshta_override: &[],
        },
    );
    let base = st.clone().map(|s| s.total);
    let other = |x: &str, a: &str, b: &str| if x == a { b.to_string() } else { a.to_string() };
    let period = sb::birth_period(c.jd, c.sunrise, c.sunset, c.next_sunrise);
    let bb = sb::bhava_bala(&c, &base, period);
    let ranks = rank(&base);
    let branks = rank(&bb);
    let planets = st
        .iter()
        .enumerate()
        .map(|(p, s)| {
            let ik = sb::ishta_kashta(c.lon[p] - sb::debilitation_point(p), sb::cheshta_kendra(p, &c).expect("kendra"));
            ShadbalaRow {
                planet: vargas::SEVEN[p].into(),
                sthana_parts: s.sthana_parts.to_vec(),
                saptavargaja_parts: s.saptavargaja_parts.to_vec(),
                kala_parts: s.kala_parts.to_vec(),
                sthana: s.sthana,
                dig: s.dig,
                kala: s.kala,
                cheshta: s.cheshta,
                naisargika: s.naisargika,
                drik: s.drik,
                total: s.total,
                rupas: s.rupas,
                required: s.required,
                ratio: s.total / s.required,
                rank: ranks[p],
                strong: s.strong,
                uchcha_rasmi: ik[0],
                cheshta_rasmi: ik[1],
                ishta: ik[4],
                kashta: ik[5],
            }
        })
        .collect();
    let sun = c.lon[0];
    let tb = upagraha::time_based(jd_ut, lat, lon, &sunrise, aya(&ayanamsa)?)?;
    let upagrahas = upagraha::SUN_BASED
        .iter()
        .zip(upagraha::sun_based(sun))
        .chain(upagraha::TIME_BASED.iter().zip(tb))
        .map(|(n, l)| Upagraha { name: n.to_string(), lon: l })
        .collect();
    Ok(StrengthView {
        planets,
        bhavas: (0..12)
            .map(|i| BhavaRow { house: i as u8 + 1, madhya: c.madhyas[i], total: bb[i], rank: branks[i] })
            .collect(),
        birth_period: period.into(),
        upagrahas,
        paksha_rule_matters: totals(&other(&paksha_rule, "verse", "3.11"), &ayana_method, double_sun_ayana) != base,
        ayana_method_matters: totals(&paksha_rule, &other(&ayana_method, "verse", "declination"), double_sun_ayana)
            != base,
        double_sun_ayana_matters: totals(&paksha_rule, &ayana_method, !double_sun_ayana) != base,
    })
}

// --- Ashtakavarga --------------------------------------------------------------------------------
pub struct BavRow {
    /// sun..saturn, or lagna (its row has no reduction or pinda)
    pub contributor: String,
    pub bindus: Vec<u32>,
    pub total: u32,
    /// After trikona then ekadhipatya shodhana.
    pub reduced: Vec<u32>,
    pub rasi_pinda: u32,
    pub graha_pinda: u32,
    pub yoga_pinda: u32,
}

pub struct AshtakavargaView {
    /// Signs (0 = Aries) of sun..saturn and the lagna.
    pub signs: Vec<u8>,
    pub lagna_deg: f64,
    pub bav: Vec<BavRow>,
    pub sav: Vec<u32>,
    pub sav_total: u32,
    /// favourable | medium | adverse (BPHS 72.3-5)
    pub sav_grades: Vec<String>,
}

/// table: bphs | bj; raman_rule_12: Raman XXVI.12 in trikona shodhana.
#[flutter_rust_bridge::frb(sync)]
pub fn ashtakavarga_view(
    jd_ut: f64, lat: f64, lon: f64, table: String, raman_rule_12: bool, ayanamsa: String, true_node: bool,
) -> Result<AshtakavargaView, String> {
    let c = chart(jd_ut, lat, lon, "surya_siddhanta", &ayanamsa, true_node)?;
    let sign = |x: f64| (x.rem_euclid(360.0) / 30.0).floor() as usize; // whole sign of a longitude
    let signs: av::Signs = std::array::from_fn(|i| sign(if i == 7 { c.asc } else { c.lon[i] }));
    let mut bav = vec![];
    for p in 0..7 {
        let b = av::bav(&signs, p, &table)?;
        let red = av::reduce(&signs, p, &table, raman_rule_12)?;
        let (r, g, y) = av::pinda(&signs, &red);
        bav.push(BavRow {
            contributor: av::CONTRIBUTORS[p].into(),
            total: b.iter().sum(),
            bindus: b.to_vec(),
            reduced: red.to_vec(),
            rasi_pinda: r,
            graha_pinda: g,
            yoga_pinda: y,
        });
    }
    if let Ok(b) = av::bav(&signs, 7, &table) {
        bav.push(BavRow {
            contributor: "lagna".into(),
            total: b.iter().sum(),
            bindus: b.to_vec(),
            reduced: vec![],
            rasi_pinda: 0,
            graha_pinda: 0,
            yoga_pinda: 0,
        });
    }
    let sav = av::sav(&signs, &table)?;
    Ok(AshtakavargaView {
        signs: signs.map(|s| s as u8).to_vec(),
        lagna_deg: c.asc.rem_euclid(30.0),
        bav,
        sav_total: sav.iter().sum(),
        sav_grades: sav.iter().map(|&x| av::sav_grade(x).into()).collect(),
        sav: sav.to_vec(),
    })
}

// --- Jaimini -------------------------------------------------------------------------------------
/// `planets` empty = the role is unfilled (a tie above it took two planets).
pub struct Karaka {
    pub role: String,
    pub planets: Vec<String>,
}

pub struct Point {
    pub name: String,
    pub sign: u8,
}

pub struct SpecialLagna {
    pub name: String,
    pub lon: f64,
}

pub struct CharaPeriod {
    pub sign: u8,
    pub years: i32,
    pub start: String,
    pub end: String,
}

pub struct JaiminiView {
    pub lagna_sign: u8,
    pub lagna_deg: f64,
    /// sun..ketu: (sign, degrees in sign)
    pub planet_signs: Vec<u8>,
    pub planet_degs: Vec<f64>,
    pub karakas: Vec<Karaka>,
    /// A1..A12, UL (upapada), KK (karakamsa, a navamsa sign)
    pub points: Vec<Point>,
    /// Lords picked for Scorpio and Aquarius (BPHS 46.158-166, counting forward).
    pub co_lords: Vec<Point>,
    pub special_lagnas: Vec<SpecialLagna>,
    /// For each sign 0-11, the signs it aspects (BPHS 8.1-5).
    pub rasi_drishti: Vec<Vec<u8>>,
    pub chara_dasha: Vec<CharaPeriod>,
}

const ROLES8: [&str; 8] = [
    "atmakaraka",
    "amatyakaraka",
    "bhratrikaraka",
    "matrikaraka",
    "pitrikaraka",
    "putrakaraka",
    "jnatikaraka",
    "darakaraka",
];

/// scheme: 8 | 7 | 7_rahu_on_tie; upapada_rule: a12 | odd_even; count_rule: minus_one | inclusive; cycles 1 | 2;
/// sunrise (special lagnas): crc | hindu | astronomical. Chara dasha dates use a 365.2422-day year.
#[flutter_rust_bridge::frb(sync)]
pub fn jaimini_view(
    jd_ut: f64, lat: f64, lon: f64, scheme: String, upapada_rule: String, count_rule: String, cycles: u8,
    sunrise: String, ayanamsa: String, true_node: bool,
) -> Result<JaiminiView, String> {
    if !["minus_one", "inclusive"].contains(&count_rule.as_str()) {
        return Err(format!("count_rule: {count_rule}"));
    }
    if !["a12", "odd_even"].contains(&upapada_rule.as_str()) {
        return Err(format!("upapada_rule: {upapada_rule}"));
    }
    let c = chart(jd_ut, lat, lon, "surya_siddhanta", &ayanamsa, true_node)?;
    let pos = |x: f64| jm::Pos { sign: (x.rem_euclid(360.0) / 30.0).floor() as usize, deg: x.rem_euclid(30.0) };
    let sc = jm::SChart { lagna: pos(c.asc), planets: PLANETS.iter().zip(c.lon).map(|(&p, l)| (p, pos(l))).collect() };
    let k = jm::chara_karakas(&sc, &scheme)?;
    let karakas = ROLES8
        .iter()
        .map(|r| Karaka {
            role: r.to_string(),
            planets: k.iter().find(|x| x.0 == *r).map_or(vec![], |x| x.1.iter().map(|p| p.to_string()).collect()),
        })
        .collect();
    let mut points: Vec<Point> =
        (1..=12).map(|h| Point { name: format!("A{h}"), sign: jm::arudha(&sc, h) as u8 }).collect();
    points.push(Point { name: "UL".into(), sign: jm::upapada(&sc, &upapada_rule) as u8 });
    points.push(Point { name: "KK".into(), sign: jm::karakamsa(&sc, &scheme)? as u8 });
    let (sl, _) = jm::special_lagnas(jd_ut, lat, lon, aya(&ayanamsa)?, &sunrise)?;
    let mut t = 0i32;
    let chara_dasha = jm::chara_dasha(&sc, &count_rule, cycles)
        .into_iter()
        .map(|(s, y)| {
            let p = CharaPeriod {
                sign: s as u8,
                years: y as i32,
                start: date(jd_ut + t as f64 * 365.2422),
                end: date(jd_ut + (t + y as i32) as f64 * 365.2422),
            };
            t += y as i32;
            p
        })
        .collect();
    Ok(JaiminiView {
        lagna_sign: sc.lagna.sign as u8,
        lagna_deg: sc.lagna.deg,
        planet_signs: sc.planets.iter().map(|p| p.1.sign as u8).collect(),
        planet_degs: sc.planets.iter().map(|p| p.1.deg).collect(),
        karakas,
        points,
        co_lords: [7, 10]
            .into_iter()
            .map(|s| Point { name: jm::lord(&sc, s, jm::fwd).into(), sign: s as u8 })
            .collect(),
        special_lagnas: ["bhava_lagna", "hora_lagna", "ghatika_lagna"]
            .iter()
            .zip(sl)
            .map(|(n, l)| SpecialLagna { name: n.to_string(), lon: l })
            .collect(),
        rasi_drishti: (0..12).map(|s| jm::rasi_aspects(s).into_iter().map(|x| x as u8).collect()).collect(),
        chara_dasha,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const JD: f64 = 2451545.0;

    #[test]
    fn views_follow_the_charts_ayanamsa_and_node() {
        let v = |aya: &str, tn: bool| {
            vargas_view(JD, 13.0, 77.58, "bphs".into(), "bphs".into(), "bphs".into(), aya.into(), tn).unwrap()
        };
        let d1 = |v: &VargasView| v.charts[0].rows.iter().map(|r| (r.body.clone(), r.deg)).collect::<Vec<_>>();
        // D1 degrees equal the core chart's in each ayanamsa (the Moon: after the lagna and the Sun)
        for aya in ["lahiri", "raman", "kp_new"] {
            let c = engine_rs::chart_node(JD, 13.0, 77.58, Ayanamsa::parse(aya).unwrap(), false).unwrap();
            let moon = d1(&v(aya, false)).into_iter().find(|r| r.0 == "moon").unwrap();
            assert!((moon.1 - c.planets[1].lon % 30.0).abs() < 1e-6, "{aya}");
        }
        assert_ne!(d1(&v("lahiri", false)), d1(&v("raman", false)));
        let rahu = |tn| d1(&v("lahiri", tn)).into_iter().find(|r| r.0 == "rahu").unwrap();
        assert_ne!(rahu(false), rahu(true), "Rahu moves with the true node");
        let s = |aya: &str| {
            strength_view(
                JD,
                13.0,
                77.58,
                "surya_siddhanta".into(),
                "verse".into(),
                "verse".into(),
                false,
                "crc".into(),
                aya.into(),
                false,
            )
            .unwrap()
        };
        assert_ne!(s("lahiri").planets[0].total, s("raman").planets[0].total);
        let a =
            |aya: &str| ashtakavarga_view(JD, 13.0, 77.58, "bphs".into(), false, aya.into(), false).unwrap().lagna_deg;
        assert!((a("lahiri") - a("raman")).abs() > 0.5);
        assert!(
            vargas_view(JD, 13.0, 77.58, "bphs".into(), "bphs".into(), "bphs".into(), "fagan".into(), false).is_err()
        );
    }
}
