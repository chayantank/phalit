//! Divisional charts (vargas) and vimshopaka bala (BPHS ch. 6-7).
//! Tables and verse refs: content/reference/vargas.yaml.
//! Arithmetic is exact: the longitude is snapped with Fraction(x).limit_denominator(10**9),
//! then everything is integer arithmetic on p/q.

use crate::{limit_denominator, SIGN_LORDS};

pub const NUMBERS: [u32; 16] = [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60];
pub const SEVEN: [&str; 7] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"];

/// Exact p/q (q <= 1e9) of a sidereal longitude, reduced mod 360.
pub(crate) fn exact360(lon: f64) -> (u128, u128) {
    // shortcut: assumes lon >= 0 (all chart longitudes are 0-360); tiny values snap to 0 as in lib.rs lords()
    let (p, q) = if lon < 1e-6 { (0, 1) } else { limit_denominator(lon, 1_000_000_000) };
    (p % (360 * q), q)
}

#[derive(Clone, Debug, PartialEq)]
pub struct Varga {
    pub sign: Option<u8>,
    pub lord: &'static str,
    pub part: u32,
}

enum Start {
    Rel(usize),
    Abs(usize),
}
enum Rule {
    Lords([(&'static str, u128); 5], usize),
    Parts(u128, bool, u128, fn(usize) -> Start),
}

// vargas.yaml (BPHS 6.5-41): parts, continuous, step, start by sign (odd/even or movable/fixed/dual)
fn rule(n: u32, scheme: &str) -> Option<Rule> {
    use Start::*;
    Some(match (n, scheme) {
        (1, "bphs") | (12, "bphs") | (60, "bphs") => Rule::Parts(n as u128, false, 1, |_| Rel(0)),
        (2, "bphs") => Rule::Lords([("sun", 15), ("moon", 15), ("", 0), ("", 0), ("", 0)], 2), // 6.5-6
        (2, "count_from_aries") => Rule::Parts(2, true, 1, |_| Rel(0)),
        (3, "bphs") => Rule::Parts(3, false, 4, |_| Rel(0)),
        (3, "parivritti") => Rule::Parts(3, true, 1, |_| Rel(0)),
        (4, "bphs") => Rule::Parts(4, false, 3, |_| Rel(0)),
        (7, "bphs") => Rule::Parts(7, false, 1, |s| if s % 2 == 0 { Rel(0) } else { Rel(6) }),
        (9, "bphs") => Rule::Parts(9, false, 1, |s| Rel([0, 8, 4][s % 3])),
        (10, "bphs") => Rule::Parts(10, false, 1, |s| if s % 2 == 0 { Rel(0) } else { Rel(8) }),
        (16, "bphs") | (45, "bphs") => Rule::Parts(n as u128, false, 1, |s| Abs([0, 4, 8][s % 3])),
        (20, "bphs") => Rule::Parts(20, false, 1, |s| Abs([0, 8, 4][s % 3])),
        (24, "bphs") => Rule::Parts(24, false, 1, |s| if s % 2 == 0 { Abs(4) } else { Abs(3) }),
        (27, "bphs") => Rule::Parts(27, true, 1, |_| Rel(0)),
        (30, "bphs") => Rule::Lords([("mars", 5), ("saturn", 5), ("jupiter", 8), ("mercury", 7), ("venus", 5)], 5), // 6.27-28
        (40, "bphs") => Rule::Parts(40, false, 1, |s| if s % 2 == 0 { Abs(0) } else { Abs(6) }),
        (60, "from_aries") => Rule::Parts(60, false, 1, |_| Abs(0)),
        _ => return None,
    })
}

/// Varga of a sidereal longitude. Err for an unknown varga or scheme.
pub fn varga(lon: f64, n: u32, scheme: &str) -> Result<Varga, String> {
    let r = rule(n, scheme).ok_or_else(|| format!("no varga D{n} scheme {scheme}"))?;
    let (p, q) = exact360(lon);
    let s = (p / (30 * q)) as usize;
    let d = p - 30 * s as u128 * q; // degrees in the sign, times q
    match r {
        Rule::Lords(t, len) => {
            let mut t = t[..len].to_vec();
            if s % 2 == 1 {
                t.reverse();
            } // even sign: order (and spans) reversed
            let mut acc = 0;
            for (i, (lord, span)) in t.into_iter().enumerate() {
                acc += span * q;
                if d < acc {
                    return Ok(Varga { sign: None, lord, part: i as u32 });
                }
            }
            unreachable!("lord spans cover 30 deg")
        }
        Rule::Parts(parts, continuous, step, start) => {
            let part = (d * parts / (30 * q)) as usize;
            let sign = if continuous {
                (parts as usize * s + part) % 12
            } else {
                let base = match start(s) {
                    Start::Rel(k) => s + k,
                    Start::Abs(k) => k,
                };
                (base + step as usize * part) % 12
            };
            Ok(Varga { sign: Some(sign as u8), lord: SIGN_LORDS[sign], part: part as u32 })
        }
    }
}

/// Natural relationship (core.yaml = BPHS 3.55): 1 friend, 0 neutral, -1 enemy.
pub fn natural(planet: &str, other: &str) -> i8 {
    let (f, e): (&[&str], &[&str]) = match planet {
        "sun" => (&["moon", "mars", "jupiter"], &["venus", "saturn"]),
        "moon" => (&["sun", "mercury"], &[]),
        "mars" => (&["sun", "moon", "jupiter"], &["mercury"]),
        "mercury" => (&["sun", "venus"], &["moon"]),
        "jupiter" => (&["sun", "moon", "mars"], &["mercury", "venus"]),
        "venus" => (&["mercury", "saturn"], &["sun", "moon"]),
        "saturn" => (&["mercury", "venus"], &["sun", "moon", "mars"]),
        _ => panic!("no natural relationship for {planet}"),
    };
    if f.contains(&other) {
        1
    } else if e.contains(&other) {
        -1
    } else {
        0
    }
}

pub(crate) fn sign_exact(lon: f64) -> usize {
    let (p, q) = exact360(lon);
    (p / (30 * q)) as usize
}

/// Longitudes of the seven planets, in SEVEN order.
pub type Lons = [f64; 7];

pub(crate) fn idx(p: &str) -> usize {
    SEVEN.iter().position(|&x| x == p).unwrap_or_else(|| panic!("not one of the seven: {p}"))
}

/// BPHS 3.56: the other in the 2nd, 3rd, 4th, 10th, 11th or 12th sign from this one.
pub fn temporary_friend(planet: &str, other: &str, lons: &Lons) -> bool {
    let h = (sign_exact(lons[idx(other)]) + 12 - sign_exact(lons[idx(planet)])) % 12 + 1;
    matches!(h, 2 | 3 | 4 | 10 | 11 | 12)
}

/// own | great_friend | friend | neutral | enemy | great_enemy (BPHS 3.57-58).
pub fn relationship(planet: &str, lord: &str, lons: &Lons) -> &'static str {
    if planet == lord {
        return "own";
    }
    let t = if temporary_friend(planet, lord, lons) { 1 } else { -1 };
    ["great_enemy", "enemy", "neutral", "friend", "great_friend"][(natural(planet, lord) + t + 2) as usize]
}

/// Vimshopaka bala 0-20 (BPHS 7.17-27), exact: returned as f64 of the exact fraction.
/// `schemes`: varga number -> non-default scheme, e.g. (60, "from_aries").
pub fn vimshopaka(planet: &str, lons: &Lons, scheme: &str, schemes: &[(u32, &str)]) -> Result<f64, String> {
    // weights x 2 (vargas.yaml vimshopaka.schemes, BPHS 7.17-25)
    let w: &[(u32, u32)] = match scheme {
        "shadvarga" => &[(1, 12), (2, 4), (3, 8), (9, 10), (12, 4), (30, 2)],
        "dasavarga" => &[(1, 6), (2, 3), (3, 3), (7, 3), (9, 3), (10, 3), (12, 3), (16, 3), (30, 3), (60, 10)],
        "shodasavarga" => &[
            (1, 7),
            (2, 2),
            (3, 2),
            (4, 1),
            (7, 1),
            (9, 6),
            (10, 1),
            (12, 1),
            (16, 4),
            (20, 1),
            (24, 1),
            (27, 1),
            (30, 2),
            (40, 1),
            (45, 1),
            (60, 8),
        ],
        _ => return Err(format!("unknown vimshopaka scheme {scheme}")),
    };
    let mut total = 0u32; // in 1/40
    for &(n, w2) in w {
        let sch = schemes.iter().find(|x| x.0 == n).map_or("bphs", |x| x.1);
        let lord = varga(lons[idx(planet)], n, sch)?.lord;
        let pts = match relationship(planet, lord, lons) {
            "own" => 20,
            "great_friend" => 18,
            "friend" => 15,
            "neutral" => 10,
            "enemy" => 7,
            _ => 5,
        };
        total += w2 * pts;
    }
    Ok(total as f64 / 40.0)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn boundaries() {
        assert_eq!(varga(15.0 - 1.0 / 3600.0, 2, "bphs").unwrap().lord, "sun");
        assert_eq!(varga(15.0, 2, "bphs").unwrap().lord, "moon");
        assert_eq!(varga(30.0 / 7.0, 7, "bphs").unwrap().sign, Some(1)); // snapped onto 30/7
        assert_eq!(varga(42.0, 30, "bphs").unwrap().lord, "jupiter"); // taurus 12: even sign reversed
    }
}
