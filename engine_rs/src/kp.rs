//! KP layer beyond chart/lords (in lib.rs): conjunction and aspect, node agency,
//! significator levels, signified houses, ruling planets, event promise and timing (author options), horary cusps.
//! Planets are named as in PLANETS; a planet's sign/star/sub "lord" fields are planet names.
//! Source refs: R3 = KSK Reader III, AS5/AS6 secondary. Results only, no reason trails
//! (shortcut: add trails with refs when the app shows them).

use crate::kp_events::{Event, AUTHORS, EVENTS, GROUPS, H};
use crate::*;

const NODES: [&str; 2] = ["rahu", "ketu"];
const DAY_LORDS: [&str; 7] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"]; // Sunday = 0

fn body<'a>(c: &'a Chart, p: &str) -> &'a Body {
    c.planets.iter().find(|b| b.name == p).unwrap_or_else(|| panic!("no planet {p}"))
}
fn is_node(p: &str) -> bool {
    NODES.contains(&p)
}
fn sign(lon: f64) -> i64 {
    pyfloordiv(lon, 30.0) as i64
}

/// Placidus house (1-12) containing a longitude, cusp to cusp.
pub fn house_of(c: &Chart, lon: f64) -> u8 {
    for i in 0..12 {
        let (a, b) = (c.cusps[i].lon, c.cusps[(i + 1) % 12].lon);
        if pymod(lon - a, 360.0) < pymod(b - a, 360.0) {
            return i as u8 + 1;
        }
    }
    panic!("cusps do not cover the circle")
}

pub const ORB: f64 = 8.0;

/// Same sign (mode "sign", default) or within `orb` degrees (any other mode).
pub fn conjoined(c: &Chart, a: &str, b: &str, mode: &str, orb: f64) -> bool {
    let (la, lb) = (body(c, a).lon, body(c, b).lon);
    if mode == "sign" {
        return sign(la) == sign(lb);
    }
    (pymod(la - lb + 180.0, 360.0) - 180.0).abs() <= orb
}

/// Does a aspect b? Sign mode: Hindu aspects (Mars 4/7/8, Jupiter 5/7/9, Saturn 3/7/10, others 7);
/// degree mode: 60/90/120/180 within orb. Nodes cast no aspect (an assumption: the sources are silent).
pub fn aspects(c: &Chart, a: &str, b: &str, mode: &str, orb: f64) -> bool {
    if is_node(a) || a == b {
        return false;
    }
    let (la, lb) = (body(c, a).lon, body(c, b).lon);
    if mode == "sign" {
        let h = (sign(lb) - sign(la)).rem_euclid(12) + 1;
        return match a {
            "mars" => [4, 7, 8].contains(&h),
            "jupiter" => [5, 7, 9].contains(&h),
            "saturn" => [3, 7, 10].contains(&h),
            _ => h == 7,
        };
    }
    let d = (pymod(la - lb + 180.0, 360.0) - 180.0).abs();
    [60.0, 90.0, 120.0, 180.0].iter().any(|x| (d - x).abs() <= orb)
}

fn dedup(v: impl IntoIterator<Item = &'static str>) -> Vec<&'static str> {
    let mut out = vec![];
    for p in v {
        if !out.contains(&p) {
            out.push(p);
        }
    }
    out
}

/// Planets whose results a node gives. rule "ksk" (R3 p.130), "all" (R3 ch.3) or "sign" (R3 p.163).
pub fn node_agents(c: &Chart, node: &str, rule: &str, mode: &str) -> Result<Vec<&'static str>, String> {
    let v = &body(c, node).lords;
    let seven = &PLANETS[..7];
    let conj: Vec<_> = seven.iter().copied().filter(|p| conjoined(c, node, p, mode, ORB)).collect();
    let asp: Vec<_> = seven.iter().copied().filter(|p| aspects(c, p, node, mode, ORB)).collect();
    let base: Vec<&'static str> = match rule {
        "ksk" => {
            if !conj.is_empty() {
                conj
            } else if !asp.is_empty() {
                asp
            } else {
                vec![v.star_lord, v.sign_lord]
            }
        }
        "all" => conj.into_iter().chain(asp).chain([v.star_lord, v.sign_lord]).collect(),
        "sign" => conj.into_iter().chain([v.sign_lord]).collect(),
        _ => return Err("rule must be one of ('ksk', 'all', 'sign')".into()),
    };
    Ok(dedup(base.into_iter().filter(|p| !is_node(p))))
}

/// KSK's significator levels 1-4 (and 5 if level5) of a house, strongest first (R3 p. 182).
pub fn significators(
    c: &Chart, house: u8, level5: bool, node_rule: &str, mode: &str,
) -> Result<Vec<Vec<&'static str>>, String> {
    let agents = [node_agents(c, "rahu", node_rule, mode)?, node_agents(c, "ketu", node_rule, mode)?];
    let with_nodes = |lst: Vec<&'static str>| {
        let mut out: Vec<&'static str> = vec![];
        for &p in &lst {
            for (k, n) in NODES.iter().enumerate() {
                if agents[k].contains(&p) && !lst.contains(n) && !out.contains(n) {
                    out.push(n);
                }
            }
            if !out.contains(&p) {
                out.push(p);
            }
        }
        out
    };
    let in_star_of =
        |t: &[&str]| with_nodes(c.planets.iter().filter(|b| t.contains(&b.lords.star_lord)).map(|b| b.name).collect());
    let l2 = with_nodes(c.planets.iter().filter(|b| house_of(c, b.lon) == house).map(|b| b.name).collect());
    let l4 = with_nodes(vec![c.cusps[house as usize - 1].lords.sign_lord]);
    let mut lv = vec![in_star_of(&l2), l2, in_star_of(&l4), l4];
    if level5 {
        let seen: Vec<&str> = lv.iter().flatten().copied().collect();
        lv.push(
            PLANETS
                .iter()
                .copied()
                .filter(|p| {
                    !seen.contains(p)
                        && !is_node(p)
                        && seen.iter().any(|q| q != p && (conjoined(c, p, q, mode, ORB) || aspects(c, p, q, mode, ORB)))
                })
                .collect(),
        );
    }
    Ok(lv)
}

/// Houses a planet signifies (R3 p. 144-146): those it and its star lord occupy or own; a node adds its agents'.
pub fn signified_houses(c: &Chart, planet: &str, node_rule: &str, mode: &str) -> Result<Vec<u8>, String> {
    fn own(c: &Chart, p: &str, depth: u8, rule: &str, mode: &str, h: &mut Vec<u8>) -> Result<(), String> {
        h.push(house_of(c, body(c, p).lon));
        h.extend(c.cusps.iter().filter(|x| x.lords.sign_lord == p).map(|x| x.house));
        if is_node(p) && depth == 0 {
            for q in node_agents(c, p, rule, mode)? {
                own(c, q, 1, rule, mode, h)?;
            }
        }
        Ok(())
    }
    let mut h = vec![];
    own(c, planet, 0, node_rule, mode, &mut h)?;
    own(c, body(c, planet).lords.star_lord, 0, node_rule, mode, &mut h)?;
    h.sort();
    h.dedup();
    Ok(h)
}

/// Planets with no planet in their star (R6 p.291, 299).
pub fn strong_without_tenants(c: &Chart) -> Vec<&'static str> {
    PLANETS.iter().copied().filter(|p| !c.planets.iter().any(|b| b.lords.star_lord == *p)).collect()
}

/// Lord of the weekday, sunrise to sunrise (R6 p.138); sunrise: a panchang convention (default "crc").
pub fn day_lord(jd: f64, lat: f64, lon: f64, sunrise: &str) -> Result<&'static str, String> {
    let _g = swe_lock();
    let (mut rise, _, mut nxt) = panchang::sun_events_locked(jd - 1.1, lat, lon, sunrise)?;
    while nxt <= jd {
        (rise, _, nxt) = panchang::sun_events_locked(rise + 0.01, lat, lon, sunrise)?;
    }
    Ok(DAY_LORDS[((rise + lon / 360.0 + 1.5).floor() as i64).rem_euclid(7) as usize])
}

/// KSK's ruling planets, strongest first, and the rejected ones (R3 p. 368; order "ksk" or "popular").
pub fn ruling_planets(
    c: &Chart, order: &str, mode: &str, sunrise: &str,
) -> Result<(Vec<&'static str>, Vec<&'static str>), String> {
    let (asc, moon) = (&c.cusps[0].lords, &body(c, "moon").lords);
    let day = day_lord(c.jd_ut, c.lat, c.lon, sunrise)?;
    let vals = match order {
        "ksk" => [asc.sign_lord, asc.star_lord, moon.star_lord, moon.sign_lord, day],
        "popular" => [asc.star_lord, asc.sign_lord, moon.star_lord, moon.sign_lord, day],
        _ => return Err(format!("unknown RP order {order}")),
    };
    let mut out = dedup(vals);
    for node in NODES {
        if !out.contains(&node)
            && (out.contains(&body(c, node).lords.sign_lord) || out.iter().any(|p| conjoined(c, node, p, mode, ORB)))
        {
            out.push(node);
        }
    }
    let retro = |p: &str| !is_node(p) && body(c, p).retro;
    let (rejected, ruling): (Vec<_>, Vec<_>) =
        out.into_iter().partition(|p| retro(p) || retro(body(c, p).lords.star_lord));
    Ok((ruling, rejected))
}

// --- event promise and timing ---------------------------------------------------------------------
fn group(name: &str) -> &'static [u8] {
    GROUPS.iter().find(|g| g.0 == name).expect("group").1
}

fn event(name: &str) -> Result<&'static Event, String> {
    EVENTS.iter().find(|e| e.name == name).ok_or_else(|| format!("unknown event {name}"))
}

#[derive(Clone, Debug, PartialEq)]
pub struct EventRule {
    pub cusp: Option<u8>,
    pub support: Vec<u8>,
    pub negate: Vec<u8>,
    pub need: &'static str,
    pub cusp_lords: bool,
}

/// Badhaka by lagna sign type (R3 p.162: movable 11, fixed 9, dual 7) and maraka (KSK's 2, 7, 12); sorted set.
fn resolve(c: &Chart, hs: &[H]) -> Vec<u8> {
    let mut out = vec![];
    for h in hs {
        match h {
            H::N(n) => out.push(*n),
            H::B => out.push([11, 9, 7][(sign(c.cusps[0].lon) % 3) as usize]),
            H::M => out.extend(group("maraka")),
        }
    }
    out.sort();
    out.dedup();
    out
}

/// The cusp, supporting and negating houses and need for an event; author: one of AUTHORS.
pub fn event_rule(c: &Chart, name: &str, author: &str) -> Result<EventRule, String> {
    if !AUTHORS.contains(&author) {
        return Err(format!("author must be one of {AUTHORS:?}"));
    }
    let e = event(name)?;
    let o = if author == "ksk" { None } else { e.options.iter().find(|o| o.author == author) };
    Ok(match o {
        None if e.secondary => {
            EventRule { cusp: None, support: vec![], negate: vec![], need: "any", cusp_lords: false }
        }
        None => EventRule {
            cusp: e.cusp,
            support: group(e.support.unwrap()).to_vec(),
            negate: e.negate.map_or(vec![], |g| group(g).to_vec()),
            need: "any",
            cusp_lords: e.cusp_lords,
        },
        Some(o) => EventRule {
            cusp: o.cusp.or(e.cusp),
            support: resolve(c, o.support),
            negate: resolve(c, o.negate),
            need: o.need,
            cusp_lords: false,
        },
    })
}

#[derive(Clone, Debug, PartialEq)]
pub struct Promise {
    pub verdict: &'static str,
    pub sub_lord: Option<&'static str>,
    pub signifies: Vec<u8>,
}

/// yes / qualified / no / unknown for an event by the cuspal sub-lord rule. need None: the rule's own.
/// Retrograde: in horary a retrograde sub lord denies and one in a retrograde planet's star qualifies.
pub fn promise(
    c: &Chart, name: &str, horary: bool, node_rule: &str, mode: &str, need: Option<&str>, author: &str,
) -> Result<Promise, String> {
    let r = event_rule(c, name, author)?;
    let Some(cusp) = r.cusp.filter(|_| !r.support.is_empty()) else {
        return Ok(Promise { verdict: "unknown", sub_lord: None, signifies: vec![] });
    };
    let need = need.unwrap_or(r.need);
    let sl = c.cusps[cusp as usize - 1].lords.sub_lord;
    let sig = signified_houses(c, sl, node_rule, mode)?;
    let good: Vec<u8> = r.support.iter().copied().filter(|h| sig.contains(h)).collect();
    let bad = r.negate.iter().any(|h| sig.contains(h));
    let ok = if need == "all" { r.support.iter().all(|h| good.contains(h)) } else { !good.is_empty() };
    let mut verdict = if !ok {
        "no"
    } else if bad {
        "qualified"
    } else {
        "yes"
    };
    if !is_node(sl) && body(c, sl).retro && horary {
        verdict = "no";
    }
    let star = body(c, sl).lords.star_lord;
    if !is_node(star) && body(c, star).retro && horary && verdict == "yes" {
        verdict = "qualified";
    }
    Ok(Promise { verdict, sub_lord: Some(sl), signifies: sig })
}

/// Planets for the event's periods: significators of its supporting houses, or for cusp_lords timing the cusp's
/// sign, star and sub lords and the sub lord's star lord (R3 p. 169).
pub fn event_significators(
    c: &Chart, name: &str, level5: bool, node_rule: &str, mode: &str, author: &str,
) -> Result<Vec<&'static str>, String> {
    let r = event_rule(c, name, author)?;
    if r.cusp_lords {
        let cu = &c.cusps[r.cusp.unwrap() as usize - 1].lords;
        return Ok(dedup([cu.sign_lord, cu.star_lord, cu.sub_lord, body(c, cu.sub_lord).lords.star_lord]));
    }
    let mut out = vec![];
    for h in r.support {
        for lst in significators(c, h, level5, node_rule, mode)? {
            for p in lst {
                if !out.contains(&p) {
                    out.push(p);
                }
            }
        }
    }
    Ok(out)
}

#[derive(Clone, Debug)]
pub struct Window {
    pub lords: Vec<&'static str>,
    pub start_jd: f64,
    pub end_jd: f64,
    pub rp_hits: usize,
}

/// Dasa periods between from_jd and to_jd whose lords at every level are significators ("conjoined periods",
/// R3 p.145, 149-150), sorted by ruling-planet hits when rps is given. Returns (sorted significators, windows).
#[allow(clippy::too_many_arguments)]
pub fn timing(
    c: &Chart, name: &str, from_jd: f64, to_jd: f64, levels: usize, rps: &[&str], birth_jd: Option<f64>,
    year: &dasha::Year, author: &str, level5: bool, node_rule: &str, mode: &str,
) -> Result<(Vec<&'static str>, Vec<Window>), String> {
    let mut sig = event_significators(c, name, level5, node_rule, mode, author)?;
    let tl = dasha::dasha_timeline(
        body(c, "moon").lon,
        birth_jd.unwrap_or(c.jd_ut),
        "vimshottari",
        levels,
        year,
        "longitude",
        SE_SIDM_LAHIRI,
    )?;
    fn walk(
        ns: &[dasha::Period], chain: &[&'static str], sig: &[&str], f: f64, t: f64, rps: &[&str], out: &mut Vec<Window>,
    ) {
        for n in ns {
            if n.end_jd <= f || n.start_jd >= t || !sig.contains(&n.lord) {
                continue;
            }
            let ch: Vec<_> = chain.iter().copied().chain([n.lord]).collect();
            if !n.sub.is_empty() {
                walk(&n.sub, &ch, sig, f, t, rps, out);
                continue;
            }
            let hits = dedup(ch.iter().copied()).iter().filter(|p| rps.contains(p)).count();
            out.push(Window { lords: ch, start_jd: n.start_jd, end_jd: n.end_jd, rp_hits: hits });
        }
    }
    let mut out = vec![];
    walk(&tl.periods, &[], &sig, from_jd, to_jd, rps, &mut out);
    if !rps.is_empty() {
        out.sort_by_key(|w| std::cmp::Reverse(w.rp_hits));
    } // stable sort: ties keep their order
    sig.sort();
    Ok((sig, out))
}

// --- horary -------------------------------------------------------------------------------------
/// Start of row `number` (1-249) of the 249 table, in units of 1/1080 deg (subs cut at sign boundaries).
fn row_start(number: usize) -> u32 {
    let mut k = 0;
    for n in 0..27u32 {
        let star = n as usize % 9;
        let mut start = n * 14400;
        for j in 0..9 {
            let end = start + YEARS[(star + j) % 9] * 120;
            let cut = (start / 32400 + 1) * 32400;
            for a in if start < cut && cut < end { vec![start, cut] } else { vec![start] } {
                k += 1;
                if k == number {
                    return a;
                }
            }
            start = end;
        }
    }
    panic!("horary number must be 1-249")
}

/// KP horary cusps (R6): the ascendant at the start of sub `number`, other Placidus cusps at latitude `lat`.
pub fn horary_cusps(number: usize, jd: f64, lat: f64, aya: Ayanamsa) -> Result<Vec<Cusp>, String> {
    if !(1..=249).contains(&number) {
        return Err("horary number must be 1-249".into());
    }
    let _g = swe_lock();
    let a = ayanamsa_locked(jd, aya);
    let target = row_start(number) as f64 / 1080.0;
    let nut = calc(jd, SE_ECL_NUT, 0)?;
    let (eps, shift) = (nut[0], nut[2] + a);
    let houses = |armc: f64| {
        let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
        unsafe {
            ffi::swe_houses_armc(armc, lat, eps, b'P' as std::os::raw::c_int, c.as_mut_ptr(), ascmc.as_mut_ptr())
        };
        (c, ascmc[0])
    };
    let err = |armc: f64| pymod(houses(armc).1 - shift - target + 180.0, 360.0) - 180.0;
    let mut best = 0;
    for x in (0..360).step_by(2) {
        if err(x as f64).abs() < err(best as f64).abs() {
            best = x;
        }
    }
    let (mut lo, mut hi) = (best as f64 - 2.0, best as f64 + 2.0);
    for _ in 0..60 {
        let mid = (lo + hi) / 2.0;
        if err(mid) < 0.0 {
            lo = mid
        } else {
            hi = mid
        }
    }
    let (c, _) = houses((lo + hi) / 2.0);
    Ok((1..=12)
        .map(|h| {
            let l = pymod(c[h] - shift, 360.0);
            Cusp { house: h as u8, lon: l, lords: lords(l) }
        })
        .collect())
}

/// Planets at the moment of judgment, cusps from the horary number (R3 p. 393, 396-397).
pub fn horary_chart(
    number: usize, jd: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool,
) -> Result<Chart, String> {
    let mut c = {
        let _g = swe_lock();
        chart_locked(jd, lat, lon, aya, true_node)?
    };
    c.cusps = horary_cusps(number, jd, lat, aya)?;
    Ok(c)
}

// --- KP ephemeris: when a body enters a new sign, star, sub or sub-sub -------------------------------------
// Pure positional work (Swiss Ephemeris and the 249 division above): no rule source needed.

/// A body entering a new division: `level` 0 sign, 1 star, 2 sub, 3 sub-sub (the coarsest that changes there);
/// `lon` the boundary; `lords` those of the division entered; `retro` when entered moving backwards.
#[derive(Clone, Debug)]
pub struct Change {
    pub body: &'static str,
    pub jd: f64,
    pub level: u8,
    pub lon: f64,
    pub lords: Lords,
    pub retro: bool,
}

const FULL: f64 = 360.0 * 1080.0;

/// Every division boundary up to `depth` as (position in 1/1080 deg, coarsest level changing there), sorted.
fn boundaries(depth: u8) -> Vec<(u32, u8)> {
    let mut m = std::collections::BTreeMap::new();
    for s in 0..12u32 {
        m.insert(s * 32400, 0u8);
    }
    for n in 0..27u32 {
        let star = n as usize % 9;
        let mut a = n * 14400;
        m.entry(a).or_insert(1);
        for j in 0..9 {
            let sub = (star + j) % 9;
            m.entry(a).or_insert(2);
            let mut b = a;
            for k in 0..9 {
                m.entry(b).or_insert(3);
                b += YEARS[sub] * YEARS[(sub + k) % 9];
            }
            a += YEARS[sub] * 120;
        }
    }
    m.into_iter().filter(|&(_, l)| l <= depth).collect()
}

/// Sidereal longitude of a planet id or "lagna" (the Placidus ascendant, as `chart` computes it), lock held.
fn lon_locked(body: &str, jd: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool) -> Result<f64, String> {
    let a = ayanamsa_locked(jd, aya);
    let flags = SEFLG_SPEED | SEFLG_NONUT;
    let l = match body {
        "lagna" => {
            let nut = calc(jd, SE_ECL_NUT, 0)?[2];
            let (mut c, mut ascmc) = ([0.0; 13], [0.0; 10]);
            unsafe {
                ffi::swe_houses_ex(jd, 0, lat, lon, b'P' as std::os::raw::c_int, c.as_mut_ptr(), ascmc.as_mut_ptr())
            };
            c[1] - (nut + a)
        }
        "rahu" | "ketu" => {
            calc(jd, if true_node { 11 } else { SE_MEAN_NODE }, flags)?[0] - a
                + if body == "ketu" { 180.0 } else { 0.0 }
        }
        p => {
            let i = PLANETS[..7].iter().position(|q| *q == p).ok_or_else(|| format!("unknown body {p}"))?;
            calc(jd, PLANET_IDS[i], flags)?[0] - a
        }
    };
    Ok(l.rem_euclid(360.0))
}

/// Times between from_jd and to_jd (at most 366 days) when each (body, depth) enters a new division up to depth
/// (0 sign .. 3 sub-sub), sorted by time. Sampled in steps short enough that the motion is one-way and under 180°
/// (lagna 10 min, Moon 1 h, others 12 h); each boundary crossed in a step is then found by bisection (~0.01 s).
/// shortcut: a planet turning back over the same boundary within one 12 h step is missed; add station search if seen.
pub fn changes(
    from_jd: f64, to_jd: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool, bodies: &[(&str, u8)],
) -> Result<Vec<Change>, String> {
    if !(to_jd > from_jd && to_jd - from_jd <= 366.0) {
        return Err("the range must be 0 to 366 days".into());
    }
    in_ephe_range(from_jd)?;
    in_ephe_range(to_jd)?;
    let _g = swe_lock();
    let mut out = vec![];
    for &(b, depth) in bodies {
        let name = *PLANETS.iter().chain(&["lagna"]).find(|p| **p == b).ok_or_else(|| format!("unknown body {b}"))?;
        let bounds = boundaries(depth);
        let step = match b {
            "lagna" => 1.0 / 144.0,
            "moon" => 1.0 / 24.0,
            _ => 0.5,
        };
        let f = |jd: f64| lon_locked(b, jd, lat, lon, aya, true_node);
        let (mut t0, mut l0) = (from_jd, f(from_jd)?);
        while t0 < to_jd {
            let t1 = (t0 + step).min(to_jd);
            let l1 = f(t1)?;
            let d = pymod(l1 - l0 + 180.0, 360.0) - 180.0; // signed motion in the step
            let (a, e) = (l0 * 1080.0, (l0 + d) * 1080.0); // in units, unwrapped
            let (lo, hi) = if d >= 0.0 { (a, e) } else { (e, a) };
            for w in [-FULL, 0.0, FULL] {
                for &(p, level) in &bounds {
                    let q = p as f64 + w;
                    if !(lo < q && q <= hi) {
                        continue;
                    }
                    let pd = p as f64 / 1080.0;
                    let (mut x, mut y) = (t0, t1);
                    while y - x > 1e-7 {
                        let m = (x + y) / 2.0;
                        let past = (pymod(f(m)? - pd + 180.0, 360.0) - 180.0) * d.signum() >= 0.0;
                        if past {
                            y = m
                        } else {
                            x = m
                        }
                    }
                    let l = if d >= 0.0 { lords(pd) } else { lords(pd - 0.5 / 1080.0) };
                    out.push(Change { body: name, jd: y, level, lon: pd, lords: l, retro: d < 0.0 });
                }
            }
            (t0, l0) = (t1, l1);
        }
    }
    out.sort_by(|a, b| a.jd.total_cmp(&b.jd));
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    const JD: f64 = 2451545.0; // 2000-01-01 12:00 UT, 13.0 N 77.58 E (the app's KP test chart)
    const LAT: f64 = 13.0;
    const LON: f64 = 77.58;

    #[test]
    fn sensitive_events_exist_and_no_child_gender() {
        assert!(crate::kp_events::SENSITIVE.iter().all(|s| event(s).is_ok()));
        assert!(event("child_gender").is_err());
    }

    /// Sub-sub lord by plain float arithmetic, independent of `lords`: the star, then its sub, then the sub's sub.
    fn subsub_float(lon: f64) -> &'static str {
        let nak = 40.0 / 3.0;
        let n = (lon / nak).floor() as usize;
        let mut off = lon - n as f64 * nak;
        let mut sub = n % 9;
        while off >= YEARS[sub] as f64 / 9.0 {
            off -= YEARS[sub] as f64 / 9.0;
            sub = (sub + 1) % 9;
        }
        let mut ss = sub;
        while off >= (YEARS[sub] * YEARS[ss]) as f64 / 1080.0 {
            off -= (YEARS[sub] * YEARS[ss]) as f64 / 1080.0;
            ss = (ss + 1) % 9;
        }
        ORDER[ss]
    }

    #[test]
    fn cusp_subsub_lords() {
        for jd in [JD, JD + 1234.567, JD - 9876.5] {
            let c = chart(jd, LAT, LON, Ayanamsa::KpNew).unwrap();
            for x in &c.cusps {
                assert_eq!(x.lords.subsub_lord, subsub_float(x.lon), "cusp {} at {}", x.house, x.lon);
            }
            let h = horary_chart(100, jd, LAT, LON, Ayanamsa::KpNew, false).unwrap();
            // horary cusp 1 sits on the start of its sub (float noise either side): the first sub-sub is the sub's own lord
            assert_eq!(h.cusps[0].lords.subsub_lord, h.cusps[0].lords.sub_lord);
            for x in &h.cusps[1..] {
                assert_eq!(x.lords.subsub_lord, subsub_float(x.lon), "horary cusp {}", x.house);
            }
        }
        // the app's test chart, cusp 1: Gemini 9°41'44", Me / Ra / Ju / Ve (kp_view_test)
        let l = &chart(JD, LAT, LON, Ayanamsa::KpNew).unwrap().cusps[0].lords;
        assert_eq!((l.sign_lord, l.star_lord, l.sub_lord, l.subsub_lord), ("mercury", "rahu", "jupiter", "venus"));
    }

    #[test]
    fn boundaries_count() {
        assert_eq!(boundaries(0).len(), 12);
        assert_eq!(boundaries(1).len(), 12 + 27 - 3); // three star starts are sign starts (0, 120, 240 deg)
        assert_eq!(boundaries(2).len(), 249); // R6: 243 subs, 6 split by a sign
        assert!(boundaries(3).len() > 243 * 9);
    }

    fn lon_at(b: &str, jd: f64) -> f64 {
        let _g = swe_lock();
        lon_locked(b, jd, LAT, LON, Ayanamsa::KpNew, false).unwrap()
    }

    #[test]
    fn ayanamsa_and_node_choice_keep_kp_new_mean() {
        let a = chart(JD, LAT, LON, Ayanamsa::KpNew).unwrap();
        let b = chart_node(JD, LAT, LON, Ayanamsa::KpNew, false).unwrap();
        assert_eq!(format!("{:?}", a.planets), format!("{:?}", b.planets));
        assert_eq!(format!("{:?}", a.cusps), format!("{:?}", b.cusps));
        let old = chart_node(JD, LAT, LON, Ayanamsa::KpOld, false).unwrap();
        assert!((a.ayanamsa - old.ayanamsa - 15.6 / 3600.0).abs() < 0.5 / 3600.0); // KP Old is ~15.6" below New
        let tn = chart_node(JD, LAT, LON, Ayanamsa::KpNew, true).unwrap();
        assert_ne!(body(&tn, "rahu").lon, body(&a, "rahu").lon);
        // the ephemeris reads the same longitudes as the chart
        assert_eq!(lon_at("lagna", JD), a.cusps[0].lon);
        assert_eq!(lon_at("moon", JD), body(&a, "moon").lon);
        assert_eq!(lon_at("ketu", JD), body(&a, "ketu").lon);
    }

    /// Changes found by sampling every `dt` days: (first sample after the change, coarsest level that changed).
    fn brute(b: &str, from: f64, to: f64, depth: u8, dt: f64) -> Vec<(f64, u8)> {
        let ix = |p: &str| ORDER.iter().position(|q| *q == p).unwrap() as u8;
        let key = |l: Lords| {
            [
                l.sign,
                l.nakshatra,
                if depth >= 2 { ix(l.sub_lord) } else { 0 },
                if depth >= 3 { ix(l.subsub_lord) } else { 0 },
            ]
        };
        let (mut out, mut prev, mut t) = (vec![], key(lords(lon_at(b, from))), from);
        while t < to {
            t += dt;
            let k = key(lords(lon_at(b, t)));
            if k != prev {
                out.push((t, (0..4).find(|&i| k[i] != prev[i]).unwrap() as u8));
            }
            prev = k;
        }
        out
    }

    #[test]
    fn ephemeris_boundaries_match_brute_force() {
        let s = 1.0 / 86400.0;
        for (b, depth, to, dt) in [
            ("moon", 3u8, 1.0, 20.0 * s),
            ("lagna", 2, 0.25, 2.0 * s),
            ("lagna", 3, 0.02, 0.5 * s),
            ("mercury", 2, 20.0, 600.0 * s),
            ("rahu", 1, 200.0, 3600.0 * s),
        ] {
            let got = changes(JD, JD + to, LAT, LON, Ayanamsa::KpNew, false, &[(b, depth)]).unwrap();
            let want = brute(b, JD, JD + to, depth, dt);
            assert!(!got.is_empty(), "{b}");
            assert_eq!(got.len(), want.len(), "{b} depth {depth}");
            for (g, (t, level)) in got.iter().zip(&want) {
                assert!(g.jd <= *t + 1e-9 && *t - g.jd < dt + 1e-6, "{b}: {} vs {t}", g.jd);
                assert_eq!(g.level, *level, "{b} at {}", g.jd);
                assert_eq!(g.lords, lords(lon_at(b, g.jd + 1e-6)), "{b} at {}", g.jd);
            }
            assert_eq!(got.iter().all(|c| c.retro), b == "rahu");
        }
    }

    #[test]
    fn ephemeris_range_checked() {
        assert!(changes(JD, JD + 400.0, LAT, LON, Ayanamsa::KpNew, false, &[("moon", 2)]).is_err());
        assert!(changes(JD, JD + 1.0, LAT, LON, Ayanamsa::KpNew, false, &[("pluto", 2)]).is_err());
    }
}
