//! Bridge API for the KP view. KP uses Placidus always; the ayanamsa is KP New (default),
//! KP Old or Lahiri, the node mean (default) or true. Plain structs; all astrology lives in engine_rs (kp.rs, kp_events.rs). Planets and events are engine ids.
use engine_rs::{self as core, dasha, kp, kp_events as ev, Ayanamsa};

/// The chart to judge: natal (`horary` = 0) or KP horary (number 1-249, cusps from the number, planets at `jd_ut`).
pub struct KpInput {
    pub jd_ut: f64,
    pub lat: f64,
    pub lon: f64,
    pub horary: u16,
    /// Node agency: "ksk", "all" or "sign".
    pub node_rule: String,
    /// Conjunction and aspect: "sign" (Hindu sign aspects) or "orb" (8° orb, 60/90/120/180).
    pub aspect_mode: String,
    /// Include KSK's level 5 (conjoined or aspecting).
    pub level5: bool,
    /// "kp_new" (default), "kp_old" or "lahiri" (the KP variants with a published formula, and Lahiri).
    pub ayanamsa: String,
    pub true_node: bool,
}

pub struct KpPoint {
    /// Planet id, or the cusp number as text.
    pub name: String,
    /// Placidus house the point is in (a cusp: its own number).
    pub house: u8,
    pub lon: f64,
    pub sign: u8,
    pub nakshatra: String,
    pub pada: u8,
    pub retro: bool,
    pub sign_lord: String,
    pub star_lord: String,
    pub sub_lord: String,
    pub subsub_lord: String,
}

pub struct KpChart {
    pub ayanamsa: f64,
    pub cusps: Vec<KpPoint>,
    pub planets: Vec<KpPoint>,
}

pub struct KpHouseSignificators {
    pub house: u8,
    pub levels: Vec<Vec<String>>,
}

pub struct KpPlanetHouses {
    pub planet: String,
    pub houses: Vec<u8>,
}

pub struct KpSignificators {
    /// Houses 1-12; levels 1-4 (5 with level5), strongest first (KSK Reader III p. 182).
    pub houses: Vec<KpHouseSignificators>,
    /// Houses each planet signifies (via itself and its star lord; Reader III pp. 144-146).
    pub planets: Vec<KpPlanetHouses>,
    pub rahu_agents: Vec<String>,
    pub ketu_agents: Vec<String>,
    /// Planets with no planet in their star.
    pub strong_without_tenants: Vec<String>,
}

/// One ruling-planet component: role is "asc_sign", "asc_star", "moon_star", "moon_sign" or "day".
pub struct KpRpPart {
    pub role: String,
    pub planet: String,
}

/// A rejected ruling planet: retrograde itself, or in the star of `star_of` (retrograde).
pub struct KpRejected {
    pub planet: String,
    pub retrograde: bool,
    pub star_of: Option<String>,
}

pub struct KpRulingPlanets {
    pub parts: Vec<KpRpPart>,
    pub ruling: Vec<String>,
    pub rejected: Vec<KpRejected>,
}

pub struct KpEventInfo {
    pub id: String,
    /// Not in KSK's Reader III: secondary authors only, to confirm.
    pub secondary: bool,
    /// "ksk" first when KSK defines the event, then secondary authors.
    pub authors: Vec<String>,
    /// Death, self-harm, abortion, violence and the like (kp_events::SENSITIVE): hidden unless the user asks.
    pub sensitive: bool,
}

/// Where a house group comes from: book (with author) and page reference.
pub struct KpCitation {
    pub role: String,
    pub book: String,
    pub refs: String,
    pub secondary: bool,
}

pub struct KpPromise {
    /// "yes", "qualified", "no" or "unknown" (the author defines no cusp or houses for this event).
    pub verdict: String,
    pub cusp: Option<u8>,
    pub sub_lord: Option<String>,
    pub sub_lord_star: Option<String>,
    /// Sub lord retrograde / in the star of a retrograde planet (nodes excluded): decides in horary, noted in natal.
    pub sub_lord_retro: bool,
    pub star_lord_retro: bool,
    /// KSK also wants a link to this planet (not tested by the engine).
    pub needs_planet: Option<String>,
    pub signifies: Vec<u8>,
    pub support: Vec<u8>,
    pub negate: Vec<u8>,
    pub need: String,
    pub support_hits: Vec<u8>,
    pub negate_hits: Vec<u8>,
    pub citations: Vec<KpCitation>,
}

pub struct KpPeriod {
    pub lords: Vec<String>,
    pub start_jd: f64,
    pub end_jd: f64,
    pub start: String,
    pub end: String,
    pub rp_hits: u32,
}

pub struct KpTiming {
    pub significators: Vec<String>,
    pub ruling: Vec<String>,
    pub periods: Vec<KpPeriod>,
}

fn s(v: &[&str]) -> Vec<String> {
    v.iter().map(|x| x.to_string()).collect()
}

fn date(jd: f64) -> String {
    let (y, m, d, _) = core::revjul(jd);
    format!("{y:04}-{m:02}-{d:02}")
}

fn place(lat: f64, lon: f64) -> Result<(), String> {
    if (-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon) {
        Ok(())
    } else {
        Err("latitude must be -90..90 and longitude -180..180".into())
    }
}

fn aya(s: &str) -> Result<Ayanamsa, String> {
    match s {
        "kp_old" => Ok(Ayanamsa::KpOld),
        "lahiri" => Ok(Ayanamsa::Lahiri),
        "kp_new" | "" => Ok(Ayanamsa::KpNew),
        _ => Err("KP ayanamsa must be kp_new, kp_old or lahiri".into()),
    }
}

fn chart(i: &KpInput) -> Result<core::Chart, String> {
    place(i.lat, i.lon)?;
    let a = aya(&i.ayanamsa)?;
    if i.horary == 0 {
        core::chart_node(i.jd_ut, i.lat, i.lon, a, i.true_node)
    } else {
        kp::horary_chart(i.horary as usize, i.jd_ut, i.lat, i.lon, a, i.true_node)
    }
}

fn point(name: String, house: u8, lon: f64, retro: bool, l: &core::Lords) -> KpPoint {
    KpPoint {
        name,
        house,
        lon,
        sign: l.sign,
        nakshatra: core::NAKSHATRAS[l.nakshatra as usize].into(),
        pada: l.pada,
        retro,
        sign_lord: l.sign_lord.into(),
        star_lord: l.star_lord.into(),
        sub_lord: l.sub_lord.into(),
        subsub_lord: l.subsub_lord.into(),
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn kp_chart(input: KpInput) -> Result<KpChart, String> {
    let c = chart(&input)?;
    Ok(KpChart {
        ayanamsa: c.ayanamsa,
        cusps: c.cusps.iter().map(|x| point(x.house.to_string(), x.house, x.lon, false, &x.lords)).collect(),
        planets: c
            .planets
            .iter()
            .map(|b| point(b.name.into(), kp::house_of(&c, b.lon), b.lon, b.retro, &b.lords))
            .collect(),
    })
}

#[flutter_rust_bridge::frb(sync)]
pub fn kp_significators(input: KpInput) -> Result<KpSignificators, String> {
    let c = chart(&input)?;
    let (nr, m) = (input.node_rule.as_str(), input.aspect_mode.as_str());
    Ok(KpSignificators {
        houses: (1..=12)
            .map(|h| {
                Ok(KpHouseSignificators {
                    house: h,
                    levels: kp::significators(&c, h, input.level5, nr, m)?.iter().map(|l| s(l)).collect(),
                })
            })
            .collect::<Result<_, String>>()?,
        planets: core::PLANETS
            .iter()
            .map(|p| Ok(KpPlanetHouses { planet: p.to_string(), houses: kp::signified_houses(&c, p, nr, m)? }))
            .collect::<Result<_, String>>()?,
        rahu_agents: s(&kp::node_agents(&c, "rahu", nr, m)?),
        ketu_agents: s(&kp::node_agents(&c, "ketu", nr, m)?),
        strong_without_tenants: s(&kp::strong_without_tenants(&c)),
    })
}

#[allow(clippy::too_many_arguments)]
fn rps(
    jd: f64, lat: f64, lon: f64, order: &str, mode: &str, sunrise: &str, ayanamsa: &str, true_node: bool,
) -> Result<(core::Chart, Vec<&'static str>, Vec<&'static str>), String> {
    place(lat, lon)?;
    let c = core::chart_node(jd, lat, lon, aya(ayanamsa)?, true_node)?;
    let (r, j) = kp::ruling_planets(&c, order, mode, sunrise)?;
    Ok((c, r, j))
}

/// Ruling planets at a moment and place (order "ksk" or "popular"; sunrise "crc", "hindu" or "astronomical";
/// ayanamsa and node as KpInput).
#[allow(clippy::too_many_arguments)]
#[flutter_rust_bridge::frb(sync)]
pub fn kp_ruling_planets(
    jd_ut: f64, lat: f64, lon: f64, order: String, aspect_mode: String, sunrise: String, ayanamsa: String,
    true_node: bool,
) -> Result<KpRulingPlanets, String> {
    let (c, ruling, rejected) = rps(jd_ut, lat, lon, &order, &aspect_mode, &sunrise, &ayanamsa, true_node)?;
    let body = |p: &str| c.planets.iter().find(|b| b.name == p).unwrap();
    let (asc, moon) = (&c.cusps[0].lords, &body("moon").lords);
    let day = kp::day_lord(jd_ut, lat, lon, &sunrise)?;
    let mut parts = vec![
        ("asc_sign", asc.sign_lord),
        ("asc_star", asc.star_lord),
        ("moon_star", moon.star_lord),
        ("moon_sign", moon.sign_lord),
        ("day", day),
    ];
    if order == "popular" {
        parts.swap(0, 1);
    }
    Ok(KpRulingPlanets {
        parts: parts.into_iter().map(|(r, p)| KpRpPart { role: r.into(), planet: p.into() }).collect(),
        ruling: s(&ruling),
        rejected: rejected
            .iter()
            .map(|p| {
                let retro = !p.starts_with("rahu") && !p.starts_with("ketu") && body(p).retro;
                KpRejected {
                    planet: p.to_string(),
                    retrograde: retro,
                    star_of: (!retro).then(|| body(p).lords.star_lord.to_string()),
                }
            })
            .collect(),
    })
}

#[flutter_rust_bridge::frb(sync)]
pub fn kp_events() -> Vec<KpEventInfo> {
    ev::EVENTS
        .iter()
        .map(|e| KpEventInfo {
            id: e.name.into(),
            secondary: e.secondary,
            sensitive: ev::SENSITIVE.contains(&e.name),
            authors: (!e.secondary)
                .then_some("ksk")
                .into_iter()
                .chain(e.options.iter().map(|o| o.author))
                .map(String::from)
                .collect(),
        })
        .collect()
}

fn book(author: &str) -> String {
    ev::BOOKS[ev::AUTHORS.iter().position(|a| *a == author).unwrap()].into()
}

/// Promise by the cuspal sub-lord rule, with the houses and where they come from. need: None = the rule's own.
#[flutter_rust_bridge::frb(sync)]
pub fn kp_promise(input: KpInput, event: String, author: String, need: Option<String>) -> Result<KpPromise, String> {
    let c = chart(&input)?;
    let r = kp::event_rule(&c, &event, &author)?;
    let p = kp::promise(&c, &event, input.horary != 0, &input.node_rule, &input.aspect_mode, need.as_deref(), &author)?;
    let e = ev::EVENTS.iter().find(|e| e.name == event).unwrap();
    let citations = if author == "ksk" {
        [("support", e.support), ("negate", e.negate)]
            .into_iter()
            .filter_map(|(role, g)| {
                let g = ev::GROUPS.iter().find(|x| Some(x.0) == g)?;
                Some(KpCitation { role: role.into(), book: book("ksk"), refs: g.2.into(), secondary: false })
            })
            .collect()
    } else {
        e.options
            .iter()
            .filter(|o| o.author == author)
            .map(|o| KpCitation { role: "rule".into(), book: book(&author), refs: o.refs.into(), secondary: true })
            .collect()
    };
    let retro = |p: Option<&str>| {
        p.is_some_and(|p| p != "rahu" && p != "ketu" && c.planets.iter().any(|b| b.name == p && b.retro))
    };
    let star = p.sub_lord.map(|sl| c.planets.iter().find(|b| b.name == sl).unwrap().lords.star_lord);
    let hits = |hs: &[u8]| hs.iter().copied().filter(|h| p.signifies.contains(h)).collect();
    Ok(KpPromise {
        verdict: p.verdict.into(),
        cusp: r.cusp,
        sub_lord: p.sub_lord.map(String::from),
        sub_lord_star: star.map(String::from),
        sub_lord_retro: retro(p.sub_lord),
        star_lord_retro: retro(star),
        needs_planet: e.needs_planet.filter(|_| author == "ksk").map(String::from),
        support_hits: hits(&r.support),
        negate_hits: hits(&r.negate),
        signifies: p.signifies,
        support: r.support,
        negate: r.negate,
        need: need.unwrap_or(r.need.into()),
        citations,
    })
}

/// Dasa-bhukti-antara periods between from_jd and to_jd whose lords all signify the event, ranked by hits with
/// the ruling planets at rp_jd (same place; none when rp_jd is None).
#[allow(clippy::too_many_arguments)]
#[flutter_rust_bridge::frb(sync)]
pub fn kp_timing(
    input: KpInput, event: String, author: String, from_jd: f64, to_jd: f64, rp_jd: Option<f64>, rp_order: String,
    sunrise: String,
) -> Result<KpTiming, String> {
    let c = chart(&input)?;
    let ruling = match rp_jd {
        Some(j) => {
            rps(j, input.lat, input.lon, &rp_order, &input.aspect_mode, &sunrise, &input.ayanamsa, input.true_node)?.1
        }
        None => vec![],
    };
    let (sig, w) = kp::timing(
        &c,
        &event,
        from_jd,
        to_jd,
        3,
        &ruling,
        None,
        &dasha::Year::parse("saura")?,
        &author,
        input.level5,
        &input.node_rule,
        &input.aspect_mode,
    )?;
    Ok(KpTiming {
        significators: s(&sig),
        ruling: s(&ruling),
        periods: w
            .iter()
            .map(|x| KpPeriod {
                lords: s(&x.lords),
                start_jd: x.start_jd,
                end_jd: x.end_jd,
                start: date(x.start_jd),
                end: date(x.end_jd),
                rp_hits: x.rp_hits as u32,
            })
            .collect(),
    })
}

/// A row of the KP ephemeris: `body` ("lagna" or a planet id) enters a new division at `jd_ut`; `level` 0 sign,
/// 1 star, 2 sub, 3 sub-sub (the coarsest that changes); lords and longitude of the division entered.
pub struct KpChange {
    pub body: String,
    pub jd_ut: f64,
    pub level: u8,
    pub lon: f64,
    pub sign: u8,
    pub nakshatra: String,
    pub retro: bool,
    pub sign_lord: String,
    pub star_lord: String,
    pub sub_lord: String,
    pub subsub_lord: String,
}

/// KP ephemeris between from_jd and to_jd (at most 366 days) at a place (the lagna needs it): when the lagna, the
/// Moon and `planets` enter a new sign, star or sub, and with `subsub` the lagna's and Moon's sub-subs too.
#[allow(clippy::too_many_arguments)]
#[flutter_rust_bridge::frb(sync)]
pub fn kp_ephemeris(
    from_jd: f64, to_jd: f64, lat: f64, lon: f64, ayanamsa: String, true_node: bool, lagna: bool, planets: Vec<String>,
    subsub: bool,
) -> Result<Vec<KpChange>, String> {
    place(lat, lon)?;
    let fine = if subsub { 3 } else { 2 };
    let mut bodies: Vec<(&str, u8)> = if lagna { vec![("lagna", fine)] } else { vec![] };
    bodies.extend(planets.iter().map(|p| (p.as_str(), if p == "moon" { fine } else { 2 })));
    Ok(kp::changes(from_jd, to_jd, lat, lon, aya(&ayanamsa)?, true_node, &bodies)?
        .into_iter()
        .map(|c| KpChange {
            body: c.body.into(),
            jd_ut: c.jd,
            level: c.level,
            lon: c.lon,
            sign: c.lords.sign,
            nakshatra: core::NAKSHATRAS[c.lords.nakshatra as usize].into(),
            retro: c.retro,
            sign_lord: c.lords.sign_lord.into(),
            star_lord: c.lords.star_lord.into(),
            sub_lord: c.lords.sub_lord.into(),
            subsub_lord: c.lords.subsub_lord.into(),
        })
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn input(ayanamsa: &str, true_node: bool) -> KpInput {
        KpInput {
            jd_ut: 2451545.0,
            lat: 13.0,
            lon: 77.58,
            horary: 0,
            node_rule: "ksk".into(),
            aspect_mode: "sign".into(),
            level5: false,
            ayanamsa: ayanamsa.into(),
            true_node,
        }
    }

    #[test]
    fn kp_new_mean_is_the_old_default() {
        let c = kp_chart(input("kp_new", false)).unwrap();
        let d = core::chart(2451545.0, 13.0, 77.58, Ayanamsa::KpNew).unwrap();
        assert_eq!(c.ayanamsa, d.ayanamsa);
        for (a, b) in c.cusps.iter().zip(&d.cusps) {
            assert_eq!((a.lon, &a.subsub_lord[..]), (b.lon, b.lords.subsub_lord));
        }
        for (a, b) in c.planets.iter().zip(&d.planets) {
            assert_eq!((a.lon, &a.sub_lord[..]), (b.lon, b.lords.sub_lord));
        }
        let l = kp_chart(input("lahiri", false)).unwrap();
        assert!((l.ayanamsa - core::ayanamsa(2451545.0, Ayanamsa::Lahiri)).abs() < 1e-12);
        assert!(kp_chart(input("raman", false)).is_err()); // not a KP choice
        let t = kp_chart(input("kp_new", true)).unwrap();
        assert_ne!(t.planets[7].lon, c.planets[7].lon); // true Rahu
    }

    #[test]
    fn ephemeris_rows() {
        let r =
            kp_ephemeris(2451545.0, 2451546.0, 13.0, 77.58, "kp_new".into(), false, true, vec!["moon".into()], false)
                .unwrap();
        assert!(r.iter().any(|c| c.body == "lagna") && r.iter().any(|c| c.body == "moon"));
        assert!(r.windows(2).all(|w| w[0].jd_ut <= w[1].jd_ut));
        assert!(r.iter().all(|c| c.level <= 2));
    }
}
