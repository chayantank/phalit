//! Jaimini layer (chara karakas, rasi drishti, co-lords, arudha padas, upapada,
//! karakamsa, special lagnas, chara dasha). Verse refs from content/reference/jaimini.yaml (BPHS).
//! Chart: whole signs, 0 = Aries, degrees within the sign (the rules-engine shape).

use crate::*;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Pos {
    pub sign: usize,
    pub deg: f64,
}

/// Lagna and planets (any subset of PLANETS, in the caller's order).
#[derive(Clone, Debug)]
pub struct SChart {
    pub lagna: Pos,
    pub planets: Vec<(&'static str, Pos)>,
}

impl SChart {
    pub fn pos(&self, who: &str) -> Option<Pos> {
        if who == "lagna" {
            Some(self.lagna)
        } else {
            self.planets.iter().find(|x| x.0 == who).map(|x| x.1)
        }
    }
    pub fn sign_of(&self, who: &str) -> usize {
        self.pos(who).unwrap_or_else(|| panic!("{who} not in chart")).sign
    }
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
const ROLES7: [&str; 7] =
    ["atmakaraka", "amatyakaraka", "bhratrikaraka", "matrikaraka", "pitrikaraka", "jnatikaraka", "darakaraka"];
const ODD_PADA: [usize; 6] = [0, 1, 2, 6, 7, 8]; // BPHS 46.155-156 (jaimini.yaml chara_dasha.padas)
/// Exaltation signs of the seven (core.yaml).
const EXALT: [(&str, usize); 7] =
    [("sun", 0), ("moon", 1), ("mars", 9), ("mercury", 5), ("jupiter", 3), ("venus", 11), ("saturn", 6)];

/// Inclusive count from sign a to b.
pub fn fwd(a: usize, b: usize) -> usize {
    (b + 12 - a) % 12 + 1
}
/// The nth sign from s, s being the 1st.
pub fn nth(s: usize, n: usize) -> usize {
    (s + n - 1) % 12
}

/// {role: planets} (one planet, or several on a tie: the next role then goes unfilled), BPHS 32.1-17.
/// scheme "8" (default), "7" (putrakaraka = matrikaraka) or "7_rahu_on_tie" (32.1-2).
pub fn chara_karakas(c: &SChart, scheme: &str) -> Result<Vec<(&'static str, Vec<&'static str>)>, String> {
    let seven = &PLANETS[..7];
    let scheme = if scheme == "7_rahu_on_tie" {
        let mut whole: Vec<i64> = seven.iter().map(|p| c.pos(p).unwrap().deg as i64).collect();
        whole.sort();
        if whole.windows(2).any(|w| w[0] == w[1]) {
            "8"
        } else {
            "7"
        }
    } else {
        scheme
    };
    let (planets, roles): (&[&'static str], &[&str]) = match scheme {
        "8" => (&PLANETS[..8], &ROLES8),
        "7" => (seven, &ROLES7),
        _ => return Err(format!("unknown karaka scheme {scheme}")),
    };
    // 32.3-8: Rahu's degrees counted from the end of the sign; equal to the arc-second share a role
    let secs = |p: &str| {
        let d = c.pos(p).unwrap().deg;
        ((if p == "rahu" { 30.0 - d } else { d }) * 3600.0).round_ties_even() as i64
    };
    let mut order: Vec<&'static str> = planets.to_vec();
    order.sort_by_key(|p| -secs(p)); // stable
    let mut out: Vec<(&'static str, Vec<&'static str>)> = vec![];
    let mut rank = 0;
    for (i, &p) in order.iter().enumerate() {
        if i > 0 && secs(p) != secs(order[i - 1]) {
            rank = i;
        }
        match out.iter_mut().find(|x| x.0 == roles[rank]) {
            Some(x) => x.1.push(p),
            None => out.push((roles[rank], vec![p])),
        }
    }
    if scheme == "7" {
        if let Some(m) = out.iter().find(|x| x.0 == "matrikaraka").map(|x| x.1.clone()) {
            out.push(("putrakaraka", m));
        }
    }
    Ok(out)
}

/// Signs aspected by sign s (rasi drishti, BPHS 8.1-5).
pub fn rasi_aspects(s: usize) -> Vec<usize> {
    let kind = s % 3;
    if kind == 2 {
        return (0..12).filter(|x| x % 3 == 2 && *x != s).collect();
    }
    let adjacent = if kind == 0 { (s + 1) % 12 } else { (s + 11) % 12 };
    (0..12).filter(|x| x % 3 == 1 - kind && *x != adjacent).collect()
}

fn exalted(c: &SChart, p: &str) -> bool {
    EXALT.iter().any(|e| e.0 == p && e.1 == c.sign_of(p))
}
fn debilitated(c: &SChart, p: &str) -> bool {
    EXALT.iter().any(|e| e.0 == p && (e.1 + 6) % 12 == c.sign_of(p))
}

/// Lord of sign s; Scorpio (Mars/Ketu) and Aquarius (Saturn/Rahu) take the stronger co-lord, BPHS 46.158-166.
pub fn lord(c: &SChart, s: usize, count: fn(usize, usize) -> usize) -> &'static str {
    let (a, b) = match s {
        7 => ("mars", "ketu"),
        10 => ("saturn", "rahu"),
        _ => return SIGN_LORDS[s],
    };
    let (sa, sb) = (c.sign_of(a), c.sign_of(b));
    if sa == sb {
        return a;
    }
    if sa == s || sb == s {
        return if sa == s { b } else { a };
    } // 46.159
    let (ea, eb) = (exalted(c, a), exalted(c, b));
    if ea != eb {
        return if ea { a } else { b };
    } // 46.164
    let others = |x: &str, sx: usize| c.planets.iter().filter(|p| p.0 != x && p.1.sign == sx).count();
    let (na, nb) = (others(a, sa), others(b, sb));
    if na != nb {
        return if na > nb { a } else { b };
    } // 46.161-162
    if sa % 3 != sb % 3 {
        return if sa % 3 > sb % 3 { a } else { b };
    } // 46.163: dual > fixed > movable
    if count(s, sa) >= count(s, sb) {
        a
    } else {
        b
    } // 46.163: more years
}

/// Sign of the pada of house 1-12 (BPHS 29.1-5).
pub fn arudha(c: &SChart, house: usize) -> usize {
    let h = nth(c.lagna.sign, house);
    let ls = c.sign_of(lord(c, h, fwd));
    let pada = nth(ls, fwd(h, ls));
    if pada == h {
        nth(h, 10)
    } else if pada == nth(h, 7) {
        nth(h, 4)
    } else {
        pada
    }
}

/// Upapada (BPHS 30.1-6): rule "a12" (default) or "odd_even" (12th for an odd lagna, 2nd for an even one).
pub fn upapada(c: &SChart, rule: &str) -> usize {
    if rule == "odd_even" {
        arudha(c, if c.lagna.sign % 2 == 0 { 12 } else { 2 })
    } else {
        arudha(c, 12)
    }
}

/// BPHS 6.12 navamsa sign.
pub fn navamsa(sign: usize, deg: f64) -> usize {
    (sign * 9 + pyfloordiv(deg * 9.0, 30.0) as usize) % 12
}

pub fn karakamsa(c: &SChart, scheme: &str) -> Result<usize, String> {
    let ak = chara_karakas(c, scheme)?.into_iter().find(|x| x.0 == "atmakaraka").unwrap().1[0];
    let p = c.pos(ak).unwrap();
    Ok(navamsa(p.sign, p.deg))
}

/// Bhava, hora and ghatika lagnas (BPHS 5.1-8): Sun at sunrise + minutes x 1/4, 1/2, 5/4 deg.
pub fn special_lagnas_from(sun_at_sunrise: f64, minutes: f64) -> [f64; 3] {
    [0.25, 0.5, 1.25].map(|r| pymod(sun_at_sunrise + minutes * r, 360.0))
}

/// Special lagnas counted from the latest sunrise at or before jd; returns ([bhava, hora, ghatika], sunrise).
pub fn special_lagnas(jd: f64, lat: f64, lon: f64, aya: Ayanamsa, sunrise: &str) -> Result<([f64; 3], f64), String> {
    let _g = swe_lock();
    let (mut sr, _, mut nxt) = panchang::sun_events_locked(jd - 1.1, lat, lon, sunrise)?;
    while nxt <= jd {
        (sr, _, nxt) = panchang::sun_events_locked(sr + 0.01, lat, lon, sunrise)?;
    }
    let sun = calc(sr, SE_SUN, SEFLG_NONUT)?[0]; // mean equinox, as kp.chart
    Ok((special_lagnas_from(pymod(sun - ayanamsa_locked(sr, aya), 360.0), (jd - sr) * 1440.0), sr))
}

/// Count from s to t: forward from an odd-pada sign, backward from an even one (46.155-156).
fn pada_count(s: usize, t: usize) -> usize {
    if ODD_PADA.contains(&s) {
        fwd(s, t)
    } else {
        fwd(t, s)
    }
}

/// Years of sign s; count_rule "minus_one" (default, Mishra 47.13-15) or "inclusive" (46.155, 46.158).
pub fn chara_dasha_years(c: &SChart, s: usize, count_rule: &str) -> i64 {
    let lp = lord(c, s, pada_count);
    let n = pada_count(s, c.sign_of(lp)) as i64;
    let years = if n == 1 {
        12
    } else if count_rule == "minus_one" {
        n - 1
    } else {
        n
    };
    // shortcut: +/-1 can give 13 or 0 years; no source says to clamp
    years + exalted(c, lp) as i64 - debilitated(c, lp) as i64
}

/// [(sign, years)] from birth; cycles 2 adds 12 minus the first years (PVR). Direction by 46.167.
/// A sign with 13 years in the first cycle (own sign + exaltation) would get -1 in the second; the sources in the repo
/// give no rule for that, so the second cycle is left out then (12 periods, not 24) until a source settles it.
pub fn chara_dasha(c: &SChart, count_rule: &str, cycles: u8) -> Vec<(usize, i64)> {
    let lg = c.lagna.sign;
    let fwd_dir = ODD_PADA.contains(&nth(lg, 9));
    let first: Vec<(usize, i64)> = (0..12)
        .map(|i| {
            let s = if fwd_dir { (lg + i) % 12 } else { (lg + 12 * 12 - i) % 12 };
            (s, chara_dasha_years(c, s, count_rule))
        })
        .collect();
    let second: Vec<_> = if cycles == 2 && first.iter().all(|x| x.1 <= 12) {
        first.iter().map(|&(s, y)| (s, 12 - y)).collect()
    } else {
        vec![]
    };
    first.into_iter().chain(second).collect()
}

/// Sign tokens (arudha_1..12, arudha_lagna, upapada, karakamsa) for the rules engine.
pub fn points(c: &SChart, scheme: &str, upapada_rule: &str) -> Result<Vec<(String, usize)>, String> {
    let mut out: Vec<(String, usize)> = (1..=12).map(|n| (format!("arudha_{n}"), arudha(c, n))).collect();
    out.push(("arudha_lagna".into(), out[0].1));
    out.push(("upapada".into(), upapada(c, upapada_rule)));
    out.push(("karakamsa".into(), karakamsa(c, scheme)?));
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_thirteen_year_sign_drops_the_second_cycle() {
        // Mercury in Virgo (own sign, exalted) gives Virgo 13 years; 12 - 13 = -1 had no source
        let p = |sign| Pos { sign, deg: 10.0 };
        let mut c = SChart { lagna: p(0), planets: PLANETS.iter().map(|&n| (n, p(0))).collect() };
        c.planets.iter_mut().find(|x| x.0 == "mercury").unwrap().1 = p(5);
        let d = chara_dasha(&c, "minus_one", 2);
        assert_eq!(d.len(), 12);
        assert!(d.iter().any(|&(s, y)| s == 5 && y == 13));
        c.planets.iter_mut().find(|x| x.0 == "mercury").unwrap().1 = p(2);
        let d = chara_dasha(&c, "minus_one", 2);
        assert_eq!(d.len(), 24);
        assert!(d.iter().all(|x| x.1 >= 0));
    }
}
