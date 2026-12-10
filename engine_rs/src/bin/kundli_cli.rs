//! Differential-test CLI: stdin JSON array of queries -> stdout JSON array of results.
//! A query is {jd_ut, lat, lon, aya, year_days} (chart + maha dashas), {lords_of: lon}, or {op: ..., ...} (ops below).
use engine_rs::*;
use serde_json::{json, Value};

fn lords_json(l: &Lords) -> Value {
    json!({"sign": l.sign, "nakshatra": l.nakshatra, "pada": l.pada, "sign_lord": l.sign_lord,
           "star": l.star_lord, "sub": l.sub_lord, "subsub": l.subsub_lord})
}

fn f(q: &Value, k: &str) -> f64 {
    q[k].as_f64().unwrap_or_else(|| panic!("missing number {k}"))
}
fn s<'a>(q: &'a Value, k: &str) -> &'a str {
    q[k].as_str().unwrap_or_else(|| panic!("missing string {k}"))
}
fn lons7(v: &Value) -> [f64; 7] {
    let a: Vec<f64> = v.as_array().expect("lons: 7 numbers").iter().map(|x| x.as_f64().unwrap()).collect();
    a.try_into().expect("lons: 7 numbers")
}

fn year(q: &Value) -> Result<dasha::Year, String> {
    q["year"].as_f64().map(dasha::Year::Days).map_or_else(|| dasha::Year::parse(s(q, "year")), Ok)
}

fn flat(ps: &[dasha::Period], out: &mut Vec<Value>) {
    for p in ps {
        out.push(json!([
            p.level,
            p.lord,
            p.years,
            p.start_jd,
            p.end_jd,
            dasha::date_str(p.start_jd),
            dasha::date_str(p.end_jd)
        ]));
        flat(&p.sub, out);
    }
}

fn spans(v: &[dasha::Span]) -> Vec<Value> {
    v.iter()
        .map(|x| json!([x.key, x.years, x.start_jd, x.end_jd, dasha::date_str(x.start_jd), dasha::date_str(x.end_jd)]))
        .collect()
}

/// {lagna: [sign, deg], planets: [[name, sign, deg], ...]}
fn schart(v: &Value) -> jaimini::SChart {
    let pos =
        |a: &Value, i: usize| jaimini::Pos { sign: a[i].as_u64().unwrap() as usize, deg: a[i + 1].as_f64().unwrap() };
    jaimini::SChart {
        lagna: pos(&v["lagna"], 0),
        planets: v["planets"]
            .as_array()
            .unwrap()
            .iter()
            .map(|p| {
                let n = p[0].as_str().unwrap();
                (*PLANETS.iter().find(|x| **x == n).expect("planet name"), pos(p, 1))
            })
            .collect(),
    }
}

fn op(q: &Value) -> Result<Value, String> {
    Ok(match s(q, "op") {
        "varga" => {
            let v = vargas::varga(f(q, "lon"), q["n"].as_u64().unwrap() as u32, s(q, "scheme"))?;
            json!({"sign": v.sign, "lord": v.lord, "part": v.part})
        }
        "vimshopaka" => {
            let sch: Vec<(u32, String)> = q["schemes"].as_object().map_or(vec![], |m| {
                m.iter().map(|(k, v)| (k.parse().unwrap(), v.as_str().unwrap().to_string())).collect()
            });
            let sch: Vec<(u32, &str)> = sch.iter().map(|(n, x)| (*n, x.as_str())).collect();
            json!(vargas::vimshopaka(s(q, "planet"), &lons7(&q["lons"]), s(q, "scheme"), &sch)?)
        }
        "panchang" => {
            let p = panchang::panchang(
                q["y"].as_i64().unwrap() as i32,
                q["m"].as_i64().unwrap() as i32,
                q["d"].as_i64().unwrap() as i32,
                f(q, "lat"),
                f(q, "lon"),
                f(q, "tz"),
                s(q, "sunrise"),
                s(q, "karana_scheme"),
                q["abhijit"].as_bool().unwrap(),
                s(q, "month_scheme"),
                Ayanamsa::parse(q["aya"].as_str().unwrap_or("lahiri")).ok_or("aya")?,
            )?;
            let seg = |v: &Vec<panchang::Segment>| {
                v.iter()
                    .map(|x| {
                        json!({"number": x.number, "name": x.name,
                "start": x.start, "end": x.end})
                    })
                    .collect::<Vec<_>>()
            };
            let lm = &p.lunar_month;
            json!({"sunrise": p.sunrise, "sunset": p.sunset, "next_sunrise": p.next_sunrise,
                "vara": {"number": p.vara.0, "name": p.vara.1, "lord": p.vara.2},
                "tithi": seg(&p.tithi), "paksha": p.paksha, "nakshatra": seg(&p.nakshatra), "yoga": seg(&p.yoga),
                "karana": seg(&p.karana), "rahu_kalam": p.rahu_kalam, "yamagandam": p.yamagandam,
                "gulika_kalam": p.gulika_kalam,
                "lunar_month": {"index": lm.index, "name": lm.name, "adhika": lm.adhika, "scheme": lm.scheme},
                "samvatsara": {"number": p.samvatsara.0, "name": p.samvatsara.1, "saka_expired": p.samvatsara.2}})
        }
        "dasha" => {
            let t = dasha::dasha_timeline(
                f(q, "moon_lon"),
                f(q, "birth_jd"),
                s(q, "system"),
                q["levels"].as_u64().unwrap() as usize,
                &year(q)?,
                s(q, "balance"),
                q["sid_mode"].as_i64().unwrap_or(1) as i32,
            )?;
            let mut out = vec![];
            flat(&t.periods, &mut out);
            let cur: Vec<&str> = dasha::current_periods(&t.periods, f(q, "now")).iter().map(|p| p.lord).collect();
            json!({"lord_at_birth": t.lord_at_birth, "balance_years": t.balance_years, "periods": out, "current": cur})
        }
        "kalachakra" => {
            let k = dasha::kalachakra(
                f(q, "moon_lon"),
                f(q, "birth_jd"),
                &year(q)?,
                s(q, "balance"),
                q["sid_mode"].as_i64().unwrap_or(1) as i32,
            )?;
            json!({"type": k.kind, "pada": k.pada, "purna_ayu": k.purna_ayu, "expired": k.expired, "periods": spans(&k.periods)})
        }
        "kala" => {
            let k = dasha::kala_dasha(f(q, "birth_jd"), f(q, "lat"), f(q, "lon"), &year(q)?)?;
            json!({"segment": k.segment, "ghatis": k.ghatis, "unit_years": k.unit_years, "periods": spans(&k.periods)})
        }
        "chakra" => {
            let (seg, p) = dasha::chakra_dasha(
                f(q, "birth_jd"),
                f(q, "lat"),
                f(q, "lon"),
                q["lagna_sign"].as_u64().unwrap() as usize,
                q["lagna_lord_sign"].as_u64().unwrap() as usize,
                &year(q)?,
            )?;
            json!({"segment": seg, "periods": spans(&p)})
        }
        "ashtakavarga" => {
            let c: ashtakavarga::Signs = serde_json::from_value(q["chart"].clone()).map_err(|e| e.to_string())?;
            let (t, r12) = (s(q, "table"), q["raman_rule_12"].as_bool().unwrap());
            let mut rows = vec![];
            for p in 0..7 {
                let red = ashtakavarga::reduce(&c, p, t, r12)?;
                rows.push(json!({"bav": ashtakavarga::bav(&c, p, t)?, "reduced": red, "pinda": ashtakavarga::pinda(&c, &red)}));
            }
            let sv = ashtakavarga::sav(&c, t)?;
            json!({"bav": rows, "lagna_bav": ashtakavarga::bav(&c, 7, t).ok(), "sav": sv,
                   "sav_grades": sv.iter().map(|&x| ashtakavarga::sav_grade(x)).collect::<Vec<_>>(),
                   "verdicts": (0..=8).map(ashtakavarga::bindu_verdict).collect::<Vec<_>>()})
        }
        "chart_signs" => json!(ashtakavarga::chart_signs(
            f(q, "jd_ut"),
            f(q, "lat"),
            f(q, "lon"),
            Ayanamsa::parse(s(q, "aya")).unwrap()
        )?),
        "shadbala" => {
            use shadbala as sb;
            let c = sb::chart_from_ephemeris(f(q, "jd"), f(q, "lat"), f(q, "lon"), s(q, "cheshta"))?;
            let o = sb::Options {
                paksha_rule: s(q, "paksha_rule"),
                ayana_method: s(q, "ayana_method"),
                double_sun_ayana: q["double_sun_ayana"].as_bool().unwrap(),
                cheshta_override: &[],
            };
            let st = sb::shadbala(&c, &o);
            let totals: [f64; 7] = std::array::from_fn(|p| st[p].total);
            let period = sb::birth_period(c.jd, c.sunrise, c.sunset, c.next_sunrise);
            json!({
                "chart": {"lon": c.lon, "decl": c.decl, "asc": c.asc, "mc": c.mc, "madhyas": c.madhyas, "ayanamsa": c.ayanamsa,
                          "cheshta_kendra": c.cheshta_kendra, "sunrise": c.sunrise, "sunset": c.sunset,
                          "next_sunrise": c.next_sunrise, "jdn": c.jdn, "apparent_hours": c.apparent_hours},
                "strength": st.iter().map(|x| json!({"sthana_parts": x.sthana_parts, "saptavargaja_parts": x.saptavargaja_parts,
                    "kala_parts": x.kala_parts, "sthana": x.sthana, "dig": x.dig, "kala": x.kala, "cheshta": x.cheshta,
                    "naisargika": x.naisargika, "drik": x.drik, "total": x.total, "rupas": x.rupas, "required": x.required,
                    "strong": x.strong, "component_ok": x.component_ok})).collect::<Vec<_>>(),
                "period": period, "bhava": sb::bhava_bala(&c, &totals, period),
                "ishta": (0..7).map(|p| sb::ishta_kashta(c.lon[p] - sb::debilitation_point(p), sb::cheshta_kendra(p, &c).unwrap())).collect::<Vec<_>>(),
                "subhanka": (0..7).map(|p| sb::subhanka(p, &c.lon)).collect::<Vec<_>>(),
            })
        }
        "upagraha" => json!({"sun_based": upagraha::sun_based(f(q, "sun")),
                             "time_based": upagraha::time_based(f(q, "jd"), f(q, "lat"), f(q, "lon"), s(q, "sunrise"), Ayanamsa::Lahiri)?}),
        "kp" => {
            let aya = Ayanamsa::parse(s(q, "aya")).ok_or("aya")?;
            let c = chart_node(f(q, "jd"), f(q, "lat"), f(q, "lon"), aya, s(q, "node") == "true")?;
            let (mode, nr, author, sr) = (s(q, "mode"), s(q, "node_rule"), s(q, "author"), s(q, "sunrise"));
            let need = q["need"].as_str();
            let horary = q["horary"].as_bool().unwrap();
            let mut ev = serde_json::Map::new();
            for e in kp_events::EVENTS {
                let p = kp::promise(&c, e.name, horary, nr, mode, need, author)?;
                let es = kp::event_significators(&c, e.name, q["level5"].as_bool().unwrap(), nr, mode, author)?;
                ev.insert(e.name.into(), json!([p.verdict, p.sub_lord, p.signifies, es]));
            }
            let (ruling, rejected) = kp::ruling_planets(&c, s(q, "rp_order"), mode, sr)?;
            let mut rps = ruling.clone();
            rps.truncate(q["n_rps"].as_u64().unwrap() as usize);
            let mut tim = vec![];
            for e in q["timing_events"].as_array().unwrap() {
                let (sig, w) = kp::timing(
                    &c,
                    e.as_str().unwrap(),
                    f(q, "from"),
                    f(q, "to"),
                    3,
                    &rps,
                    None,
                    &dasha::Year::parse("saura")?,
                    author,
                    false,
                    nr,
                    mode,
                )?;
                tim.push(json!([
                    sig,
                    w.iter().map(|x| json!([x.lords, x.start_jd, x.end_jd, x.rp_hits])).collect::<Vec<_>>()
                ]));
            }
            let hc = kp::horary_cusps(q["number"].as_u64().unwrap() as usize, f(q, "jd"), f(q, "lat"), aya)?;
            json!({
                "agents": [kp::node_agents(&c, "rahu", nr, mode)?, kp::node_agents(&c, "ketu", nr, mode)?],
                "sig": (1..=12).map(|h| kp::significators(&c, h, true, nr, mode)).collect::<Result<Vec<_>, _>>()?,
                "signified": PLANETS.iter().map(|p| kp::signified_houses(&c, p, nr, mode)).collect::<Result<Vec<_>, _>>()?,
                "swt": kp::strong_without_tenants(&c), "rp": [ruling, rejected], "events": ev, "timing": tim,
                "horary": hc.iter().map(|x| json!([x.lon, lords_json(&x.lords)])).collect::<Vec<_>>(),
            })
        }
        "jaimini" => {
            let c = schart(&q["chart"]);
            let (sch, up, cr) = (s(q, "scheme"), s(q, "upapada_rule"), s(q, "count_rule"));
            let aya = Ayanamsa::parse(s(q, "aya")).ok_or("aya")?;
            let (sl, sr) = jaimini::special_lagnas(f(q, "jd"), f(q, "lat"), f(q, "lon"), aya, s(q, "sunrise"))?;
            json!({"karakas": jaimini::chara_karakas(&c, sch)?, "points": jaimini::points(&c, sch, up)?,
                   "rasi_aspects": (0..12).map(jaimini::rasi_aspects).collect::<Vec<_>>(),
                   "chara_dasha": jaimini::chara_dasha(&c, cr, q["cycles"].as_u64().unwrap() as u8),
                   "special": sl, "sunrise": sr})
        }
        "transits" => {
            let natal: ashtakavarga::Signs = serde_json::from_value(q["natal"].clone()).map_err(|e| e.to_string())?;
            let aya = Ayanamsa::parse(s(q, "aya")).ok_or("aya")?;
            let rows = transits::transits(&natal, f(q, "jd"), aya, false, s(q, "table"), s(q, "vedha"))?;
            let houses: [u8; 9] = std::array::from_fn(|b| rows[b].g.house);
            let b = q["ingress_body"].as_u64().unwrap() as usize;
            json!({"rows": rows.iter().map(|r| json!([r.sign, r.g.house, r.g.favourable_house, r.g.vedha_house, r.g.vedha_by,
                       r.g.status, r.g.danger_pd_26_33, r.g.danger_pd_26_34, r.sav, r.sav_grade, r.bindus,
                       r.bindus.map(ashtakavarga::bindu_verdict)])).collect::<Vec<_>>(),
                   "danger_all": transits::danger_26_34_all(&houses),
                   "ingress": transits::next_ingress(b, q["ingress_sign"].as_u64().unwrap() as usize, f(q, "jd"), aya, false,
                                                     if b == 1 { 60.0 } else { 40.0 * 365.25 }, 1e-7)?})
        }
        "match" => {
            let m = matchmaking::match_charts(&schart(&q["groom"]), &schart(&q["bride"]));
            let mj = |x: &matchmaking::Manglik| {
                json!([x.house, x.in_houses, x.benefic_relief, x.present, x.variant_english_no_lagna])
            };
            let mo = |x: &matchmaking::Moon| json!([x.sign, x.nak, x.pada, x.navamsa]);
            let e = &m.exceptions;
            json!({"moon": [mo(&m.groom), mo(&m.bride)], "kootas": m.kootas, "total": m.total, "auspicious": m.auspicious,
                   "doshas": e.doshas, "cancel": e.cancel, "notes": e.notes,
                   "manglik": m.manglik.as_ref().map(|(g, b, c, d)| json!([mj(g), mj(b), c, d])),
                   "dashakoota": [m.dashakoota.items, m.dashakoota.ignored, m.dashakoota.agreements, m.dashakoota.pass]})
        }
        "rules" => {
            let c = rules::RChart::from_json(&q["chart"])?;
            let mut e = rules::Engine::new(&c);
            let each: Vec<&str> = q["conditions"]
                .as_array()
                .unwrap()
                .iter()
                .map(|x| match e.eval(x) {
                    Ok(true) => "T",
                    Ok(false) => "F",
                    Err(rules::E::NotComputable(_)) => "NC",
                    Err(rules::E::Fail(_)) => "ERR",
                })
                .collect();
            let fy = rules::find_yogas(&c, q["yogas"].as_array().unwrap())
                .map(|(f, s)| (f, s.into_iter().map(|x| x.0).collect::<Vec<_>>()));
            json!({"each": each, "find": fy.as_ref().ok(), "find_error": fy.err()})
        }
        "boundary_scan" => {
            let aya = Ayanamsa::parse(s(q, "aya")).ok_or("aya")?;
            let v = |x: &rectification::Val| match x {
                rectification::Val::N(n) => json!(n),
                rectification::Val::L(l) => json!(l),
            };
            json!(rectification::boundary_scan(f(q, "jd"), f(q, "lat"), f(q, "lon"), f(q, "window"), aya)?
                .iter()
                .map(|e| json!({"kind": e.kind, "jd": e.jd, "from": v(&e.from), "to": v(&e.to)}))
                .collect::<Vec<_>>())
        }
        "muhurta" => {
            let (y, m, d) =
                (q["y"].as_i64().unwrap() as i32, q["m"].as_i64().unwrap() as i32, q["d"].as_i64().unwrap() as i32);
            let sid = q["sid_mode"].as_i64().unwrap() as i32;
            let (tara, name, round, verdict) = panchang::tara_bala(f(q, "jd"), f(q, "natal_moon"), sid)?;
            let (house, good) = panchang::chandra_bala(f(q, "jd"), f(q, "natal_moon"), sid)?;
            let (rise, set) = panchang::moon_events(y, m, d, f(q, "lat"), f(q, "lon"), f(q, "tz"))?;
            json!({"tara": {"tara": tara, "name": name, "round": round, "verdict": verdict}, "chandra": {"house": house, "good": good},
                   "horas": panchang::horas(y, m, d, f(q, "lat"), f(q, "lon"), f(q, "tz"), s(q, "sunrise"), "kala")?,
                   "moon": {"moonrise": rise, "moonset": set}})
        }
        o => return Err(format!("unknown op {o}")),
    })
}

fn main() {
    let input: Vec<Value> = serde_json::from_reader(std::io::stdin()).expect("stdin: JSON array");
    let out: Vec<Value> = input.iter().map(|q| {
        if q.get("op").is_some() {
            return op(q).unwrap_or_else(|e| json!({"error": e}));
        }
        if let Some(l) = q["lords_of"].as_f64() {
            return lords_json(&lords(l));
        }
        let aya = Ayanamsa::parse(s(q, "aya")).expect("aya: lahiri|kp_new|kp_old");
        let c = chart(f(q, "jd_ut"), f(q, "lat"), f(q, "lon"), aya).expect("chart");
        let moon = c.planets[1].lon;
        json!({
            "ayanamsa": c.ayanamsa,
            "planets": c.planets.iter().map(|b| json!({"name": b.name, "lon": b.lon, "retro": b.retro, "lords": lords_json(&b.lords)})).collect::<Vec<_>>(),
            "cusps": c.cusps.iter().map(|x| json!({"house": x.house, "lon": x.lon, "lords": lords_json(&x.lords)})).collect::<Vec<_>>(),
            "dashas": vimshottari_mahadashas(moon, f(q, "jd_ut"), f(q, "year_days")).iter()
                .map(|d| json!({"lord": d.lord, "start_jd": d.start_jd, "end_jd": d.end_jd})).collect::<Vec<_>>(),
        })
    }).collect();
    serde_json::to_writer(std::io::stdout(), &out).unwrap();
}
