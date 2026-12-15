//! Whole-output golden test: everything the engine computes for a fixed set of invented births, as `path = value`
//! lines in tests/fixtures/golden/<chart>.txt (floats to 5 decimals; compared within 2e-5 so platform float noise
//! cannot flap). After an intended change, bless: `UPDATE_GOLDEN=1 cargo test --test golden`, then review the diff.
use engine_rs::*;
use serde_json::{json, Value};
use std::fmt::Write;

/// An invented birth (no real person): wall-clock time at a zone, place, ayanamsa and node.
struct Birth {
    id: &'static str,
    local: (i64, i64, i64, i64, i64),
    tz: &'static str,
    lat: f64,
    lon: f64,
    aya: &'static str,
    true_node: bool,
}

const fn b(
    id: &'static str, local: (i64, i64, i64, i64, i64), tz: &'static str, lat: f64, lon: f64, aya: &'static str,
    true_node: bool,
) -> Birth {
    Birth { id, local, tz, lat, lon, aya, true_node }
}

/// Edge cases: both hemispheres, high latitude, DST zones, before sunrise, near boundaries, an old and a far-future
/// year, a Moon near 0 Aries, many retrograde planets, every ayanamsa and both nodes.
const BIRTHS: [Birth; 12] = [
    b("c01_north_india", (1987, 3, 14, 9, 20), "Asia/Kolkata", 28.61, 77.21, "lahiri", false),
    b("c02_sydney_dst", (1995, 1, 20, 14, 5), "Australia/Sydney", -33.87, 151.21, "lahiri", true),
    b("c03_arctic_midsummer", (1972, 6, 21, 3, 30), "Europe/Oslo", 69.65, 18.96, "lahiri", false),
    b("c04_new_york_dst", (2003, 7, 4, 22, 15), "America/New_York", 40.71, -74.01, "kp_new", false),
    b("c05_before_sunrise", (1999, 11, 5, 6, 10), "Asia/Kolkata", 19.08, 72.88, "lahiri", false),
    b("c06_year_1905", (1905, 8, 15, 12, 0), "Asia/Kolkata", 22.57, 88.36, "raman", false),
    b("c07_year_2350", (2350, 2, 10, 8, 0), "Asia/Kolkata", 26.91, 75.79, "lahiri", true),
    b("c08_moon_near_0_aries", (2001, 4, 23, 3, 5), "Asia/Kolkata", 12.97, 77.59, "lahiri", false),
    b("c09_lagna_boundary", (2010, 9, 9, 6, 37), "Asia/Kolkata", 17.39, 78.49, "kp_new", true),
    b("c10_retrogrades_london", (2020, 7, 1, 12, 0), "Europe/London", 51.51, -0.13, "kp_old", true),
    b("c11_buenos_aires", (1978, 9, 30, 23, 50), "America/Argentina/Buenos_Aires", -34.60, -58.38, "lahiri", true),
    b("c12_reykjavik_winter", (1990, 12, 21, 11, 0), "Atlantic/Reykjavik", 64.15, -21.94, "raman", false),
];

/// (groom, bride) by index into BIRTHS.
const PAIRS: [(usize, usize); 3] = [(0, 4), (3, 1), (9, 10)];

/// The moment transits, tara bala and the like are read at (the report tests' "now").
fn now() -> f64 {
    julday(2026, 12, 7, 0.0)
}

fn dir() -> std::path::PathBuf {
    std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/golden")
}

/// A section's value, or its error (an error is behaviour too).
fn sec(f: impl FnOnce() -> Result<Value, String>) -> Value {
    f().unwrap_or_else(|e| json!({ "error": e }))
}

fn lords_json(l: &Lords) -> Value {
    // [sign, nakshatra, pada, sign lord, star lord, sub lord, sub-sub lord]
    json!([l.sign, l.nakshatra, l.pada, l.sign_lord, l.star_lord, l.sub_lord, l.subsub_lord])
}

fn place(x: &Birth) -> atlas::Place {
    atlas::Place {
        id: 0,
        name: String::new(),
        admin1: None,
        admin2: None,
        country: None,
        lat: x.lat,
        lon: x.lon,
        elevation: None,
        population: 0,
        tz: x.tz.into(),
        matched: None,
        name_hi: None,
        admin1_hi: None,
    }
}

fn spans(v: &[dasha::Span]) -> Value {
    v.iter().map(|x| json!([x.key, x.years, x.start_jd, x.end_jd])).collect()
}

fn periods(ps: &[dasha::Period]) -> Value {
    ps.iter()
        .map(|p| match p.sub.is_empty() {
            true => json!([p.lord, p.years, p.start_jd, p.end_jd]),
            false => json!({"period": [p.lord, p.years, p.start_jd, p.end_jd], "sub": periods(&p.sub)}),
        })
        .collect()
}

fn schart(c: &Chart) -> jaimini::SChart {
    let pos = |l: f64| jaimini::Pos { sign: (l / 30.0) as usize % 12, deg: l.rem_euclid(30.0) };
    jaimini::SChart { lagna: pos(c.cusps[0].lon), planets: c.planets.iter().map(|b| (b.name, pos(b.lon))).collect() }
}

fn yaml_json(y: &yaml_rust2::Yaml) -> Value {
    use yaml_rust2::Yaml as Y;
    match y {
        Y::Real(s) => s.parse::<f64>().map_or(Value::Null, Value::from),
        Y::Integer(i) => Value::from(*i),
        Y::String(s) => Value::from(s.clone()),
        Y::Boolean(b) => Value::from(*b),
        Y::Array(a) => a.iter().map(yaml_json).collect(),
        Y::Hash(h) => Value::Object(
            h.iter().map(|(k, v)| (k.as_str().map_or_else(|| format!("{k:?}"), String::from), yaml_json(v))).collect(),
        ),
        _ => Value::Null,
    }
}

/// Every shipped yoga rule (content/yogas, the same files report_rs embeds).
fn yoga_rules() -> Vec<Value> {
    let d = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../content/yogas");
    let mut files: Vec<_> = std::fs::read_dir(d).unwrap().map(|e| e.unwrap().path()).collect();
    files.sort();
    files
        .iter()
        .flat_map(|f| {
            let docs = yaml_rust2::YamlLoader::load_from_str(&std::fs::read_to_string(f).unwrap()).unwrap();
            docs.iter().flat_map(|d| yaml_json(d).as_array().cloned().unwrap_or_default()).collect::<Vec<_>>()
        })
        .collect()
}

fn compute(x: &Birth, yogas: &[Value]) -> Value {
    let (y, mo, d, h, mi) = x.local;
    let t = atlas::to_ut(atlas::naive(y, mo, d, h, mi, 0), &place(x), None).unwrap();
    let jd = t.jd_ut.unwrap_or_else(|| panic!("{}: {} wall time; pick another", x.id, t.status));
    let tz = t.offset.unwrap() as f64 / 3600.0;
    let (lat, lon, node) = (x.lat, x.lon, x.true_node);
    let aya = Ayanamsa::parse(x.aya).unwrap();
    let sid = dasha::sid_mode_of(aya);
    let mut out = serde_json::Map::new();
    let mut put = |k: &str, v: Value| out.insert(k.into(), v);
    put(
        "input",
        json!({"local": [y, mo, d, h, mi], "tz": x.tz, "lat": lat, "lon": lon, "aya": x.aya, "true_node": node}),
    );
    put(
        "birth",
        json!({"jd_ut": jd, "offset_s": t.offset, "zone": t.zone_name, "rule": t.source_rule,
                        "status": t.status, "warnings": t.warnings}),
    );

    let c = match chart_node(jd, lat, lon, aya, node) {
        Ok(c) => c,
        Err(e) => {
            put("chart", json!({ "error": e }));
            return Value::Object(out);
        }
    };
    let lagna = c.cusps[0].lords.sign as usize;
    put(
        "chart",
        json!({
            "ayanamsa": c.ayanamsa,
            "planets": c.planets.iter().map(|b| json!({"name": b.name, "lon": b.lon, "retro": b.retro, "lords": lords_json(&b.lords),
                "whole_sign_house": (b.lords.sign as usize + 12 - lagna) % 12 + 1, "combust": combust(b.name, b.lon, c.planets[0].lon, b.retro)}))
                .collect::<Vec<_>>(),
            "placidus_cusps": c.cusps.iter().map(|x| json!({"lon": x.lon, "lords": lords_json(&x.lords)})).collect::<Vec<_>>(),
        }),
    );
    let lons9: [f64; 9] = std::array::from_fn(|i| c.planets[i].lon);
    let lons7: [f64; 7] = std::array::from_fn(|i| lons9[i]);
    put(
        "sripati",
        sec(|| {
            let (m, s) = shadbala::sripati(jd, lat, lon, aya)?;
            Ok(
                json!({"madhyas": m, "sandhis": s, "bhava_of_planets": lons9.iter().map(|&l| shadbala::bhava_of(l, &s)).collect::<Vec<_>>()}),
            )
        }),
    );
    put(
        "vargas",
        sec(|| {
            let mut v = serde_json::Map::new();
            for n in vargas::NUMBERS {
                let cells = std::iter::once(c.cusps[0].lon)
                    .chain(lons9)
                    .map(|l| vargas::varga(l, n, "bphs").map(|v| json!([v.sign, v.lord, v.part])))
                    .collect::<Result<Vec<_>, _>>()?;
                v.insert(format!("D{n}"), json!(cells));
            }
            for s in ["shadvarga", "dasavarga", "shodasavarga"] {
                let vb = vargas::SEVEN
                    .iter()
                    .map(|p| vargas::vimshopaka(p, &lons7, s, &[]))
                    .collect::<Result<Vec<_>, _>>()?;
                v.insert(format!("vimshopaka_{s}"), json!(vb));
            }
            v.insert(
                "relationship".into(),
                json!(vargas::SEVEN
                    .iter()
                    .map(|p| vargas::SEVEN.iter().map(|q| vargas::relationship(p, q, &lons7)).collect::<Vec<_>>())
                    .collect::<Vec<_>>()),
            );
            Ok(Value::Object(v))
        }),
    );
    let year = dasha::Year::parse("saura").unwrap();
    put(
        "vimshottari",
        sec(|| {
            let t = dasha::dasha_timeline(lons9[1], jd, "vimshottari", 2, &year, "longitude", sid)?;
            let cur: Vec<&str> = dasha::current_periods(&t.periods, now()).iter().map(|p| p.lord).collect();
            Ok(
                json!({"lord_at_birth": t.lord_at_birth, "balance_years": t.balance_years, "current": cur, "periods": periods(&t.periods)}),
            )
        }),
    );
    put(
        "other_dashas",
        sec(|| {
            let mut v = serde_json::Map::new();
            for s in [
                "ashtottari",
                "ashtottari_krittika",
                "shodashottari",
                "dwadashottari",
                "panchottari",
                "shatabdika",
                "chaturashiti_sama",
                "dwisaptati_sama",
                "shat_trimsha_sama",
                "yogini",
                "shashtihayani",
            ] {
                let r = dasha::dasha_timeline(lons9[1], jd, s, 1, &year, "longitude", sid);
                v.insert(
                    s.into(),
                    match r {
                        Ok(t) => json!({"lord_at_birth": t.lord_at_birth, "balance_years": t.balance_years,
                    "maha": t.periods.iter().map(|p| json!([p.lord, p.start_jd])).collect::<Vec<_>>()}),
                        Err(e) => json!({ "error": e }),
                    },
                );
            }
            v.insert("kalachakra".into(), sec(|| {
            let k = dasha::kalachakra(lons9[1], jd, &year, "longitude", sid)?;
            Ok(json!({"type": k.kind, "pada": k.pada, "purna_ayu": k.purna_ayu, "expired": k.expired, "periods": spans(&k.periods)}))
        }));
            v.insert("kala".into(), sec(|| {
            let k = dasha::kala_dasha(jd, lat, lon, &year)?;
            Ok(json!({"segment": k.segment, "ghatis": k.ghatis, "unit_years": k.unit_years, "periods": spans(&k.periods)}))
        }));
            let ll = SIGN_LORDS[lagna];
            let ll_sign = c.planets.iter().find(|b| b.name == ll).unwrap().lords.sign as usize;
            v.insert(
                "chakra".into(),
                sec(|| {
                    let (seg, p) = dasha::chakra_dasha(jd, lat, lon, lagna, ll_sign, &year)?;
                    Ok(json!({"segment": seg, "periods": spans(&p)}))
                }),
            );
            Ok(Value::Object(v))
        }),
    );
    let (ly, lm, ld, _) = revjul(jd + tz / 24.0);
    put(
        "panchang",
        sec(|| {
            let p = panchang::panchang(ly, lm, ld, lat, lon, tz, "crc", "brihat_samhita", false, "amanta", aya)?;
            let seg = |v: &Vec<panchang::Segment>| {
                v.iter().map(|x| json!([x.number, x.name, x.start, x.end])).collect::<Vec<_>>()
            };
            let lmo = &p.lunar_month;
            Ok(json!({"civil_date": [ly, lm, ld], "birth_before_sunrise": jd < p.sunrise,
            "sunrise": p.sunrise, "sunset": p.sunset, "next_sunrise": p.next_sunrise, "vara": [p.vara.0, p.vara.1, p.vara.2],
            "tithi": seg(&p.tithi), "paksha": p.paksha, "nakshatra": seg(&p.nakshatra), "yoga": seg(&p.yoga),
            "karana": seg(&p.karana), "rahu_kalam": p.rahu_kalam, "yamagandam": p.yamagandam, "gulika_kalam": p.gulika_kalam,
            "lunar_month": [lmo.index, lmo.name, lmo.adhika, lmo.scheme], "samvatsara": [p.samvatsara.0, p.samvatsara.1, p.samvatsara.2],
            "horas_equal": panchang::horas(ly, lm, ld, lat, lon, tz, "crc", "equal")?,
            "moon_rise_set": panchang::moon_events(ly, lm, ld, lat, lon, tz)?,
            "tara_bala_now": panchang::tara_bala(now(), lons9[1], sid)?, "chandra_bala_now": panchang::chandra_bala(now(), lons9[1], sid)?}))
        }),
    );
    let sc = schart(&c);
    let moon = matchmaking::moon(&sc);
    put("avakhada", json!(avakhada::avakhada(&moon)));
    put(
        "manglik",
        json!(matchmaking::manglik(&sc).map(|m| json!([m.house, m.in_houses, m.benefic_relief, m.present]))),
    );
    put(
        "shadbala",
        sec(|| {
            let c = shadbala::chart_with(jd, lat, lon, "surya_siddhanta", aya, node)?;
            let st = shadbala::shadbala(&c, &Default::default());
            let totals: [f64; 7] = std::array::from_fn(|p| st[p].total);
            let period = shadbala::birth_period(c.jd, c.sunrise, c.sunset, c.next_sunrise);
            Ok(json!({
                "chart": {"lon": c.lon, "decl": c.decl, "asc": c.asc, "mc": c.mc, "cheshta_kendra": c.cheshta_kendra,
                          "sunrise": c.sunrise, "sunset": c.sunset, "jdn": c.jdn, "apparent_hours": c.apparent_hours},
                "strength": st.iter().map(|x| json!({"sthana_parts": x.sthana_parts, "saptavargaja_parts": x.saptavargaja_parts,
                    "kala_parts": x.kala_parts, "dig": x.dig, "cheshta": x.cheshta, "naisargika": x.naisargika, "drik": x.drik,
                    "total": x.total, "rupas": x.rupas, "required": x.required, "strong": x.strong, "component_ok": x.component_ok}))
                    .collect::<Vec<_>>(),
                "period": period, "bhava_bala": shadbala::bhava_bala(&c, &totals, period),
                "ishta_kashta": (0..7).map(|p| shadbala::cheshta_kendra(p, &c)
                    .map(|k| shadbala::ishta_kashta(c.lon[p] - shadbala::debilitation_point(p), k))).collect::<Vec<_>>(),
                "subhanka": (0..7).map(|p| shadbala::subhanka(p, &c.lon)).collect::<Vec<_>>(),
            }))
        }),
    );
    let signs = ashtakavarga::chart_signs(jd, lat, lon, aya);
    put(
        "ashtakavarga",
        sec(|| {
            let s = signs.clone()?;
            let mut rows = vec![];
            for p in 0..7 {
                let red = ashtakavarga::reduce(&s, p, "bphs", false)?;
                rows.push(json!({"bav": ashtakavarga::bav(&s, p, "bphs")?, "reduced": red, "pinda": ashtakavarga::pinda(&s, &red)}));
            }
            let sv = ashtakavarga::sav(&s, "bphs")?;
            Ok(
                json!({"signs": s, "bav": rows, "sav": sv, "sav_grades": sv.iter().map(|&x| ashtakavarga::sav_grade(x)).collect::<Vec<_>>()}),
            )
        }),
    );
    put(
        "jaimini",
        sec(|| {
            let (sl, sr) = jaimini::special_lagnas(jd, lat, lon, aya, "crc")?;
            Ok(json!({"karakas": jaimini::chara_karakas(&sc, "8")?, "karakas_7": jaimini::chara_karakas(&sc, "7")?,
            "points": jaimini::points(&sc, "8", "a12")?, "karakamsa": jaimini::karakamsa(&sc, "8")?,
            "chara_dasha": jaimini::chara_dasha(&sc, "minus_one", 1), "special_lagnas": sl, "sunrise": sr}))
        }),
    );
    put(
        "kp",
        sec(|| {
            let k = chart_node(jd, lat, lon, Ayanamsa::KpNew, node)?;
            let (mode, nr) = ("sign", "ksk");
            let mut ev = serde_json::Map::new();
            for e in kp_events::EVENTS {
                let p = kp::promise(&k, e.name, false, nr, mode, None, "ksk")?;
                let houses = p.signifies.iter().map(|h| h.to_string()).collect::<Vec<_>>().join(" ");
                ev.insert(e.name.into(), json!([p.verdict, p.sub_lord, houses]));
            }
            let rp = chart_node(now(), lat, lon, Ayanamsa::KpNew, node)?;
            Ok(json!({
                "cusps": k.cusps.iter().map(|x| json!([x.lon, lords_json(&x.lords)])).collect::<Vec<_>>(),
                "planets": k.planets.iter().map(|b| json!([b.lon, lords_json(&b.lords)])).collect::<Vec<_>>(),
                "node_agents": [kp::node_agents(&k, "rahu", nr, mode)?, kp::node_agents(&k, "ketu", nr, mode)?],
                "significators": (1..=12).map(|h| kp::significators(&k, h, true, nr, mode)).collect::<Result<Vec<_>, _>>()?,
                "signified": PLANETS.iter().map(|p| kp::signified_houses(&k, p, nr, mode)).collect::<Result<Vec<_>, _>>()?,
                "strong_without_tenants": kp::strong_without_tenants(&k),
                "ruling_now": sec(|| Ok(json!(kp::ruling_planets(&rp, "ksk", mode, "crc")?))),
                "promise": ev,
                "horary_108": kp::horary_cusps(108, jd, lat, Ayanamsa::KpNew)?.iter().map(|x| x.lon).collect::<Vec<_>>(),
            }))
        }),
    );
    put(
        "upagraha",
        sec(|| {
            Ok(
                json!({"sun_based": upagraha::sun_based(lons9[0]), "time_based": upagraha::time_based(jd, lat, lon, "crc", aya)?}),
            )
        }),
    );
    put(
        "yogas",
        sec(|| {
            let rc = rules::birth_chart(jd, lat, lon, aya, node)?;
            let (fired, skipped) = rules::find_yogas(&rc, yogas)?;
            Ok(json!({"fired": fired, "skipped": skipped}))
        }),
    );
    put(
        "transits_now",
        sec(|| {
            let s = signs.clone()?;
            let rows = transits::transits(&s, now(), aya, node, "bphs", "pd")?;
            let houses: [u8; 9] = std::array::from_fn(|b| rows[b].g.house);
            Ok(json!({
                "rows": rows.iter().map(|r| json!([r.sign, r.g.house, r.g.favourable_house, r.g.vedha_house, r.g.vedha_by,
                    r.g.status, r.g.danger_pd_26_33, r.g.danger_pd_26_34, r.sav, r.sav_grade, r.bindus])).collect::<Vec<_>>(),
                "danger_all": transits::danger_26_34_all(&houses),
                "sade_sati_change": transits::sade_sati_change(s[1], rows[6].g.house, now(), aya, node)?,
                "moon_sign_exit": transits::sign_exit(1, now(), aya, node, 60.0, 1e-7)?,
            }))
        }),
    );
    put(
        "boundary_scan_30min",
        sec(|| {
            Ok(rectification::boundary_scan(jd, lat, lon, 30.0, aya)?
                .iter()
                .map(|e| json!([e.kind, e.jd, format!("{:?}", e.from), format!("{:?}", e.to)]))
                .collect())
        }),
    );
    Value::Object(out)
}

fn match_pair(g: &Birth, b: &Birth) -> Value {
    let sc = |x: &Birth| {
        let (y, mo, d, h, mi) = x.local;
        let jd = atlas::to_ut(atlas::naive(y, mo, d, h, mi, 0), &place(x), None).unwrap().jd_ut.unwrap();
        schart(&chart_node(jd, x.lat, x.lon, Ayanamsa::parse(x.aya).unwrap(), x.true_node).unwrap())
    };
    let m = matchmaking::match_charts(&sc(g), &sc(b));
    let mo = |x: &matchmaking::Moon| json!([x.sign, x.nak, x.pada, x.navamsa]);
    let mj = |x: &matchmaking::Manglik| {
        json!([x.house, x.in_houses, x.benefic_relief, x.present, x.variant_english_no_lagna])
    };
    let e = &m.exceptions;
    json!({"groom": g.id, "bride": b.id, "moon": [mo(&m.groom), mo(&m.bride)], "kootas": m.kootas, "total": m.total,
        "auspicious": m.auspicious, "doshas": e.doshas, "cancel": e.cancel, "notes": e.notes,
        "manglik": m.manglik.as_ref().map(|(g, b, c, d)| json!([mj(g), mj(b), c, d])),
        "dashakoota": [m.dashakoota.items, m.dashakoota.ignored, m.dashakoota.agreements, m.dashakoota.pass]})
}

/// A scalar as text; floats fixed to 5 decimals.
fn scalar(v: &Value) -> String {
    match v {
        Value::Number(n) if !n.is_i64() && !n.is_u64() => {
            let s = format!("{:.5}", n.as_f64().unwrap());
            if s == "-0.00000" {
                "0.00000".into()
            } else {
                s
            }
        }
        _ => v.to_string(),
    }
}

/// One `path = value` line per leaf; an array of scalars is one leaf (`[a, b, c]`).
fn flatten(v: &Value, path: &str, out: &mut String) {
    match v {
        Value::Object(m) => m.iter().for_each(|(k, x)| flatten(x, &format!("{path}.{k}"), out)),
        Value::Array(a) if a.iter().all(|x| !x.is_array() && !x.is_object()) => {
            writeln!(out, "{path} = [{}]", a.iter().map(scalar).collect::<Vec<_>>().join(", ")).unwrap()
        }
        Value::Array(a) => a.iter().enumerate().for_each(|(i, x)| flatten(x, &format!("{path}[{i}]"), out)),
        _ => writeln!(out, "{path} = {}", scalar(v)).unwrap(),
    }
}

/// Lines that differ, by path; numbers within 2e-5 are equal (cross-platform float noise at the 5th decimal).
fn diff(name: &str, want: &str, got: &str) -> Vec<String> {
    let split = |s: &str| -> Vec<(String, String)> {
        s.lines().filter_map(|l| l.split_once(" = ")).map(|(a, b)| (a.to_string(), b.to_string())).collect()
    };
    let (w, g) = (split(want), split(got));
    let gm: std::collections::HashMap<_, _> = g.iter().cloned().collect();
    let wm: std::collections::HashMap<_, _> = w.iter().cloned().collect();
    let num =
        |a: &str, b: &str| matches!((a.parse::<f64>(), b.parse::<f64>()), (Ok(x), Ok(y)) if (x - y).abs() <= 2e-5);
    let same = |a: &str, b: &str| {
        let (x, y) = (a.split(", ").collect::<Vec<_>>(), b.split(", ").collect::<Vec<_>>());
        a == b
            || x.len() == y.len()
                && x.iter().zip(&y).all(|(p, q)| p == q || num(p.trim_matches(['[', ']']), q.trim_matches(['[', ']'])))
    };
    let mut out = vec![];
    for (p, v) in &w {
        match gm.get(p) {
            None => out.push(format!("{name}: {p}: removed (was {v})")),
            Some(x) if !same(v, x) => out.push(format!("{name}: {p}: {v} -> {x}")),
            _ => {}
        }
    }
    out.extend(g.iter().filter(|(p, _)| !wm.contains_key(p)).map(|(p, v)| format!("{name}: {p}: added = {v}")));
    out
}

fn check(name: &str, v: &Value, update: bool, problems: &mut Vec<String>) {
    let mut got = String::new();
    flatten(v, "", &mut got);
    let path = dir().join(format!("{name}.txt"));
    if update {
        std::fs::create_dir_all(dir()).unwrap();
        std::fs::write(&path, &got).unwrap();
        return;
    }
    match std::fs::read_to_string(&path) {
        Ok(want) => problems.extend(diff(name, &want, &got)),
        Err(_) => problems.push(format!("{name}: no {} (UPDATE_GOLDEN=1 cargo test --test golden)", path.display())),
    }
}

#[test]
fn golden() {
    let update = std::env::var_os("UPDATE_GOLDEN").is_some();
    let yogas = yoga_rules();
    let mut problems = vec![];
    for x in &BIRTHS {
        check(x.id, &compute(x, &yogas), update, &mut problems);
    }
    let pairs: Vec<Value> = PAIRS.iter().map(|&(g, b)| match_pair(&BIRTHS[g], &BIRTHS[b])).collect();
    check("matchmaking", &json!(pairs), update, &mut problems);
    let n = problems.len();
    problems.truncate(200);
    assert!(
        n == 0,
        "{n} golden differences (first {}):\n{}\nIf intended: UPDATE_GOLDEN=1 cargo test --test golden, review the diff, commit.",
        problems.len(),
        problems.join("\n")
    );
}

/// Same input, same text: a second computation of one chart matches the first exactly.
#[test]
fn golden_is_deterministic() {
    let yogas = yoga_rules();
    let (mut a, mut b) = (String::new(), String::new());
    flatten(&compute(&BIRTHS[9], &yogas), "", &mut a);
    flatten(&compute(&BIRTHS[9], &yogas), "", &mut b);
    assert_eq!(a, b);
}
