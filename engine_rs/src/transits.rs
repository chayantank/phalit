//! Gochara (transits) from the natal Moon with vedha and ashtakavarga bindus, and a sign-ingress finder:
//! Tables: content/reference/transits.yaml (PD 26 = Phaladeepika, Sastri; Raman XXXIV).
//! Bodies: PLANETS order (seven, rahu, ketu); ephemeris as lib.rs (mean equinox, mean node unless true_node).

use crate::ashtakavarga as akv;
use crate::*;

/// Favourable houses from the natal Moon (PD 26.3-8).
const FAVOURABLE: [&[u8]; 9] = [
    &[3, 6, 10, 11],
    &[1, 3, 6, 7, 10, 11],
    &[3, 6, 11],
    &[2, 4, 6, 8, 10, 11],
    &[2, 5, 7, 9, 11],
    &[1, 2, 3, 4, 5, 8, 9, 11, 12],
    &[3, 6, 11],
    &[3, 6, 10, 11],
    &[3, 6, 10, 11],
];
/// Favourable house -> vedha house (PD 26.3-8); nodes have none.
const VEDHA: [&[(u8, u8)]; 7] = [
    &[(11, 5), (3, 9), (10, 4), (6, 12)],
    &[(7, 2), (1, 5), (6, 12), (11, 8), (10, 4), (3, 9)],
    &[(3, 12), (11, 5), (6, 9)],
    &[(2, 5), (4, 3), (6, 9), (8, 1), (10, 8), (11, 12)],
    &[(2, 12), (11, 8), (9, 10), (5, 4), (7, 3)],
    &[(1, 8), (2, 7), (3, 1), (4, 10), (5, 9), (8, 5), (9, 11), (12, 6), (11, 3)],
    &[(3, 12), (11, 5), (6, 9)],
];
/// PD 26.34 (all at once): house of each body; the Ketu is not named.
const DANGER_26_34: [(usize, u8); 8] = [(1, 8), (2, 7), (7, 9), (5, 6), (4, 3), (0, 5), (6, 1), (3, 4)];

/// Sidereal longitude, as kp.chart: tropical without nutation minus a mean ayanamsa. Lock held.
pub(crate) fn sid_lon(body: usize, jd: f64, aya: Ayanamsa) -> Result<f64, String> {
    sid_lon_node(body, jd, aya, false)
}

/// As sid_lon, with the true node for Rahu and Ketu when `true_node`. Lock held.
pub(crate) fn sid_lon_node(body: usize, jd: f64, aya: Ayanamsa, true_node: bool) -> Result<f64, String> {
    let pid = if body >= 7 {
        if true_node {
            SE_TRUE_NODE
        } else {
            SE_MEAN_NODE
        }
    } else {
        PLANET_IDS[body]
    };
    let lng = calc(jd, pid, SEFLG_NONUT)?[0];
    Ok(pymod(lng - ayanamsa_locked(jd, aya) + if body == 8 { 180.0 } else { 0.0 }, 360.0))
}

pub fn sidereal_lon(body: usize, jd: f64, aya: Ayanamsa) -> Result<f64, String> {
    let _g = swe_lock();
    sid_lon(body, jd, aya)
}

/// vedha "pd" (default) or "raman" (Raman XXXIV p.257-258: Mercury 10->7, Venus 11->6 and 12->3).
pub fn vedha_table(p: usize, vedha: &str) -> Vec<(u8, u8)> {
    let mut pairs = if p < 7 { VEDHA[p].to_vec() } else { vec![] };
    if vedha == "raman" {
        let upd: &[(u8, u8)] = match p {
            3 => &[(10, 7)],
            5 => &[(11, 6), (12, 3)],
            _ => &[],
        };
        for &(f, v) in upd {
            if let Some(x) = pairs.iter_mut().find(|x| x.0 == f) {
                x.1 = v
            } else {
                pairs.push((f, v))
            }
        }
    }
    pairs
}

fn blocked(p: usize, house: u8, houses: &[u8; 9]) -> Vec<&'static str> {
    // obstructors: the seven; Sun-Saturn and Moon-Mercury cause no vedha to each other
    (0..7)
        .filter(|&q| q != p && houses[q] == house && ![(0, 6), (6, 0), (1, 3), (3, 1)].contains(&(p, q)))
        .map(|q| PLANETS[q])
        .collect()
}

#[derive(Clone, Debug, PartialEq)]
pub struct Gochara {
    pub house: u8,
    pub favourable_house: bool,
    pub vedha_house: Option<u8>,
    pub vedha_by: Vec<&'static str>,
    pub status: &'static str,
    pub danger_pd_26_33: bool,
    pub danger_pd_26_34: bool,
}

/// Verdict for body p given every body's house from the natal Moon.
pub fn classify(p: usize, houses: &[u8; 9], vedha: &str) -> Gochara {
    let h = houses[p];
    let fav = FAVOURABLE[p].contains(&h);
    let pairs = vedha_table(p, vedha);
    let mut g = Gochara {
        house: h,
        favourable_house: fav,
        vedha_house: None,
        vedha_by: vec![],
        status: if fav { "favourable" } else { "unfavourable" },
        danger_pd_26_33: [6, 0, 2, 4].contains(&p) && [12, 8, 1].contains(&h),
        danger_pd_26_34: DANGER_26_34.iter().any(|&(b, x)| b == p && x == h),
    };
    let hit =
        if fav { pairs.iter().find(|x| x.0 == h).map(|x| x.1) } else { pairs.iter().find(|x| x.1 == h).map(|x| x.0) };
    if let Some(vh) = hit {
        g.vedha_house = Some(vh);
        g.vedha_by = blocked(p, vh, houses);
        if !g.vedha_by.is_empty() {
            g.status = if fav { "obstructed" } else { "relieved" };
        } // PD 26.3-8; Raman p.257
    }
    g
}

/// PD 26.34 read as all eight placements at once.
pub fn danger_26_34_all(houses: &[u8; 9]) -> bool {
    DANGER_26_34.iter().all(|&(b, h)| houses[b] == h)
}

#[derive(Clone, Debug)]
pub struct Row {
    pub sign: usize,
    pub g: Gochara,
    pub sav: u32,
    pub sav_grade: &'static str,
    pub bindus: Option<u32>,
}

/// One row per body (PLANETS order) for a natal sign chart (ashtakavarga CONTRIBUTORS order) at jd.
pub fn transits(
    natal: &akv::Signs, jd: f64, aya: Ayanamsa, true_node: bool, table: &str, vedha: &str,
) -> Result<Vec<Row>, String> {
    let signs: Vec<usize> = {
        let _g = swe_lock();
        (0..9)
            .map(|b| sid_lon_node(b, jd, aya, true_node).map(|l| pyfloordiv(l, 30.0) as usize))
            .collect::<Result<_, _>>()?
    };
    let houses: [u8; 9] = std::array::from_fn(|b| ((signs[b] + 12 - natal[1]) % 12 + 1) as u8);
    let sav = akv::sav(natal, table)?;
    (0..9)
        .map(|b| {
            Ok(Row {
                sign: signs[b],
                g: classify(b, &houses, vedha),
                sav: sav[signs[b]],
                sav_grade: akv::sav_grade(sav[signs[b]]),
                bindus: if b < 7 { Some(akv::bav(natal, b, table)?[signs[b]]) } else { None },
            })
        })
        .collect()
}

/// First jd > jd_start at which `body` enters sidereal `sign`, direct or retrograde; None within max_days.
pub fn next_ingress(
    body: usize, sign: usize, jd_start: f64, aya: Ayanamsa, true_node: bool, max_days: f64, tol: f64,
) -> Result<Option<f64>, String> {
    let _g = swe_lock();
    let inside = |jd: f64| sid_lon_node(body, jd, aya, true_node).map(|l| pyfloordiv(l, 30.0) as usize == sign);
    let step = if body == 1 { 0.1 } else { 0.5 };
    let (mut prev_jd, mut prev) = (jd_start, inside(jd_start)?);
    let mut jd = jd_start;
    while jd < jd_start + max_days {
        jd += step;
        let cur = inside(jd)?;
        if cur && !prev {
            let (mut lo, mut hi) = (prev_jd, jd);
            while hi - lo > tol {
                let mid = (lo + hi) / 2.0;
                if inside(mid)? {
                    hi = mid
                } else {
                    lo = mid
                }
            }
            return Ok(Some(hi));
        }
        (prev_jd, prev) = (jd, cur);
    }
    Ok(None)
}

/// When Sade Sati next begins (Saturn enters the 12th from the natal Moon's sign) or, while it runs (Saturn in the 12th,
/// 1st or 2nd from it), ends (Saturn enters the 3rd); None beyond 40 years. The Transit view and the report's Explain
/// page both read it.
pub fn sade_sati_change(
    moon_sign: usize, saturn_house: u8, jd: f64, aya: Ayanamsa, true_node: bool,
) -> Result<Option<f64>, String> {
    let target = if matches!(saturn_house, 12 | 1 | 2) { (moon_sign + 2) % 12 } else { (moon_sign + 11) % 12 };
    next_ingress(6, target, jd, aya, true_node, 40.0 * 365.25, 1e-7)
}

/// First jd > jd_start at which `body` has left the sidereal sign it occupies at jd_start (forward or retrograde);
/// None within max_days.
pub fn sign_exit(
    body: usize, jd_start: f64, aya: Ayanamsa, true_node: bool, max_days: f64, tol: f64,
) -> Result<Option<f64>, String> {
    let _g = swe_lock();
    let sign = |jd: f64| sid_lon_node(body, jd, aya, true_node).map(|l| pyfloordiv(l, 30.0) as usize);
    let s0 = sign(jd_start)?;
    let step = if body == 1 { 0.1 } else { 0.5 };
    let mut jd = jd_start;
    while jd < jd_start + max_days {
        let (lo0, hi0) = (jd, jd + step);
        jd = hi0;
        if sign(hi0)? != s0 {
            let (mut lo, mut hi) = (lo0, hi0);
            while hi - lo > tol {
                let mid = (lo + hi) / 2.0;
                if sign(mid)? == s0 {
                    lo = mid
                } else {
                    hi = mid
                }
            }
            return Ok(Some(hi));
        }
    }
    Ok(None)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sign_exit_is_the_first_ingress_either_way() {
        let jd = julday(2026, 12, 7, 0.0);
        for b in 0..9 {
            let s = pyfloordiv(sidereal_lon(b, jd, Ayanamsa::Lahiri).unwrap(), 30.0) as usize;
            let want = [(s + 1) % 12, (s + 11) % 12]
                .into_iter()
                .filter_map(|t| next_ingress(b, t, jd, Ayanamsa::Lahiri, false, 1100.0, 1e-7).unwrap())
                .fold(f64::MAX, f64::min);
            let got = sign_exit(b, jd, Ayanamsa::Lahiri, false, 1100.0, 1e-7).unwrap().unwrap();
            assert!((got - want).abs() < 1e-5, "{b}: {got} {want}");
        }
    }

    #[test]
    fn sade_sati_change_is_its_next_start_or_its_end() {
        let jd = julday(2026, 12, 7, 0.0);
        let sat = pyfloordiv(sidereal_lon(6, jd, Ayanamsa::Lahiri).unwrap(), 30.0) as usize;
        let sign_at = |t: f64| pyfloordiv(sidereal_lon(6, t + 1e-4, Ayanamsa::Lahiri).unwrap(), 30.0) as usize;
        for moon in 0..12 {
            let house = ((sat + 12 - moon) % 12 + 1) as u8;
            let t = sade_sati_change(moon, house, jd, Ayanamsa::Lahiri, false).unwrap().unwrap();
            let runs = matches!(house, 12 | 1 | 2);
            assert_eq!(sign_at(t), if runs { (moon + 2) % 12 } else { (moon + 11) % 12 }, "Moon in {moon}");
        }
    }
}
