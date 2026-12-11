//! The bridge against recorded reference values (fixtures/rules.json, fixtures/match.json, from an independent
//! implementation): same fired and not-computable rules on 50 births, same match on 50 pairs. `cargo test` in app/rust.
use super::*;

fn fixture(name: &str) -> Vec<Value> {
    let p = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("fixtures").join(name);
    serde_json::from_str(&std::fs::read_to_string(p).unwrap()).unwrap()
}

fn birth(v: &Value) -> Birth {
    Birth {
        year: v["year"].as_i64().unwrap() as i32,
        month: v["month"].as_i64().unwrap() as i32,
        day: v["day"].as_i64().unwrap() as i32,
        hour_ut: v["hour_ut"].as_f64().unwrap(),
        lat: v["lat"].as_f64().unwrap(),
        lon: v["lon"].as_f64().unwrap(),
    }
}

fn ids(v: &Value) -> Vec<String> {
    v.as_array().unwrap().iter().map(|x| x.as_str().unwrap().to_string()).collect()
}

#[test]
fn rules_match_reference() {
    let cases = fixture("rules.json");
    assert_eq!(cases.len(), 50);
    for case in &cases {
        let items = chart_rules(
            birth(&case["birth"]),
            RulesOptions {
                sex: case["sex"].as_str().map(String::from),
                karaka_scheme: case["karaka_scheme"].as_str().unwrap().into(),
                upapada_rule: case["upapada_rule"].as_str().unwrap().into(),
                ayanamsa: "lahiri".into(),
                true_node: false,
            },
        )
        .unwrap();
        let of = |s: fn(&RuleStatus) -> bool| {
            items.iter().filter(|x| s(&x.status)).map(|x| x.id.clone()).collect::<Vec<_>>()
        };
        assert_eq!(of(|s| matches!(s, RuleStatus::Fired)), ids(&case["fired"]), "fired, {}", case["birth"]);
        assert_eq!(of(|s| matches!(s, RuleStatus::NotComputable)), ids(&case["skipped"]), "skipped, {}", case["birth"]);
    }
}

#[test]
fn rules_follow_the_charts_ayanamsa_and_node() {
    let cases = fixture("rules.json");
    let run = |case: &Value, aya: &str, true_node: bool| {
        let o = RulesOptions {
            sex: None,
            karaka_scheme: "8".into(),
            upapada_rule: "a12".into(),
            ayanamsa: aya.into(),
            true_node,
        };
        chart_rules(birth(&case["birth"]), o)
            .unwrap()
            .into_iter()
            .filter(|x| matches!(x.status, RuleStatus::Fired))
            .map(|x| x.id)
            .collect::<Vec<_>>()
    };
    // Raman's ayanamsa is about 1.5 deg less than Lahiri's: some of the 50 births change sign and so their yogas
    let differ = cases.iter().filter(|c| run(c, "lahiri", false) != run(c, "raman", false)).count();
    assert!(differ > 0, "Raman changes no yoga in 50 births");
    assert!(!run(&cases[0], "kp_new", true).is_empty());
    let o = RulesOptions {
        sex: None,
        karaka_scheme: "8".into(),
        upapada_rule: "a12".into(),
        ayanamsa: "x".into(),
        true_node: false,
    };
    assert!(chart_rules(birth(&cases[0]["birth"]), o).is_err());
}

#[test]
fn match_matches_reference() {
    for case in &fixture("match.json") {
        let m =
            match_charts(birth(&case["groom"]), birth(&case["bride"]), case["aya"].as_str().unwrap().into()).unwrap();
        let k: Vec<f64> = m.kootas.iter().map(|x| x.points).collect();
        let want: Vec<f64> = case["kootas"].as_array().unwrap().iter().map(|x| x.as_f64().unwrap()).collect();
        assert_eq!(k, want, "{case}");
        assert_eq!(m.total, case["total"].as_f64().unwrap());
        assert_eq!(m.doshas.iter().map(|d| d.dosha.clone()).collect::<Vec<_>>(), ids(&case["doshas"]));
        assert_eq!(
            m.doshas.iter().filter(|d| d.cancellation.is_some()).map(|d| d.dosha.clone()).collect::<Vec<_>>(),
            ids(&case["cancelled"]).into_iter().filter(|d| m.doshas.iter().any(|x| &x.dosha == d)).collect::<Vec<_>>()
        );
        assert_eq!(m.notes.len() as u64, case["notes"].as_u64().unwrap());
        let (g, b) = (m.groom_manglik.as_ref().unwrap(), m.bride_manglik.as_ref().unwrap());
        assert_eq!(json!([g.present, b.present, m.manglik_cancelled, m.manglik_dosha]), case["manglik"]);
        assert_eq!(Value::Array(m.dashakoota.iter().map(|x| json!(x.verdict)).collect()), case["dashakoota"]);
        assert_eq!(m.dashakoota_agreements as u64, case["agreements"].as_u64().unwrap());
        let mut want = ids(&case["ignored"]);
        want.sort();
        let mut got: Vec<String> = m.dashakoota.iter().filter(|x| x.fault_ignored).map(|x| x.id.clone()).collect();
        got.sort();
        assert_eq!(got, want);
    }
}

/// One chart's Manglik is the matching's for that partner (50 recorded pairs), with every outcome among them.
#[test]
fn manglik_of_one_chart_is_the_matchings() {
    let (mut yes, mut no, mut relieved) = (0, 0, 0);
    for case in &fixture("match.json") {
        let aya: String = case["aya"].as_str().unwrap().into();
        for (who, i) in [("groom", 0), ("bride", 1)] {
            let m = chart_manglik(birth(&case[who]), aya.clone()).unwrap().unwrap();
            assert_eq!(json!(m.present), case["manglik"][i], "{case}");
            // the verdict is the lagna rule: Mars in 1/4/7/8/12 and no benefic relief
            assert_eq!(m.present, m.in_houses && m.benefic_relief.is_empty());
            assert_eq!(m.in_houses, [1, 4, 7, 8, 12].contains(&m.house));
            assert!(!m.variant_no_lagna || (m.present && m.house != 1));
            match (m.present, m.in_houses) {
                (true, _) => yes += 1,
                (false, true) => relieved += 1,
                _ => no += 1,
            }
        }
    }
    assert!(yes > 0 && no > 0 && relieved > 0, "{yes} {no} {relieved}");
    assert!(chart_manglik(Birth { year: 2000, month: 1, day: 1, hour_ut: 12.0, lat: 13.0, lon: 77.58 }, "x".into())
        .is_err());
}

/// The summary cut: at most n readings of each kind per heading, the rest counted; the slow transits only.
#[test]
fn phal_summary_cuts_and_counts() {
    let o = || RulesOptions {
        sex: None,
        karaka_scheme: "8".into(),
        upapada_rule: "a12".into(),
        ayanamsa: "lahiri".into(),
        true_node: false,
    };
    let b = || Birth { year: 1984, month: 3, day: 12, hour_ut: 1.18, lat: 18.52, lon: 73.86 };
    let now = core::julday(2026, 12, 7, 0.0);
    let full = chart_phal(b(), o(), now, "saura".into(), None).unwrap();
    let cut = chart_phal(b(), o(), now, "saura".into(), Some(2)).unwrap();
    assert!(full.iter().all(|g| g.more == 0));
    let slow = ["saturn", "rahu", "ketu", "jupiter"];
    let kept: Vec<&PhalGroup> =
        full.iter().filter(|g| g.kind != "gochar" || slow.contains(&g.planet.as_str())).collect();
    assert_eq!(kept.len(), cut.len());
    assert!(cut.iter().any(|g| g.more > 0));
    for (f, c) in kept.iter().zip(&cut) {
        assert_eq!((&f.kind, &f.planet, f.house), (&c.kind, &c.planet, c.house));
        assert_eq!(f.readings.len(), c.readings.len() + c.more as usize);
        for tone in ["favourable", "challenging", "timing"] {
            assert!(c.readings.iter().filter(|r| r.tone == tone).count() <= 2);
        }
        // the first of each kind, in the full list's order
        let ids: Vec<&str> = f.readings.iter().map(|r| r.id.as_str()).collect();
        let pos: Vec<usize> = c.readings.iter().map(|r| ids.iter().position(|x| *x == r.id).unwrap()).collect();
        assert!(pos.windows(2).all(|w| w[0] < w[1]));
    }
}

#[test]
fn involved_planets_and_houses() {
    let c = json!({"all": [{"house_of": {"planet": "mars", "from": "lagna", "in": "kendra"}},
                           {"lord_in": {"lord_of": 9, "in": [10]}}, {"count": {"planets": ["venus"], "from": "moon", "in": [2]}}]});
    let (mut ps, mut hs) = (BTreeSet::new(), BTreeSet::new());
    involved(&c, "", 0, &mut ps, &mut hs); // Aries lagna: lord of 9 = Jupiter
    assert_eq!(ps.into_iter().collect::<Vec<_>>(), ["jupiter", "mars", "moon", "venus"]); // moon: counted from it
    assert_eq!(hs.into_iter().collect::<Vec<_>>(), [1, 4, 7, 9, 10]);
}

/// Writes real bridge output for the Dart widget tests and screenshots: `cargo test -- --ignored dump_samples`.
#[test]
#[ignore]
fn dump_samples() {
    let b = |y, m, d, h, lat, lon| Birth { year: y, month: m, day: d, hour_ut: h, lat, lon };
    let rules = chart_rules(
        b(1985, 3, 14, 4.5, 28.61, 77.21),
        RulesOptions {
            sex: Some("male".into()),
            karaka_scheme: "8".into(),
            upapada_rule: "a12".into(),
            ayanamsa: "lahiri".into(),
            true_node: false,
        },
    )
    .unwrap();
    let st = |s: &RuleStatus| match s {
        RuleStatus::Fired => "fired",
        RuleStatus::NotFired => "notFired",
        RuleStatus::NotComputable => "notComputable",
        RuleStatus::Needs => "needs",
    };
    // every rule present or waiting on `needs`, and one in 40 of the rest (keeps the fixture small)
    let rules: Vec<Value> = rules.iter().enumerate().filter(|(i, r)| !matches!(r.status, RuleStatus::NotFired) || i % 40 == 0)
        .map(|(_, r)| json!({"id": r.id, "reading": r.reading, "name": r.name, "group": r.group,
        "classical": r.classical, "primary": r.primary, "verified": r.verified, "sensitive": r.sensitive, "broad": r.broad,
        "partial": r.partial, "needs": r.needs, "sources": r.sources.iter().map(|s| [&s.book, &s.reference]).collect::<Vec<_>>(),
        "text": r.text, "note": r.note, "status": st(&r.status), "reason": r.reason, "planets": r.planets, "houses": r.houses})).collect();
    let m =
        match_charts(b(1985, 3, 14, 4.5, 28.61, 77.21), b(1988, 11, 2, 13.25, 19.07, 72.88), "lahiri".into()).unwrap();
    let mo = |x: &MoonInfo| json!([x.sign, x.nakshatra, x.pada]);
    let man = |x: &Option<ManglikInfo>| {
        x.as_ref().map(|x| json!([x.house, x.in_houses, x.benefic_relief, x.present, x.variant_no_lagna]))
    };
    let mj = json!({"moons": [mo(&m.groom_moon), mo(&m.bride_moon)],
        "kootas": m.kootas.iter().map(|k| json!([k.id, k.groom, k.bride, k.points, k.max, k.source])).collect::<Vec<_>>(),
        "total": m.total, "auspicious": m.auspicious, "doshas": m.doshas.iter().map(|d| json!([d.dosha, d.cancellation])).collect::<Vec<_>>(),
        "notes": m.notes, "manglik": [man(&m.groom_manglik), man(&m.bride_manglik)], "manglik_flags": [m.manglik_cancelled, m.manglik_dosha],
        "dashakoota": m.dashakoota.iter().map(|d| json!([d.id, d.verdict, d.fault_ignored])).collect::<Vec<_>>(),
        "agreements": m.dashakoota_agreements, "pass": m.dashakoota_pass});
    let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../test/views/rules");
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("sample_rules.json"), serde_json::to_string(&rules).unwrap()).unwrap();
    std::fs::write(dir.join("sample_match.json"), serde_json::to_string_pretty(&mj).unwrap()).unwrap();
}

#[test]
fn avakhada_agrees_with_the_match_kootas() {
    for case in fixture("match.json").iter().take(10) {
        let g = birth(&case["groom"]);
        let jd_ut = core::julday(g.year, g.month, g.day, g.hour_ut);
        let a = avakhada(jd_ut, g.lat, g.lon, "lahiri".into()).unwrap();
        let m = match_charts(birth(&case["groom"]), birth(&case["groom"]), "lahiri".into()).unwrap();
        let row = |id: &str| a.rows.iter().find(|r| r.id == id).unwrap().en.clone();
        for k in ["varna", "yoni", "gana", "nadi"] {
            assert_eq!(row(k), m.kootas.iter().find(|x| x.id == k).unwrap().groom, "{k}");
        }
        assert_eq!((a.rows.len(), a.gaps.len()), (10, 2));
    }
}

#[test]
fn phal_is_the_reports() {
    // the report's test chart (2000-01-01 12:00 UT, Bengaluru), with sensitive readings, Raman and the true node
    let mut s = report_rs::model_spec("brief");
    s.phal_full = true; // the app shows every reading
    (
        s.lang,
        s.chart_style,
        s.jd_ut,
        s.lat,
        s.lon,
        s.ayanamsa,
        s.true_node,
        s.dasha_year,
        s.now_jd,
        s.include_sensitive,
    ) = (
        "en".into(),
        "north".into(),
        core::julday(2000, 1, 1, 12.0),
        13.0,
        77.58,
        "raman".into(),
        true,
        "saura".into(),
        core::julday(2026, 12, 7, 0.0),
        true,
    );
    let report = report_rs::build(s).unwrap().phal.unwrap();
    let o = RulesOptions {
        sex: None,
        karaka_scheme: "8".into(),
        upapada_rule: "a12".into(),
        ayanamsa: "raman".into(),
        true_node: true,
    };
    let app = chart_phal(
        Birth { year: 2000, month: 1, day: 1, hour_ut: 12.0, lat: 13.0, lon: 77.58 },
        o,
        core::julday(2026, 12, 7, 0.0),
        "saura".into(),
        None,
    )
    .unwrap();
    let ids = |g: &[String]| g.join(",");
    assert_eq!(
        app.iter()
            .map(|g| (
                g.kind.clone(),
                g.planet.clone(),
                g.house,
                ids(&g.readings.iter().map(|r| r.id.clone()).collect::<Vec<_>>())
            ))
            .collect::<Vec<_>>(),
        report
            .groups
            .iter()
            .map(|g| (
                g.kind.to_string(),
                g.planet.clone(),
                g.house,
                ids(&g.readings.iter().map(|r| r.id.clone()).collect::<Vec<_>>())
            ))
            .collect::<Vec<_>>()
    );
    assert!(
        app.iter().any(|g| g.kind == "antar" && g.current)
            && app.iter().any(|g| g.readings.iter().any(|r| r.sensitive))
    );
    assert!(chart_phal(
        Birth { year: 2000, month: 1, day: 1, hour_ut: 12.0, lat: 13.0, lon: 77.58 },
        RulesOptions {
            sex: None,
            karaka_scheme: "8".into(),
            upapada_rule: "a12".into(),
            ayanamsa: "x".into(),
            true_node: false
        },
        0.0,
        "saura".into(),
        None
    )
    .is_err());
}

/// Writes the Phal view's widget-test sample (the report's synthetic test chart): `cargo test -- --ignored dump_phal_sample`.
#[test]
#[ignore]
fn dump_phal_sample() {
    let o = RulesOptions {
        sex: None,
        karaka_scheme: "8".into(),
        upapada_rule: "a12".into(),
        ayanamsa: "lahiri".into(),
        true_node: false,
    };
    let g = chart_phal(
        Birth { year: 2000, month: 1, day: 1, hour_ut: 12.0, lat: 13.0, lon: 77.58 },
        o,
        core::julday(2026, 12, 7, 0.0),
        "saura".into(),
        None,
    )
    .unwrap();
    let r = |r: &PhalReading| {
        json!({"id": r.id, "topic": r.topic, "text": r.text, "textHi": r.text_hi, "hiDraft": r.hi_draft, "sensitive": r.sensitive, "sources": r.sources,
        "tone": r.tone, "reason": r.reason, "reasonHi": r.reason_hi})
    };
    let v: Vec<Value> = g.iter().map(|g| json!({"kind": g.kind, "planet": g.planet, "maha": g.maha, "house": g.house, "sign": g.sign,
        "lordHouse": g.lord_house, "nakshatra": g.nakshatra, "pada": g.pada, "startJd": g.start_jd, "endJd": g.end_jd, "current": g.current, "intro": g.intro.as_ref().map(r),
        "readings": g.readings.iter().map(r).collect::<Vec<_>>()})).collect();
    let p = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../test/views/rules/sample_phal.json");
    std::fs::write(p, serde_json::to_string(&v).unwrap()).unwrap();
}
