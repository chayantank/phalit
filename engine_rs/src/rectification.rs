//! Rectification hints: the factors that change fastest with the birth time.

use crate::*;

pub const KINDS: [&str; 4] = ["lagna_sign", "d9_lagna", "moon_pada", "antardasha"];
const STEP: f64 = 1.0 / 1440.0; // shortcut: 1-minute sampling; a change shorter than a minute can be missed

#[derive(Clone, Debug, PartialEq)]
pub enum Val {
    N(i64),
    L(&'static str),
}

#[derive(Clone, Debug)]
pub struct Event {
    pub kind: &'static str,
    pub jd: f64,
    pub from: Val,
    pub to: Val,
}

/// Sidereal lagna at jd as `chart` gives it (true-equinox ascendant to mean-equinox sidereal); lock held.
fn asc(jd: f64, lat: f64, lon: f64, aya: Ayanamsa) -> Result<f64, String> {
    let a = ayanamsa_locked(jd, aya);
    let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
    unsafe { ffi::swe_houses_ex(jd, 0, lat, lon, b'P' as std::os::raw::c_int, c.as_mut_ptr(), ascmc.as_mut_ptr()) };
    Ok(pymod(ascmc[0] - calc(jd, SE_ECL_NUT, 0)?[2] - a, 360.0))
}

/// (lagna sign, navamsa lagna sign, Moon pada index 0-107, antardasha lord) at jd; lock held.
fn state(jd: f64, lat: f64, lon: f64, aya: Ayanamsa) -> Result<[Val; 4], String> {
    let asc = asc(jd, lat, lon, aya)?;
    let moon = transits::sid_lon(1, jd, aya)?;
    Ok([
        Val::N(pyfloordiv(asc, 30.0) as i64),
        Val::N(vargas::varga(asc, 9, "bphs")?.sign.unwrap() as i64),
        Val::N((moon * 3.0 / 10.0) as i64),
        Val::L(lords(moon).sub_lord),
    ])
}

/// Every change of a KINDS factor within jd +- window_minutes, sorted by time.
pub fn boundary_scan(jd: f64, lat: f64, lon: f64, window_minutes: f64, aya: Ayanamsa) -> Result<Vec<Event>, String> {
    let _g = swe_lock();
    let n = window_minutes as i64;
    let ts: Vec<f64> = (-n..=n).map(|k| jd + k as f64 * STEP).collect();
    let states = ts.iter().map(|&t| state(t, lat, lon, aya)).collect::<Result<Vec<_>, _>>()?;
    let mut out = vec![];
    for k in 1..ts.len() {
        let (s0, s1) = (&states[k - 1], &states[k]);
        for i in 0..4 {
            if s0[i] == s1[i] {
                continue;
            }
            let (mut lo, mut hi) = (ts[k - 1], ts[k]);
            for _ in 0..30 {
                let mid = (lo + hi) / 2.0;
                if state(mid, lat, lon, aya)?[i] == s0[i] {
                    lo = mid
                } else {
                    hi = mid
                }
            }
            out.push(Event { kind: KINDS[i], jd: hi, from: s0[i].clone(), to: s1[i].clone() });
        }
    }
    out.sort_by(|a, b| a.jd.total_cmp(&b.jd)); // stable sort: ties keep their order
    Ok(out)
}

/// The time bar's event steps: the first instant after jd (back: before jd) at which `kind` changes, plus 1e-7 day
/// (~9 ms) so that instant already shows the new value; changes within 1e-6 day of jd are skipped, so stepping again
/// moves on. None when there is none within 1100 days. Kinds and their divisions:
/// - lagna_sign (30 deg) and d9_lagna (3 deg 20', one navamsa): the `boundary_scan` factors, lagna as `chart`;
/// - tithi (12 deg of Moon - Sun, as the panchang);
/// - nakshatra (of the Moon, 13 deg 20') and sign:N (the sign of PLANETS[N]); positions as `chart` (mean node).
/// shortcut: bodies that turn retrograde are sampled every 0.5 day (as transits::next_ingress), so a sign change undone
/// within half a day is missed; sample finer if stations on a sign edge ever matter.
pub fn next_boundary(
    kind: &str, jd: f64, back: bool, lat: f64, lon: f64, aya: Ayanamsa,
) -> Result<Option<f64>, String> {
    let body = match kind.strip_prefix("sign:") {
        Some(b) => Some(b.parse::<usize>().ok().filter(|&b| b < 9).ok_or("sign:N needs N in 0-8")?),
        None => None,
    };
    let value = |t: f64| -> Result<i64, String> {
        Ok(match (kind, body) {
            ("lagna_sign", _) => pyfloordiv(asc(t, lat, lon, aya)?, 30.0) as i64,
            ("d9_lagna", _) => pyfloordiv(asc(t, lat, lon, aya)?, 10.0 / 3.0) as i64,
            ("tithi", _) => pyfloordiv(panchang::elongation(t), 12.0) as i64,
            ("nakshatra", _) => pyfloordiv(transits::sid_lon(1, t, aya)?, 40.0 / 3.0) as i64,
            (_, Some(b)) => pyfloordiv(transits::sid_lon(b, t, aya)?, 30.0) as i64,
            _ => return Err(format!("unknown boundary kind {kind}")),
        })
    };
    // the lagna, the Moon, the tithi and the Sun only move forward, so any step finds the first change
    let step = match (kind, body) {
        ("lagna_sign" | "d9_lagna", _) => 1.0 / 24.0,
        (_, Some(0)) => 1.0,
        (_, Some(b)) if b > 1 => 0.5,
        _ => 0.25,
    };
    let dir = if back { -1.0 } else { 1.0 };
    let _g = swe_lock();
    let start = jd + dir * 1e-6;
    let v0 = value(start)?;
    let mut t = start;
    while (t - start).abs() < 1100.0 {
        let next = t + dir * step;
        if value(next)? != v0 {
            // bisect for the first instant of the later value: the change from v0 (forward) or into v0 (back)
            let (mut lo, mut hi) = if back { (next, t) } else { (t, next) };
            while hi - lo > 1e-8 {
                let mid = (lo + hi) / 2.0;
                if (value(mid)? == v0) != back {
                    lo = mid
                } else {
                    hi = mid
                }
            }
            return Ok(Some(hi + 1e-7));
        }
        t = next;
    }
    Ok(None)
}

#[cfg(test)]
mod tests {
    use super::*;

    const LAT: f64 = 13.0;
    const LON: f64 = 77.58;
    const JD: f64 = 2451545.0; // 2000-01-01 12:00 UT

    fn next(kind: &str, jd: f64, back: bool) -> f64 {
        next_boundary(kind, jd, back, LAT, LON, Ayanamsa::Lahiri).unwrap().unwrap()
    }

    #[test]
    fn lagna_steps_match_boundary_scan() {
        // independent: boundary_scan samples every minute and bisects 30 times
        let ev = boundary_scan(JD, LAT, LON, 180.0, Ayanamsa::Lahiri).unwrap();
        for kind in ["lagna_sign", "d9_lagna"] {
            let first = ev.iter().find(|e| e.kind == kind && e.jd > JD).unwrap().jd;
            assert!((next(kind, JD, false) - first).abs() < 2e-7, "{kind}");
            let last = ev.iter().rev().find(|e| e.kind == kind && e.jd < JD).unwrap().jd;
            assert!((next(kind, JD, true) - last).abs() < 2e-7, "{kind} back");
        }
    }

    #[test]
    fn tithi_and_nakshatra_match_the_panchang() {
        // independent: the panchang's segment ends (panchang::cross, 40 bisections); its nakshatra is Lahiri from
        // SEFLG_SIDEREAL, the chart's from mean-equinox longitudes minus the ayanamsa: equal to well under a second
        let p =
            panchang::panchang(2000, 1, 1, LAT, LON, 5.5, "crc", "brihat_samhita", false, "amanta", Ayanamsa::Lahiri)
                .unwrap();
        let t = next("tithi", p.sunrise, false);
        assert!((t - p.tithi[0].end).abs() < 2e-7, "{} {}", t, p.tithi[0].end);
        let n = next("nakshatra", p.sunrise, false);
        assert!((n - p.nakshatra[0].end).abs() < 1e-5, "{} {}", n, p.nakshatra[0].end);
    }

    #[test]
    fn sun_ingress_matches_next_ingress() {
        // independent: transits::next_ingress (0.5-day steps, bisection to 1e-7)
        let sign = (transits::sidereal_lon(0, JD, Ayanamsa::Lahiri).unwrap() / 30.0) as usize;
        let want =
            transits::next_ingress(0, (sign + 1) % 12, JD, Ayanamsa::Lahiri, false, 40.0, 1e-9).unwrap().unwrap();
        assert!((next("sign:0", JD, false) - want).abs() < 2e-7);
        // Saturn: a slow body that turns retrograde
        let sat = (transits::sidereal_lon(6, JD, Ayanamsa::Lahiri).unwrap() / 30.0) as usize;
        let s = next("sign:6", JD, false);
        let want = [(sat + 1) % 12, (sat + 11) % 12]
            .iter()
            .filter_map(|&g| transits::next_ingress(6, g, JD, Ayanamsa::Lahiri, false, 1100.0, 1e-9).unwrap())
            .fold(f64::MAX, f64::min);
        assert!((s - want).abs() < 2e-7, "{s} {want}");
    }

    #[test]
    fn back_and_forth_and_the_value_changes() {
        for kind in ["lagna_sign", "d9_lagna", "tithi", "nakshatra", "sign:1", "sign:7"] {
            let (b1, b0) = (next(kind, JD, false), next(kind, JD, true));
            assert!(b0 < JD && JD < b1, "{kind}");
            assert!((next(kind, b0, false) - b1).abs() < 2e-7, "{kind}: no boundary between the previous and the next");
            assert!(next(kind, b1, false) > b1 + 1e-6, "{kind}: stepping again moves on");
        }
        // the value differs on either side of the instant
        let m = |t| transits::sidereal_lon(1, t, Ayanamsa::Lahiri).unwrap() / (40.0 / 3.0);
        let b = next("nakshatra", JD, false);
        assert_ne!(m(b).floor(), m(b - 2e-7).floor());
        assert!(next_boundary("sign:9", JD, false, LAT, LON, Ayanamsa::Lahiri).is_err());
        assert!(next_boundary("hora", JD, false, LAT, LON, Ayanamsa::Lahiri).is_err());
    }
}
