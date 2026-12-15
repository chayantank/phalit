use super::*;
use typst::layout::{Frame, FrameItem};

/// The fixed test chart: 2000-01-01 12:00 UT, Bengaluru.
pub fn spec(model: &str, lang: &str) -> Spec {
    Spec {
        lang: lang.into(), chart_style: "north".into(), serif: false, include_sensitive: false, include_broad: false,
        practice_name: "Acharya Demo Jyotish".into(), practice_title: "Jyotish Acharya".into(),
        practice_name_hi: "आचार्य डेमो ज्योतिष".into(), practice_title_hi: "ज्योतिषाचार्य".into(), practice_phone: "+91 00000 00000".into(),
        practice_email: "demo@example.invalid".into(), practice_website: "example.invalid".into(),
        practice_address: "Demo Nagar, Jaipur".into(), prepared_by: true,
        practice_logo: br##"<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40"><circle cx="20" cy="20" r="18" fill="#7a1f1f"/><circle cx="20" cy="20" r="8" fill="#f3e6e6"/></svg>"##.to_vec(), client_name: "Demo Native".into(), birth_local: "2000-01-01 17:30 IST (UTC+5:30)".into(),
        place: "Bengaluru, Karnataka, India".into(), sex: None, jd_ut: engine_rs::julday(2000, 1, 1, 12.0), lat: 13.0, lon: 77.58,
        tz: Some("Asia/Kolkata".into()), ayanamsa: "lahiri".into(), true_node: false, dasha_year: "saura".into(), now_jd: engine_rs::julday(2026, 12, 7, 0.0),
        generated_on: "07-12-2026".into(), ..model_spec(model)
    }
}

fn text(f: &Frame, out: &mut String) {
    for (_, it) in f.items() {
        match it {
            FrameItem::Group(g) => text(&g.frame, out),
            FrameItem::Text(t) => out.push_str(&t.text),
            _ => {}
        }
    }
}

fn doc_text(r: &Report) -> (usize, String) {
    let doc = report_world(r).unwrap().compile().unwrap();
    let mut s = String::new();
    doc.pages().iter().for_each(|p| text(&p.frame, &mut s));
    (doc.pages().len(), s)
}

#[test]
fn sample_template_renders_with_bundled_fonts_only() {
    assert_eq!(FONTS.1.len(), 12);
    let src = include_str!("../templates/sample.typ").to_string();
    assert!(render_pdf(src).unwrap().starts_with(b"%PDF-"));
}

#[test]
fn presets_render_in_english_and_hindi() {
    for lang in ["en", "hi", "ta"] {
        for style in ["north", "south", "east"] {
            let mut s = spec("brief", lang);
            s.chart_style = style.into();
            s.pages.retain(|p| p != "phal"); // the readings run to several pages of their own
            let (pages, txt) = doc_text(&build(s).unwrap());
            assert!((2..=4).contains(&pages), "brief {lang} {style}: {pages} pages");
            assert!(txt.contains("Demo Native"));
        }
        let (_, txt) = doc_text(&build(spec("technical", lang)).unwrap());
        assert!(txt.contains(&label("kp", lang)));
    }
    let (_, hi) = doc_text(&build(spec("brief", "hi")).unwrap());
    assert!(hi.contains("मिथुन") || hi.contains("लग्न"), "Hindi labels from the glossary");
}

#[test]
fn client_text_is_data_not_markup() {
    let hostile = r#"#set page(fill: red) ] [ #panic("pwned") $x$ \ *b* _i_ <l> @r // /* {"#;
    let mut s = spec("brief", "en");
    s.client_name = hostile.into();
    s.place = format!("]{hostile}");
    s.practice_name = "#import \"/data.json\" ]]".into();
    s.practice_phone = "#read(\"/etc/passwd\")".into();
    s.practice_title = "$x$ #panic()".into();
    let r = build(s).unwrap();
    let (_, txt) = doc_text(&r);
    for needle in [hostile, "#import \"/data.json\" ]]", "#read(\"/etc/passwd\")", "$x$ #panic()"] {
        let squashed: String = needle.split_whitespace().collect();
        assert!(txt.split_whitespace().collect::<String>().contains(&squashed), "literal text kept: {needle}");
    }
    assert!(render(&r).unwrap().starts_with(b"%PDF-"));
}

#[test]
fn client_brief_leaves_out_sensitive_and_broad_unless_ticked() {
    let tech = build(spec("technical", "en")).unwrap();
    let flagged = tech.yogas.iter().filter(|y| y.sensitive || y.broad).count();
    let brief = build(spec("brief", "en")).unwrap();
    assert!(brief.key_yogas.iter().all(|y| !y.sensitive && !y.broad));
    assert!(brief.key_yogas.len() <= 12 && brief.yogas_omitted == tech.yogas.len() - brief.key_yogas.len());
    assert!(flagged > 0, "the test chart should fire at least one flagged yoga");
    let mut s = spec("brief", "en");
    (s.include_sensitive, s.include_broad) = (true, true);
    let ticked = build(s).unwrap();
    assert!(ticked.key_yogas.len() == 12.min(tech.yogas.len()));
}

#[test]
fn preview_pages_match_the_pdf_and_ayanamsa_is_dms() {
    let r = build(spec("brief", "hi")).unwrap();
    let (pdf, pages) = render_with_pages(&r, 36.0).unwrap();
    let (n, txt) = doc_text(&r);
    assert_eq!(pages.len(), n);
    assert!(pdf.starts_with(b"%PDF-") && pages.iter().all(|p| p.starts_with(b"\x89PNG")));
    let want = format!("लाहिड़ी {}", dms(r.ayanamsa_value));
    assert!(want.ends_with('″') && txt.contains(&want), "ayanamsa in D°M′S″: {want}");
}

#[test]
fn hindi_report_is_hindi_without_developer_text() {
    for preset in ["brief", "technical"] {
        let r = build(spec(preset, "hi")).unwrap();
        let deva = |s: &str| s.chars().any(|c| ('\u{900}'..='\u{97f}').contains(&c));
        assert!(
            !r.yogas.is_empty() && r.yogas.iter().all(|y| !y.english && deva(&y.name) && deva(&y.text)),
            "name_hi/text_hi"
        );
        let (_, txt) = doc_text(&r);
        for bad in ["engine:", "ASSUMPTION", "pd_subha", "Yoga", "years", "whole sign"] {
            assert!(!txt.contains(bad), "{preset:?} hi has {bad:?}");
        }
        assert!(!txt.contains("प्रारूप"), "no draft notice by default");
        let mut on = spec(preset, "hi");
        on.draft_notice = true;
        assert!(doc_text(&build(on).unwrap()).1.contains("प्रारूप"), "the draft notice when asked for");
    }
    let (_, brief) = doc_text(&build(spec("brief", "en")).unwrap());
    assert!(!brief.contains("engine") && brief.contains("Calculation: Lahiri"), "no version line in the client brief");
}

#[test]
fn dasha_dates_are_local_dmy_and_spans_in_y_m_d() {
    use engine_rs::atlas;
    let r = build(spec("technical", "hi")).unwrap();
    assert_eq!(r.dashas.zone, "IST");
    let all: Vec<&Period> = r.dashas.periods.iter().flat_map(|m| std::iter::once(m).chain(&m.sub)).collect();
    // a boundary after 18:30 UT is the next day in India: the report gives the IST date
    let late = all
        .iter()
        .find(|p| {
            let h = (p.start_jd + 0.5).fract() * 24.0;
            h > 18.6 && h < 23.9
        })
        .expect("a late-UT boundary");
    let (y, m, d, ..) = atlas::ymdhms(atlas::utc_from_jd(late.start_jd) + 19800);
    assert_eq!(late.start, format!("{d:02}-{m:02}-{y:04}"));
    assert!(all.iter().all(|p| p.end.len() == 10 && p.end.as_bytes()[2] == b'-' && p.end.as_bytes()[5] == b'-'));
    let (_, txt) = doc_text(&r);
    assert!(txt.contains("मास") && !txt.contains(&format!("{:.2}", r.dashas.balance_years)), "balance as y m d");
    let mut ut = spec("brief", "en");
    ut.tz = None;
    assert_eq!(build(ut).unwrap().dashas.zone, "UT");
}

#[test]
fn zone_labels_and_citations_as_the_app_shows_them() {
    for (name, off, want) in [
        ("Asia/Kolkata (IST)", 19800, "IST"),
        ("Asia/Kolkata (+0630)", 23400, "UTC+06:30"),
        ("LMT (place longitude)", 18000, "LMT"),
        ("Indian Standard Time", 19800, "IST"),
        ("Bombay Time (municipal clocks)", 17000, "Bombay Time"),
        ("Europe/Paris", 3600, "UTC+01:00"),
    ] {
        assert_eq!(zone_abbr(name, off), want, "{name}");
    }
    assert_eq!(citation("Brihat Parashara Hora Shastra", "75.1-2"), "Brihat Parashara Hora Shastra 75.1-2");
    assert_eq!(citation("Phaladeepika", "6.5 (nodes: ASSUMPTION, to confirm)"), "Phaladeepika 6.5");
    assert_eq!(citation("Brihat Samhita", "68.1-2 (69.1-2 in Iyer's translation)"), "Brihat Samhita 68.1-2");
    assert_eq!(
        citation("Brihat Parashara Hora Shastra (Mishra numbering)", "32.13"),
        "Brihat Parashara Hora Shastra (Mishra numbering) 32.13"
    );
    assert_eq!(citation("B.V. Raman, Hindu Predictive Astrology", "ch. XIX p. 91"), "B.V. Raman ch. XIX p. 91");
    assert_eq!(citation("Adawal, Encyclopedia of Vedic Astrology: Yogas", "p. 94 (6.21)"), "Adawal p. 94 (6.21)");
    // Hindi book names where labels.yaml has them; the verse stays, other books as written
    assert_eq!(cite_in("Phaladeepika 26.3".into(), "hi"), "फलदीपिका 26.3");
    assert_eq!(cite_in("Brihat Parashara Hora Shastra 75.1-2".into(), "hi"), "बृहत् पाराशर होरा शास्त्र 75.1-2");
    assert_eq!(cite_in("Brihat Jataka 19.1".into(), "hi"), "बृहज्जातक 19.1");
    assert_eq!(cite_in("B.V. Raman ch. XIX p. 91".into(), "hi"), "बी.वी. रमन अ. XIX पृ. 91");
    assert_eq!(cite_in("B.V. Raman ch. XIV p. 12 item 3".into(), "hi"), "बी.वी. रमन अ. XIV पृ. 12 क्र. 3");
    assert_eq!(cite_in("B.V. Raman ch. XIX p. 91".into(), "en"), "B.V. Raman ch. XIX p. 91");
    assert_eq!(cite_in("B.V. Raman ch. XXII pp. 125-126".into(), "hi"), "बी.वी. रमन अ. XXII पृ. 125-126");
    assert_eq!(cite_in("Saravali 34.2".into(), "hi"), "सारावली 34.2");
    assert_eq!(cite_in("Brihat Samhita 68.1-2".into(), "hi"), "बृहत् संहिता 68.1-2");
    assert_eq!(cite_in("Jataka Parijata 7.10".into(), "hi"), "जातक पारिजात 7.10");
    assert_eq!(cite_in("Laghu Parashari v.12-14 (ch.3)".into(), "hi"), "लघु पाराशरी श्लो.12-14 (अ.3)");
    assert_eq!(
        cite_in("Brihat Parashara Hora Shastra (Mishra numbering) 32.13".into(), "hi"),
        "बृहत् पाराशर होरा शास्त्र (मिश्र क्रमांकन) 32.13"
    );
    assert_eq!(cite_in("Swiss Ephemeris".into(), "hi"), "Swiss Ephemeris"); // software keeps its name
    assert_eq!(cite_in("Phaladeepika 26.3".into(), "en"), "Phaladeepika 26.3");
}

/// A synthetic partner (not a real person): 1998-06-15 05:00 UT, Pune.
pub fn partner() -> Partner {
    Partner {
        name: "Demo Partner".into(),
        birth_local: "15-06-1998 10:30 IST".into(),
        place: "Pune, Maharashtra".into(),
        sex: Some("female".into()),
        jd_ut: engine_rs::julday(1998, 6, 15, 5.0),
        lat: 18.52,
        lon: 73.86,
    }
}

#[test]
fn every_model_renders_in_english_and_hindi_with_each_page() {
    for (model, _) in MODELS {
        for lang in ["en", "hi"] {
            let mut s = spec(model, lang);
            s.partner = Some(partner());
            let r = build(s).unwrap();
            let (pages, txt) = doc_text(&r);
            assert!(pages >= 1 && txt.contains("Demo Native"), "{model} {lang}");
            assert!(txt.contains(&label(&format!("title_{model}"), lang)), "{model} {lang}: title");
        }
    }
    // every page at once, in each paper, theme and black and white
    for (paper, theme, bw) in [("a4", "plain", false), ("us-letter", "traditional", false), ("a5", "saffron", true)] {
        let mut s = spec("technical", "hi");
        (s.paper, s.theme, s.bw, s.partner) = (paper.into(), theme.into(), bw, Some(partner()));
        s.pages = PAGES.iter().map(|p| p.to_string()).collect();
        (s.father, s.mother, s.gotra) = ("पिता नाम".into(), "माता नाम".into(), "कश्यप".into());
        let (_, txt) = doc_text(&build(s).unwrap());
        for k in
            ["avakhada", "panchang", "father", "gotra", "koota", "notes", "chandra", "bhava_chalit", "sandhi_start"]
        {
            assert!(txt.contains(&label(k, "hi")), "{paper} {theme}: {k}");
        }
        assert!(txt.contains("कश्यप"));
    }
}

#[test]
fn spec_is_checked() {
    let bad = |f: &dyn Fn(&mut Spec)| {
        let mut s = spec("brief", "en");
        f(&mut s);
        build(s).is_err()
    };
    assert!(bad(&|s| s.pages.push("nonsense".into())));
    assert!(bad(&|s| s.model = "x".into()));
    assert!(bad(&|s| s.paper = "a3".into()));
    assert!(bad(&|s| s.theme = "neon".into()));
    assert!(bad(&|s| s.pages.push("match".into())), "match without a partner");
}

#[test]
fn match_page_follows_the_engine() {
    let mut s = spec("match", "en");
    s.partner = Some(partner());
    let r = build(s).unwrap();
    let m = r.matching.as_ref().unwrap();
    assert!(m.native_is_groom, "female partner: the native is the groom");
    assert_eq!(m.kootas.len(), 8);
    assert_eq!(m.total, m.kootas.iter().map(|k| k.points).sum::<f64>());
    assert!(m.kootas.iter().all(|k| k.points <= k.max));
    // the same answer as the engine called directly with the two charts
    let sc = |jd, lat, lon| {
        let c = engine_rs::chart(jd, lat, lon, engine_rs::Ayanamsa::Lahiri).unwrap();
        let p = |l: f64| engine_rs::jaimini::Pos { sign: (l / 30.0) as usize % 12, deg: l.rem_euclid(30.0) };
        engine_rs::jaimini::SChart {
            lagna: p(c.cusps[0].lon),
            planets: c.planets.iter().map(|b| (b.name, p(b.lon))).collect(),
        }
    };
    let p = partner();
    let e = engine_rs::matchmaking::match_charts(&sc(r.spec.jd_ut, 13.0, 77.58), &sc(p.jd_ut, p.lat, p.lon));
    assert_eq!(e.total, m.total);
    let (_, txt) = doc_text(&r);
    assert!(txt.contains("/ 36") && txt.contains("Demo Partner") && txt.contains("Muhurta Chintamani"));
    let mut s = spec("match", "en");
    s.sex = Some("female".into());
    s.partner = Some(Partner { sex: Some("male".into()), ..partner() });
    assert!(!build(s).unwrap().matching.unwrap().native_is_groom);
}

#[test]
fn round1b_pdf_nits() {
    let r = build(spec("technical", "hi")).unwrap();
    // one citation once
    assert!(r.yogas.iter().all(|y| y.sources.iter().enumerate().all(|(i, s)| !y.sources[..i].contains(s))));
    let (_, txt) = doc_text(&r);
    assert!(!txt.contains("(PD "), "PD spelled out in titles");
    // mean nodes are not marked retrograde
    assert!(
        !txt.contains("राहु व") && txt.contains("शनि व") == r.planets[6].retro,
        "℞ as on screen: the letter after the name"
    );
    // the client list opens with what is good
    let b = build(spec("brief", "en")).unwrap();
    let first_bad = b.key_yogas.iter().position(|y| y.affliction).unwrap_or(b.key_yogas.len());
    assert!(b.key_yogas[first_bad..].iter().all(|y| y.affliction));
}

/// A glyph the bundled fonts lack (Typst's .notdef, id 0: a box in the PDF).
fn tofu(f: &Frame) -> Vec<String> {
    f.items()
        .flat_map(|(_, it)| match it {
            FrameItem::Group(g) => tofu(&g.frame),
            FrameItem::Text(t) if t.glyphs.iter().any(|g| g.id == 0) => vec![t.text.to_string()],
            _ => vec![],
        })
        .collect()
}

#[test]
fn ux_r2_batch_e_markers() {
    for (model, _) in MODELS {
        for lang in ["en", "hi"] {
            let mut s = spec(model, lang);
            s.partner = Some(partner());
            let doc = report_world(&build(s).unwrap()).unwrap().compile().unwrap();
            let bad: Vec<_> = doc.pages().iter().flat_map(|p| tofu(&p.frame)).collect();
            assert!(bad.is_empty(), "{model} {lang}: no glyph for {bad:?}");
        }
    }
    let r = build(spec("technical", "en")).unwrap();
    let (_, txt) = doc_text(&r);
    assert!(txt.contains("Saturn ℞") && !txt.contains("(R)"), "℞ in the planet cell");
    assert!(txt.contains("Sa–Su"), "the running chain as on screen");
    // the running period is marked once per level: chain, mahadasha, antardasha (not the maha's first antar too)
    let mut s = spec("technical", "en");
    s.pages = vec!["dasha_table".into()];
    assert_eq!(doc_text(&build(s).unwrap()).1.matches("now").count(), 3);
    assert!(!txt.contains(" | ") && !r.kp.strong.is_empty(), "KP levels in their own columns, blank when empty");
    assert!(txt.contains("4 · Lord") && txt.contains("Nais.") && txt.contains("D2, D30"));
    let mut s = spec("brief", "en");
    s.pages = vec!["dasha_current".into()];
    let brief = doc_text(&build(s).unwrap()).1;
    assert!(brief.contains("From – to") && brief.matches("now").count() == 2, "the brief's antardashas as a table");
}

#[test]
fn typed_zone_prints_dates_on_its_offset() {
    let mut s = spec("technical", "en");
    (s.tz, s.offset_s) = (None, Some(19800));
    let r = build(s).unwrap();
    assert_eq!(r.dashas.zone, "UTC+05:30");
    let mut s = spec("technical", "en");
    s.tz = Some("manual".into()); // the app's typed-zone marker is not an IANA zone: the offset still wins over UT
    s.offset_s = Some(19800);
    assert_eq!(build(s).unwrap().dashas.zone, "UTC+05:30");
}

#[test]
fn shadbala_ashtakavarga_and_yogas_follow_the_charts_ayanamsa_and_node() {
    use engine_rs::{Ayanamsa, ashtakavarga as av, shadbala as sb};
    let a = build(spec("technical", "en")).unwrap();
    let mut s = spec("technical", "en");
    (s.ayanamsa, s.true_node) = ("raman".into(), true);
    let b = build(s.clone()).unwrap();
    let signs = av::chart_signs(s.jd_ut, s.lat, s.lon, Ayanamsa::Raman).unwrap();
    assert_eq!(b.ashtakavarga.sav, av::sav(&signs, "bphs").unwrap());
    let sc = sb::chart_with(s.jd_ut, s.lat, s.lon, "surya_siddhanta", Ayanamsa::Raman, true).unwrap();
    let st = sb::shadbala(&sc, &Default::default());
    assert_eq!(b.shadbala.iter().map(|x| x.total).collect::<Vec<_>>(), st.iter().map(|x| x.total).collect::<Vec<_>>());
    assert_ne!(a.shadbala[0].total, b.shadbala[0].total, "Raman moves the Sun's sthana and kala parts");
    let prov = |r: &Report, k: &str| r.provenance.items.iter().find(|x| x.0 == k).unwrap().2.clone();
    assert!(prov(&b, "shadbala").contains("Raman") && prov(&b, "ashtakavarga").contains("Raman"));
    assert_eq!(
        prov(&a, "shadbala"),
        "Brihat Parashara Hora Shastra 27; Lahiri; cheshta by Surya Siddhanta",
        "the default text as before"
    );
}

#[test]
fn bhava_chalit_page_places_planets_by_sripati_bhava() {
    for lang in ["en", "hi"] {
        for style in ["north", "south", "east"] {
            let mut s = spec("brief", lang);
            (s.chart_style, s.pages) = (style.into(), vec!["bhava_chalit".into()]);
            let r = build(s.clone()).unwrap();
            let ch = r.bhava_chalit.as_ref().unwrap();
            let (m, sd) = engine_rs::shadbala::sripati(s.jd_ut, s.lat, s.lon, engine_rs::Ayanamsa::Lahiri).unwrap();
            assert_eq!((ch.madhyas.as_slice(), ch.sandhis.as_slice(), ch.bhavas[0]), (m.as_slice(), sd.as_slice(), 1));
            assert_eq!(ch.madhya_signs[0], r.lagna.sign);
            for (i, p) in r.planets.iter().enumerate() {
                assert_eq!(ch.bhavas[i + 1], engine_rs::shadbala::bhava_of(p.lon, &sd));
            }
            let (pages, txt) = doc_text(&r);
            assert_eq!(pages, 1, "{lang} {style}");
            for k in ["bhava_chalit", "madhya", "sandhi_start"] {
                assert!(txt.contains(&label(k, lang)), "{lang} {style}: {k}");
            }
        }
    }
    assert!(build(spec("brief", "en")).unwrap().bhava_chalit.is_none(), "computed only for its page");
}

/// The text of each page, whitespace removed (Typst splits runs where fonts change).
fn page_texts(r: &Report) -> Vec<String> {
    let doc = report_world(r).unwrap().compile().unwrap();
    doc.pages()
        .iter()
        .map(|p| {
            let mut s = String::new();
            text(&p.frame, &mut s);
            s.split_whitespace().collect()
        })
        .collect()
}
fn has(page: &str, want: &str) -> bool {
    page.contains(&want.split_whitespace().collect::<String>())
}

/// The test spec with only a practice name (blank = none at all): no other field, no logo, no closing block.
fn practice(model: &str, lang: &str, name: &str) -> Spec {
    Spec {
        practice_name: name.into(),
        practice_title: "".into(),
        practice_name_hi: "".into(),
        practice_title_hi: "".into(),
        practice_phone: "".into(),
        practice_email: "".into(),
        practice_website: "".into(),
        practice_address: "".into(),
        practice_logo: vec![],
        prepared_by: false,
        ..spec(model, lang)
    }
}

#[test]
fn letterhead_running_header_footer_and_closing_with_every_field() {
    for paper in ["a4", "us-letter", "a5"] {
        let mut s = spec("technical", "en");
        s.paper = paper.into();
        let p = page_texts(&build(s).unwrap());
        let n = p.len();
        assert!(n >= 3, "{paper}");
        for want in [
            "Acharya Demo Jyotish",
            "Jyotish Acharya",
            "+91 00000 00000 · demo@example.invalid · example.invalid",
            "Demo Nagar, Jaipur",
            &format!("Page 1 of {n}"),
            "Report date: 07-12-2026",
        ] {
            assert!(has(&p[0], want), "{paper} page 1: {want}");
        }
        for (i, page) in p.iter().enumerate().skip(1) {
            assert!(has(page, "Acharya Demo Jyotish · Jyotish Acharya · +91 00000 00000"), "{paper} footer {i}");
            assert!(
                has(page, &format!("Page {} of {n}", i + 1)) && has(page, "© GeoNames") && !has(page, "Demo Nagar")
            );
        }
        assert!(has(&p[n - 1], "Prepared by Acharya Demo Jyotish, Jyotish Acharya"), "{paper}: closing block");
    }
}

#[test]
fn practice_with_only_a_name_and_with_none() {
    let p = page_texts(&build(practice("brief", "en", "Acharya Demo Jyotish")).unwrap());
    assert!(has(&p[0], "Acharya Demo Jyotish") && !p.iter().any(|x| x.contains("··")));
    assert!(
        p.iter().skip(1).all(|x| has(x, "Acharya Demo Jyotish") && !x.contains("Jyotish·")),
        "the name alone in the footer"
    );
    assert!(!p.iter().any(|x| has(x, "Prepared by")));
    // no practice at all: the report still has its title, page numbers, date and attribution
    for lang in ["en", "hi"] {
        let r = build(practice("traditional", lang, "")).unwrap();
        let p = page_texts(&r);
        assert!(has(&p[0], &label("title_traditional", lang)) && p.iter().all(|x| has(x, "GeoNames")));
        let date = format!("{}: 07-12-2026", label("generated", lang));
        assert!(p.iter().all(|x| has(x, &date)), "{lang}: the date where the name would be");
        assert!(render(&r).unwrap().starts_with(b"%PDF-"));
    }
    // the closing block needs a name
    let mut s = practice("brief", "en", "");
    s.prepared_by = true;
    assert!(!page_texts(&build(s).unwrap()).iter().any(|x| has(x, "Prepared by")));
}

#[test]
fn hindi_reports_use_the_hindi_name_and_title_when_given() {
    let p = page_texts(&build(spec("brief", "hi")).unwrap());
    let n = p.len();
    assert!(
        has(&p[0], "आचार्य डेमो ज्योतिष")
            && has(&p[0], "ज्योतिषाचार्य")
            && !p.iter().any(|x| has(x, "Acharya Demo Jyotish"))
    );
    assert!(has(&p[0], &format!("पृष्ठ 1 / {n}")) && has(&p[n - 1], "तैयारकर्ता: आचार्य डेमो ज्योतिष, ज्योतिषाचार्य"));
    // no Hindi name: the English one
    let mut s = spec("brief", "hi");
    (s.practice_name_hi, s.practice_title_hi) = (String::new(), String::new());
    let p = page_texts(&build(s).unwrap());
    assert!(has(&p[0], "Acharya Demo Jyotish") && has(&p[0], "Jyotish Acharya"));
    // English reports never print the Hindi ones; shaping: no missing glyph in the Hindi letterhead (conjuncts)
    assert!(!page_texts(&build(spec("brief", "en")).unwrap()).iter().any(|x| x.contains("ज्योतिष")));
    let doc = report_world(&build(spec("traditional", "hi")).unwrap()).unwrap().compile().unwrap();
    assert!(doc.pages().iter().all(|p| tofu(&p.frame).is_empty()));
}

/// The right edge of the furthest text on a frame (groups offset; the templates do not scale text).
fn max_right(f: &Frame, x0: f64) -> f64 {
    f.items()
        .map(|(pos, it)| match it {
            FrameItem::Group(g) => max_right(&g.frame, x0 + pos.x.to_pt()),
            FrameItem::Text(t) => x0 + pos.x.to_pt() + t.width().to_pt(),
            _ => 0.0,
        })
        .fold(0.0, f64::max)
}

#[test]
fn long_practice_names_wrap_inside_the_page() {
    for (lang, paper) in [("en", "a4"), ("hi", "a5"), ("en", "a5")] {
        let mut s = spec("brief", lang);
        s.paper = paper.into();
        s.practice_name =
            "Acharya Demo Jyotish Kendra and Research Institute of Vedic Astrology, Vastu and Gemmology".into();
        s.practice_name_hi = "आचार्य डेमो ज्योतिष केंद्र एवं वैदिक ज्योतिष, वास्तु तथा रत्न विज्ञान अनुसंधान संस्थान".into();
        s.practice_title =
            "Jyotish Acharya, Jyotish Visharad, M.A. (Jyotish), Member of the Demo Council of Astrologers".into();
        s.practice_address =
            "Plot 0, Demo Colony, Near the Demo Temple, Demo Nagar, Jaipur, Rajasthan 000000, India".into();
        let doc = report_world(&build(s).unwrap()).unwrap().compile().unwrap();
        for p in doc.pages() {
            let m = if paper == "a5" { 1.2 } else { 1.8 } / 2.54 * 72.0;
            // 2.5 pt: a justified line's run can end a hair past the margin (Typst hangs a closing comma into it)
            assert!(
                max_right(&p.frame, 0.0) <= p.frame.width().to_pt() - m + 2.5,
                "{lang} {paper}: text past the margin"
            );
        }
    }
}

/// Every text fill, as Debug strings ("Luma" for black and greys).
fn fills(f: &Frame, out: &mut Vec<String>) {
    for (_, it) in f.items() {
        match it {
            FrameItem::Group(g) => fills(&g.frame, out),
            FrameItem::Text(t) => out.push(format!("{:?}", t.fill)),
            _ => {}
        }
    }
}

#[test]
fn black_and_white_letterhead_has_no_colour() {
    for theme in ["plain", "traditional", "saffron"] {
        for bw in [true, false] {
            let mut s = spec("traditional", "hi");
            (s.theme, s.bw) = (theme.into(), bw);
            s.practice_wordmark = WORDMARK_SVG.to_vec(); // printed as uploaded (an image, not text): nothing else changes
            let doc = report_world(&build(s).unwrap()).unwrap().compile().unwrap();
            let mut f = vec![];
            doc.pages().iter().for_each(|p| fills(&p.frame, &mut f));
            assert_eq!(f.iter().any(|x| !x.contains("Luma")), !bw, "{theme} bw={bw}");
        }
    }
}

#[test]
fn signature_image_replaces_the_line() {
    let mut s = spec("brief", "en");
    s.practice_signature = br##"<svg xmlns="http://www.w3.org/2000/svg" width="120" height="40"><path d="M5 30 C 30 0, 60 40, 115 10" stroke="#000" fill="none"/></svg>"##.to_vec();
    let r = build(s).unwrap();
    assert!(r.has_signature && render(&r).unwrap().starts_with(b"%PDF-"));
}

/// A placeholder wordmark (no name in it): a wide SVG, or a wide PNG drawn by Typst.
const WORDMARK_SVG: &[u8] = br##"<svg xmlns="http://www.w3.org/2000/svg" width="300" height="60"><rect width="300" height="60" fill="#7a1f1f"/><circle cx="30" cy="30" r="20" fill="#f3e6e6"/></svg>"##;
fn wordmark_png(width: f64) -> Vec<u8> {
    let src = format!(
        "#set page(width: {width}pt, height: 60pt, margin: 0pt, fill: rgb(\"#7a1f1f\"))\n#circle(radius: 20pt, fill: white)"
    );
    let doc = ReportWorld::new(src, vec![]).compile().unwrap();
    let opts = typst_render::RenderOptions { pixel_per_pt: typst::utils::Scalar::new(1.0), render_bleed: false };
    typst_render::render(&doc.pages()[0], &opts).encode_png().unwrap()
}

/// Every image on a frame: (width, height) in pt.
fn images(f: &Frame, out: &mut Vec<(f64, f64)>) {
    for (_, it) in f.items() {
        match it {
            FrameItem::Group(g) => images(&g.frame, out),
            FrameItem::Image(_, size, _) => out.push((size.x.to_pt(), size.y.to_pt())),
            _ => {}
        }
    }
}

#[test]
fn wordmark_replaces_logo_and_name_in_the_first_page_letterhead() {
    let mm = 72.0 / 25.4;
    for (lang, paper, bw, mark) in [
        ("en", "a4", false, WORDMARK_SVG.to_vec()),
        ("hi", "a5", true, wordmark_png(300.0)),
        ("en", "us-letter", true, wordmark_png(300.0)),
        ("hi", "a4", false, WORDMARK_SVG.to_vec()),
    ] {
        let mut s = spec("brief", lang);
        (s.paper, s.bw, s.practice_wordmark) = (paper.into(), bw, mark);
        let r = build(s).unwrap();
        assert!(r.has_wordmark && render(&r).unwrap().starts_with(b"%PDF-"));
        let p = page_texts(&r);
        let (name, title) = if lang == "hi" {
            ("आचार्य डेमो ज्योतिष", "ज्योतिषाचार्य")
        } else {
            ("Acharya Demo Jyotish", "Jyotish Acharya")
        };
        assert!(!has(&p[0], name), "{lang} {paper}: the name is in the wordmark, not printed again");
        for want in [title, "+91 00000 00000 · demo@example.invalid · example.invalid", "Demo Nagar, Jaipur"] {
            assert!(has(&p[0], want), "{lang} {paper}: {want} under the wordmark");
        }
        assert!(p.iter().skip(1).all(|x| has(x, name)), "{lang} {paper}: the running header keeps the name");
        assert!(has(&p[p.len() - 1], name), "{lang} {paper}: Prepared by keeps the name");
        // page 1: the wordmark at its height, no logo beside it
        let doc = report_world(&r).unwrap().compile().unwrap();
        let mut im = vec![];
        images(&doc.pages()[0].frame, &mut im);
        let h = if paper == "a5" { 16.0 } else { 19.0 } * mm;
        assert!(im.iter().any(|&(w, y)| (y - h).abs() < 0.5 && (w / y - 5.0).abs() < 0.05), "{lang} {paper}: {im:?}");
        assert!(!im.iter().any(|&(w, y)| (w - y).abs() < 0.5 && y > 30.0), "{lang} {paper}: no logo beside it: {im:?}");
    }
    // a very wide wordmark narrows to the text column (aspect kept); only a wordmark, no name: still a letterhead
    let mut s = practice("brief", "en", "");
    s.practice_wordmark = wordmark_png(3000.0);
    let r = build(s).unwrap();
    let doc = report_world(&r).unwrap().compile().unwrap();
    let mut im = vec![];
    images(&doc.pages()[0].frame, &mut im);
    let column = doc.pages()[0].frame.width().to_pt() - 2.0 * 1.8 * 72.0 / 2.54;
    assert!(im.iter().any(|&(w, y)| (w - column).abs() < 0.5 && (w / y - 50.0).abs() < 0.5), "{im:?}");
    assert!(!page_texts(&r).iter().any(|x| has(x, "Prepared by")), "the closing block still needs a name");
}

/// A synthetic chart: Aries lagna, the Sun in Capricorn (10th), Saturn (10th lord) in Aries (1st), Jupiter exalted
/// in Cancer (4th); the Jupiter mahadasha with its Saturn antardasha running, then Mercury's.
fn phal_chart() -> (engine_rs::rules::RChart, Vec<engine_rs::dasha::Period>) {
    use engine_rs::{dasha::Period, jaimini::Pos};
    let at = |sign, deg| Pos { sign, deg };
    let planets = [
        ("sun", 9),
        ("moon", 6),
        ("mars", 4),
        ("mercury", 8),
        ("jupiter", 3),
        ("venus", 10),
        ("saturn", 0),
        ("rahu", 2),
        ("ketu", 8),
    ];
    let rc = engine_rs::rules::RChart {
        lagna: Some(at(0, 10.0)),
        planets: planets
            .iter()
            .map(|&(p, s)| (engine_rs::PLANETS.iter().find(|x| **x == p).copied().unwrap(), at(s, 15.0), Some(1.0)))
            .collect(),
        ..Default::default()
    };
    let p = |lord, start: f64, end: f64, sub| Period { lord, level: 0, years: 0.0, start_jd: start, end_jd: end, sub };
    let antars = vec![
        p("jupiter", 0.0, 10.0, vec![]),
        p("saturn", 10.0, 20.0, vec![]),
        p("mercury", 20.0, 30.0, vec![]),
        p("ketu", 30.0, 40.0, vec![]),
    ];
    (rc, vec![p("jupiter", 0.0, 40.0, antars), p("saturn", 40.0, 80.0, vec![p("saturn", 40.0, 80.0, vec![])])])
}

#[test]
fn phal_content_loads_and_a_synthetic_chart_fires_the_expected_readings() {
    assert_eq!(phal::phal_rules().len(), 1218, "content/phal entries");
    let (rc, periods) = phal_chart();
    let ph = phal::phal(&rc, &periods, 15.0, 2, &|jd| format!("d{jd}"), None).unwrap();
    let ids = |kind: &str, who: &str| {
        ph.groups
            .iter()
            .filter(|g| g.kind == kind && (g.planet == who || who.is_empty()))
            .flat_map(|g| g.readings.iter().map(|r| r.id.clone()))
            .collect::<Vec<_>>()
    };
    assert_eq!(ph.not_computable, 0);
    assert!(ids("lagna", "").contains(&"phal_lagna_aries".into()));
    assert!(
        ids("planet", "sun").contains(&"phal_gb_sun_10".into())
            && ids("planet", "sun").contains(&"phal_gr_sun_capricorn".into())
    );
    assert!(ids("planet", "sun").iter().all(|i| i.starts_with("phal_gb_sun_") || i.starts_with("phal_gr_sun_")));
    let tenth = ph.groups.iter().find(|g| g.kind == "house" && g.house == 10).unwrap();
    assert_eq!((tenth.planet.as_str(), tenth.lord_house, tenth.sign), ("saturn", 1, 9));
    assert_eq!(tenth.intro.as_ref().unwrap().id, "phal_bk_10");
    assert!(
        tenth.readings.iter().any(|r| r.id == "phal_bh_10_1")
            && tenth.readings.iter().all(|r| r.id.starts_with("phal_bh_10_"))
    );
    // dasha: the Jupiter mahadasha (its general entry, well placed: exalted in a kendra), the running Saturn antardasha,
    // then the next two (Mercury, Ketu) without the intro
    let maha = ids("maha", "jupiter");
    assert!(maha.contains(&"phal_dm_jupiter_general".into()) && maha.contains(&"phal_dm_any_well_placed".into()));
    assert!(!maha.contains(&"phal_dm_any_ill_placed".into()) && maha.iter().all(|i| !i.starts_with("phal_dm_s")));
    let antar: Vec<_> = ph.groups.iter().filter(|g| g.kind == "antar").collect();
    assert_eq!(
        antar.iter().map(|g| (g.maha.as_str(), g.planet.as_str(), g.current, g.intro.is_some())).collect::<Vec<_>>(),
        [("jupiter", "saturn", true, true), ("jupiter", "mercury", false, false), ("jupiter", "ketu", false, false)]
    );
    assert_eq!((antar[0].start.as_str(), antar[0].end.as_str()), ("d10", "d20"));
    let a0: Vec<&str> = antar[0].readings.iter().map(|r| r.id.as_str()).collect();
    assert!(
        a0.contains(&"phal_da_jupiter_saturn_general")
            && a0.iter().all(|i| i.starts_with("phal_da_jupiter_saturn_") || i.starts_with("phal_da_any_")),
        "{a0:?}"
    );
    assert!(antar[1].readings.iter().any(|r| r.id == "phal_da_jupiter_mercury_general"));
    // every bound condition was evaluated: a placeholder never reaches the engine (it would fail as an unknown planet)
    for m in engine_rs::PLANETS {
        let (rc, _) = phal_chart();
        let ps = vec![engine_rs::dasha::Period {
            lord: m,
            level: 0,
            years: 0.0,
            start_jd: 0.0,
            end_jd: 90.0,
            sub: engine_rs::PLANETS
                .iter()
                .enumerate()
                .map(|(i, a)| engine_rs::dasha::Period {
                    lord: a,
                    level: 1,
                    years: 0.0,
                    start_jd: i as f64 * 10.0,
                    end_jd: i as f64 * 10.0 + 10.0,
                    sub: vec![],
                })
                .collect(),
        }];
        for now in 0..9 {
            phal::phal(&rc, &ps, now as f64 * 10.0 + 5.0, 0, &|_| String::new(), None).unwrap();
        }
    }
}

/// phal_chart with the Moon at `deg` of `sign`.
fn phal_chart_moon(sign: usize, deg: f64) -> engine_rs::rules::RChart {
    let (mut rc, _) = phal_chart();
    rc.planets.iter_mut().find(|x| x.0 == "moon").unwrap().1 = engine_rs::jaimini::Pos { sign, deg };
    rc
}

#[test]
fn phal_janma_nakshatra_by_the_moons_degree_with_its_pada() {
    let nk = |rc: &engine_rs::rules::RChart| {
        let ph = phal::phal(rc, &[], 0.0, 0, &|_| String::new(), None).unwrap();
        let g = ph.groups[1].clone();
        assert_eq!((g.kind, ph.groups[0].kind), ("nakshatra", "lagna"), "right after the lagna");
        assert!(g.readings.iter().all(|r| r.reason.is_empty() && r.reason_hi.is_empty()), "the heading says it");
        (g.nakshatra, g.pada, g.readings.iter().map(|r| r.id.clone()).collect::<Vec<_>>())
    };
    let ids = |v: &[&str]| v.iter().map(|x| x.to_string()).collect::<Vec<_>>();
    // the synthetic chart: the Moon at 15 Libra = 195 deg, Swati (186 40' - 200) pada 3 (193 20' - 196 40')
    assert_eq!(nk(&phal_chart().0), (14, 3, ids(&["phal_nk_swati"])));
    // 13 20' Aries starts Bharani, 26 40' Krittika (pada 1, with their sensitive companions); just before: the last pada
    assert_eq!(nk(&phal_chart_moon(0, 40.0 / 3.0)), (1, 1, ids(&["phal_nk_bharani", "phal_nk_bharani_sens"])));
    assert_eq!(nk(&phal_chart_moon(0, 40.0 / 3.0 - 1e-6)), (0, 4, ids(&["phal_nk_ashvini"])));
    assert_eq!(nk(&phal_chart_moon(0, 80.0 / 3.0)), (2, 1, ids(&["phal_nk_krittika", "phal_nk_krittika_sens"])));
    assert_eq!(nk(&phal_chart_moon(0, 80.0 / 3.0 - 1e-6)), (1, 4, ids(&["phal_nk_bharani", "phal_nk_bharani_sens"])));
    // Krittika crosses into Taurus: 9.99 Taurus is still Krittika, 10 Taurus Rohini
    assert_eq!(nk(&phal_chart_moon(1, 9.99)).0, 2);
    assert_eq!(nk(&phal_chart_moon(1, 10.0)).0, 3);
    // every star, in its middle, fires exactly its own entry (and its sensitive companion), the same star as the
    // heading's (engine lords); at the first degree only the Aries boundaries above are float-exact (lon = degree)
    let stars: Vec<String> = phal::phal_rules()
        .iter()
        .filter_map(|r| r["id"].as_str())
        .filter(|i| i.starts_with("phal_nk_") && !i.ends_with("_sens"))
        .map(String::from)
        .collect();
    for i in 0..27u8 {
        let l = (i as f64 + 0.5) * 40.0 / 3.0;
        let (n, _, got) = nk(&phal_chart_moon((l / 30.0) as usize, l % 30.0));
        assert_eq!(n, i, "{l}");
        assert_eq!(got.iter().filter(|x| !x.ends_with("_sens")).collect::<Vec<_>>(), [&stars[i as usize]], "{l}");
    }
}

/// Transits from the natal Moon: the gochar groups at a date are transits.rs's rows (Lahiri, mean node).
fn gochar_rows(rc: &engine_rs::rules::RChart, jd: f64) -> Vec<engine_rs::transits::Row> {
    let s = |p: &str| rc.planets.iter().find(|x| x.0 == p).unwrap().1.sign;
    let mut natal = [rc.lagna.unwrap().sign; 8];
    for (i, p) in engine_rs::PLANETS[..7].iter().enumerate() {
        natal[i] = s(p)
    }
    engine_rs::transits::transits(&natal, jd, engine_rs::Ayanamsa::Lahiri, false, "bphs", "pd").unwrap()
}

fn gochar(rc: &engine_rs::rules::RChart, jd: f64) -> Vec<phal::Group> {
    phal::phal(rc, &[], jd, 0, &|jd| format!("d{jd:.2}"), Some((engine_rs::Ayanamsa::Lahiri, false)))
        .unwrap()
        .groups
        .into_iter()
        .filter(|g| g.kind == "gochar")
        .collect()
}

#[test]
fn phal_gochar_is_the_transits_from_the_moon_slow_planets_first() {
    let jd = engine_rs::julday(2026, 12, 7, 0.0);
    let rc = phal_chart().0;
    let (rows, gs) = (gochar_rows(&rc, jd), gochar(&rc, jd));
    assert_eq!(
        gs.iter().map(|g| g.planet.as_str()).collect::<Vec<_>>(),
        ["saturn", "rahu", "ketu", "jupiter", "sun", "moon", "mars", "mercury", "venus"]
    );
    assert_eq!(gs[0].intro.as_ref().unwrap().id, "phal_go_intro");
    assert!(gs[1..].iter().all(|g| g.intro.is_none()));
    for g in &gs {
        let b = engine_rs::PLANETS.iter().position(|p| *p == g.planet).unwrap();
        assert_eq!((g.house, g.sign as usize), (rows[b].g.house, rows[b].sign), "{}", g.planet);
        let main = g.readings.iter().find(|r| r.id == format!("phal_go_{}_{}", g.planet, g.house)).unwrap();
        assert!(main.reason.contains("from your Moon") && !main.reason_hi.is_empty(), "{}", main.reason);
        // until it leaves the sign: still in it just before, out of it just after
        let sid =
            |t: f64| (engine_rs::transits::sidereal_lon(b, t, engine_rs::Ayanamsa::Lahiri).unwrap() / 30.0) as usize;
        assert!(
            g.end_jd > jd && sid(g.end_jd - 1e-3) == rows[b].sign && sid(g.end_jd + 1e-3) != rows[b].sign,
            "{}",
            g.planet
        );
        assert_eq!((g.start.clone(), g.end.clone()), (format!("d{jd:.2}"), format!("d{:.2}", g.end_jd)));
        assert!(g.readings.iter().all(|r| r.id.starts_with("phal_go_")));
    }
    // Saturn in Pisces on 2026-12-07; the chart's Moon is in Libra, so Pisces is the 6th
    assert_eq!(
        gs[0].readings.iter().find(|r| r.id == "phal_go_saturn_6").unwrap().reason,
        "Saturn transits Pisces, the 6th from your Moon"
    );
}

#[test]
fn phal_sade_sati_and_dhaiya_exactly_when_saturn_is_there() {
    let jd = engine_rs::julday(2026, 12, 7, 0.0);
    for moon in 0..12 {
        let rc = phal_chart_moon(moon, 15.0);
        let h = gochar_rows(&rc, jd)[6].g.house;
        let sat = gochar(&rc, jd).into_iter().find(|g| g.planet == "saturn").unwrap();
        let has = |id: &str| sat.readings.iter().find(|r| r.id == id).map(|r| r.reason.clone());
        assert_eq!(has("phal_go_saturn_sadesati").is_some(), [12, 1, 2].contains(&h), "Moon sign {moon}, Saturn {h}");
        assert_eq!(has("phal_go_saturn_dhaiya").is_some(), [4, 8].contains(&h), "Moon sign {moon}, Saturn {h}");
        if h == 12 {
            assert_eq!(
                has("phal_go_saturn_sadesati").unwrap(),
                "Saturn is in the 12th from your Moon, the first of the three signs of Sade Sati"
            );
        }
    }
}

#[test]
fn phal_vedha_withholds_a_favourable_transit_and_says_so_once() {
    // a date and Moon sign with an obstructed transit (transits.rs), and one with a favourable transit left free
    let jd0 = engine_rs::julday(2026, 12, 7, 0.0);
    let (mut seen_obstructed, mut seen_free) = (false, false);
    let ord = |n: u8| match n {
        1 => "1st".to_string(),
        2 => "2nd".into(),
        3 => "3rd".into(),
        n => format!("{n}th"),
    };
    for k in 0..24 {
        let jd = jd0 + k as f64 * 29.0;
        for moon in 0..12 {
            let rc = phal_chart_moon(moon, 15.0);
            let rows = gochar_rows(&rc, jd);
            let ob = rows.iter().any(|r| r.g.status == "obstructed");
            let free = rows.iter().any(|r| r.g.status == "favourable" && r.g.vedha_house.is_some());
            if (ob && seen_obstructed) || (!ob && (seen_free || !free)) {
                continue;
            }
            let gs = gochar(&rc, jd);
            let mut first = None;
            for (i, g) in gs.iter().enumerate() {
                let b = engine_rs::PLANETS.iter().position(|p| *p == g.planet).unwrap();
                let main = g.readings.iter().find(|r| r.id == format!("phal_go_{}_{}", g.planet, g.house)).unwrap();
                let blocked = rows[b].g.status == "obstructed";
                assert_eq!(main.reason.contains("(vedha)"), blocked, "{}: {}", g.planet, main.reason);
                assert_eq!(main.reason_hi.contains("वेध"), blocked);
                if blocked {
                    first.get_or_insert(i);
                    assert_eq!(main.tone, "mixed", "not under What supports");
                    let v = rows[b].g.vedha_house.unwrap();
                    assert!(
                        main.reason.contains(&format!("in the {} from your Moon (vedha)", ord(v))),
                        "{}",
                        main.reason
                    );
                    let by = engine_rs::PLANETS.iter().position(|p| *p == rows[b].g.vedha_by[0]).unwrap();
                    assert_eq!(rows[by].g.house, v);
                }
            }
            let at: Vec<usize> = gs
                .iter()
                .enumerate()
                .filter(|(_, g)| g.readings.iter().any(|r| r.id == "phal_go_vedha"))
                .map(|x| x.0)
                .collect();
            assert_eq!(
                at,
                first.into_iter().collect::<Vec<_>>(),
                "the vedha note once, with the first obstructed transit"
            );
            if ob { seen_obstructed = true } else { seen_free = true }
        }
    }
    assert!(seen_obstructed && seen_free);
}

#[test]
fn phal_page_in_the_client_brief_hides_sensitive_readings_unless_ticked() {
    let r = build(spec("brief", "en")).unwrap();
    let p = r.phal.as_ref().unwrap();
    assert!(p.groups.iter().all(|g| g.readings.iter().all(|x| !x.sensitive)));
    let mut s = spec("brief", "en");
    s.include_sensitive = true;
    let all = build(s).unwrap().phal.unwrap();
    let n = |p: &phal::Phal| p.groups.iter().map(|g| g.readings.len()).sum::<usize>();
    assert!(n(&all) > n(p), "the test chart has sensitive readings");
    assert!(build(spec("technical", "en")).unwrap().phal.is_none(), "computed only for its page");
    // the page itself, in both languages: headings per placement, the sources in small print, the Hindi draft said once
    for lang in ["en", "hi"] {
        let r = build(spec("brief", lang)).unwrap();
        let text = page_texts(&r).concat();
        let g = &r.phal.as_ref().unwrap().groups;
        let sun = g.iter().find(|x| x.planet == "sun" && x.kind == "planet").unwrap();
        let first = &sun.readings[0];
        let want = if lang == "hi" { &first.text_hi } else { &first.text };
        assert!(
            has(&text, &want.split_whitespace().take(4).collect::<Vec<_>>().join(" ")),
            "{lang}: the Sun's reading"
        );
        assert!(has(&text, &first.sources[0]), "{lang}: its source");
        assert!(has(&text, &label("phal", lang)) && has(&text, &label("phal_houses_sec", lang)));
        assert!(!has(&text, &label("phal_draft_note", lang)), "{lang}: no draft notice by default");
        let mut on = spec("brief", lang);
        on.draft_notice = true;
        assert_eq!(has(&page_texts(&build(on).unwrap()).concat(), &label("phal_draft_note", lang)), lang == "hi");
        assert!(!text.contains("phal_"), "{lang}: no raw ids");
    }
}

/// The test birth has Saturn debilitated in Aries in the 11th and its mahadasha running: each conditional reading says
/// which facts made it apply (never the condition's other branches), and the readings come grouped by tone.
#[test]
fn phal_readings_give_the_chart_facts_and_group_by_tone() {
    let r = build(spec("traditional", "en")).unwrap();
    let p = r.phal.as_ref().unwrap();
    let maha = p.groups.iter().find(|g| g.kind == "maha").unwrap();
    assert_eq!(maha.planet, "saturn");
    let sat: Vec<&phal::Reading> = maha.readings.iter().filter(|x| x.reason.contains("Saturn")).collect();
    // "exalted, own, moolatrikona or a friend's sign, or in the 3rd or 11th" fires by the 11th; "6th, 8th or 12th or
    // debilitated" by the dignity: each names its own branch
    let why = |id: &str| maha.readings.iter().find(|x| x.id == id).map(|x| (x.reason.as_str(), x.reason_hi.as_str()));
    assert_eq!(why("phal_dm_any_ill_placed"), Some(("Saturn is debilitated in Aries", "शनि मेष राशि में नीच")));
    assert!(
        sat.iter().any(|x| x.reason == "Saturn is in the 11th house" && x.tone == "favourable"),
        "{:?}",
        maha.readings.iter().map(|x| &x.reason).collect::<Vec<_>>()
    );
    assert!(sat.iter().any(|x| x.reason_hi.contains("शनि एकादश भाव में")));
    for g in &p.groups {
        for x in &g.readings {
            assert!(
                !(x.reason.contains("Saturn is exalted") || x.text.contains("Saturn is exalted")),
                "{}: {}",
                x.id,
                x.reason
            );
        }
        // layout order: general, supports, watch, timing
        assert!(
            g.readings.windows(2).all(|w| w[0].bucket() <= w[1].bucket()),
            "{}: {:?}",
            g.kind,
            g.readings.iter().map(|x| &x.tone).collect::<Vec<_>>()
        );
        assert!(
            g.readings
                .iter()
                .all(|x| ["favourable", "challenging", "mixed", "timing", "neutral"].contains(&x.tone.as_str()))
        );
    }
    // the Saturn readings that fire: recognition (favourable) under "What supports", ill placed under "What to watch"
    let tone = |id: &str| maha.readings.iter().find(|x| x.id == id).map(|x| x.tone.clone());
    assert_eq!(tone("phal_dm_any_ill_placed").as_deref(), Some("challenging"));
    assert!(
        maha.readings.iter().any(|x| x.tone == "favourable") && maha.readings.iter().any(|x| x.tone == "challenging")
    );
    // the page: the groups' labels in order, and the both-sides word exactly under the headings with both groups
    for lang in ["en", "hi"] {
        let r = build(spec("traditional", lang)).unwrap();
        let text = page_texts(&r).concat();
        let ws = |k: &str| label(k, lang).split_whitespace().take(4).collect::<String>();
        let both = r
            .phal
            .as_ref()
            .unwrap()
            .groups
            .iter()
            .filter(|g| {
                g.readings.iter().any(|x| x.tone == "favourable") && g.readings.iter().any(|x| x.tone == "challenging")
            })
            .count();
        assert!(both > 0 && both < r.phal.as_ref().unwrap().groups.len());
        assert_eq!(text.matches(&ws("phal_both")).count(), both, "{lang}");
        assert!(
            text.contains(&ws("phal_supports")) && text.contains(&ws("phal_watch")) && text.contains(&ws("phal_why"))
        );
        let (s, w) = (text.find(&ws("phal_supports")).unwrap(), text.find(&ws("phal_watch")).unwrap());
        assert!(s < w);
    }
}

#[test]
fn phal_summary_caps_each_group_and_counts_the_rest() {
    let full = build(spec("traditional", "en")).unwrap().phal.unwrap();
    let r = build(spec("brief", "en")).unwrap();
    let sum = r.phal.as_ref().unwrap();
    let n = |p: &phal::Phal| p.groups.iter().map(|g| g.readings.len()).sum::<usize>();
    assert!(full.groups.iter().all(|g| g.more == 0));
    assert!(n(sum) < n(&full) && sum.groups.iter().any(|g| g.more > 0));
    // the transits that last: Saturn, the nodes and Jupiter; all of them in the full report
    let gp =
        |p: &phal::Phal| p.groups.iter().filter(|g| g.kind == "gochar").map(|g| g.planet.clone()).collect::<Vec<_>>();
    assert_eq!(gp(sum), ["saturn", "rahu", "ketu", "jupiter"]);
    assert_eq!(gp(&full).len(), 9);
    for g in &sum.groups {
        for b in 0..4 {
            assert!(g.readings.iter().filter(|x| x.bucket() == b).count() <= crate::model::PHAL_SUMMARY)
        }
    }
    let text = page_texts(&r).concat();
    assert!(text.contains(&label("phal_more", "en").split_whitespace().skip(1).take(4).collect::<String>()));
}

/// Renders the Readings section for review: PHAL_OUT=<dir> cargo test dump_phal -- --ignored
#[test]
#[ignore]
fn dump_phal() {
    let out = std::path::PathBuf::from(std::env::var("PHAL_OUT").unwrap());
    std::fs::create_dir_all(&out).unwrap();
    for (model, detail) in [("brief", "summary"), ("traditional", "full")] {
        for lang in ["en", "hi"] {
            let mut s = spec(model, lang);
            s.pages = vec!["birth".into(), "phal".into()];
            let (pdf, pngs) = render_with_pages(&build(s).unwrap(), 110.0).unwrap();
            std::fs::write(out.join(format!("readings_{detail}_{lang}.pdf")), pdf).unwrap();
            for (i, p) in pngs.iter().enumerate() {
                std::fs::write(out.join(format!("readings_{detail}_{lang}_p{:02}.png", i + 1)), p).unwrap();
            }
        }
    }
}

/// The KP page: cusps and planets with sign/star/sub/sub-sub lords, the significator levels and the ruling planets at
/// the report's moment, in English and Hindi, A4 and A5, colour and black-and-white. KP_PDF_SHOTS=dir writes PNGs.
#[test]
fn kp_page_sub_sub_lords_and_ruling_planets() {
    let (jd, lat, lon) = (engine_rs::julday(2026, 12, 7, 0.0), 13.0, 77.58);
    let rp = engine_rs::chart_node(jd, lat, lon, engine_rs::Ayanamsa::KpNew, false).unwrap();
    let (ruling, _) = engine_rs::kp::ruling_planets(&rp, "ksk", "sign", "crc").unwrap();
    for (lang, paper, bw) in [("en", "a4", false), ("hi", "a4", false), ("en", "a5", true), ("hi", "a5", true)] {
        let mut s = spec("kp", lang);
        (s.paper, s.bw, s.pages) = (paper.into(), bw, vec!["kp".into()]);
        let r = build(s).unwrap();
        assert_eq!(r.kp.ruling, ruling);
        assert!(r.kp.cusps.iter().all(|c| !c.subsub_lord.is_empty()));
        assert_eq!(r.kp.rp_at, "07-12-2026 05:30 IST");
        let doc = report_world(&r).unwrap().compile().unwrap();
        assert!(doc.pages().iter().all(|p| tofu(&p.frame).is_empty()), "{lang} {paper}");
        let txt: String = page_texts(&r).concat();
        assert!(!r.kp.rejected.is_empty()); // Saturn retrograde at the report time: the label (with its commas) printed whole
        for k in ["kp_lords", "kp_rp_note", "kp_rejected"] {
            assert!(has(&txt, &label(k, lang)), "{lang} {paper}: {k}");
        }
        assert!(has(&txt, &label("kp_rp", lang).replace("{date}", "07-12-2026 05:30 IST")), "{lang} {paper}");
        // cusp 1 of the test chart (2000-01-01 12:00 UT, 13 N 77.58 E): Me / Ra / Ju / Ve, as in the app (kp_view_test)
        if lang == "en" {
            assert!(has(&txt, "Me / Ra / Ju / Ve"), "{paper}");
        }
        if let Ok(dir) = std::env::var("KP_PDF_SHOTS") {
            let opts = typst_render::RenderOptions {
                pixel_per_pt: typst::utils::Scalar::new(110.0 / 72.0),
                render_bleed: false,
            };
            for (i, p) in doc.pages().iter().enumerate() {
                std::fs::write(
                    format!("{dir}/kp_pdf_{lang}_{paper}_{}_{i}.png", if bw { "bw" } else { "colour" }),
                    typst_render::render(p, &opts).encode_png().unwrap(),
                )
                .unwrap();
            }
        }
    }
}

/// How long the technical report takes to build and render, the first
/// time and again (Typst's memo cache warm). Prints only; run with
/// `cargo test --release time_reports -- --ignored --nocapture`.
#[test]
#[ignore]
fn time_reports() {
    for model in ["technical"] {
        for lang in ["en", "hi"] {
            for run in ["first", "again"] {
                let t = std::time::Instant::now();
                let pdf = render(&build(spec(model, lang)).unwrap()).unwrap();
                eprintln!("{model} {lang} {run}: {} ms, {} KB", t.elapsed().as_millis(), pdf.len() / 1024);
            }
        }
    }
}

// --- The Explain page ------------------------------------------------------------------------------------------------

fn reading(id: &str, topic: &str, tone: &str, text: &str) -> phal::Reading {
    phal::Reading {
        id: id.into(),
        topic: topic.into(),
        text: text.into(),
        text_hi: String::new(),
        hi_draft: true,
        sensitive: false,
        sources: vec![],
        tone: tone.into(),
        tier: "primary".into(),
        reason: String::new(),
        reason_hi: String::new(),
    }
}

/// The selection the app's page and the report share: the filter first, then the cuts, the areas without what the
/// first section shows, the yoga allow-list.
#[test]
fn explain_selection_filters_then_cuts() {
    let r = |id: &str, topic: &str, tone: &str| reading(id, topic, tone, &format!("Text {id}"));
    let sens = |mut x: phal::Reading| {
        x.sensitive = true;
        x
    };
    let g = |kind: &'static str, planet: &str, current: bool, readings: Vec<phal::Reading>| phal::Group {
        kind,
        planet: planet.into(),
        current,
        readings,
        ..Default::default()
    };
    let groups = vec![
        g(
            "lagna",
            "",
            false,
            vec![
                sens(r("l_s", "personality", "neutral")),
                reading("l_son", "children", "neutral", "The birth of a son."),
                r("l1", "personality", "neutral"),
                r("l2", "career", "neutral"),
                r("l3", "career", "neutral"),
                r("l4", "wealth", "favourable"),
            ],
        ),
        g(
            "planet",
            "moon",
            false,
            vec![r("phal_gb_moon_1", "personality", "neutral"), r("phal_gr_moon_x", "home", "neutral")],
        ),
        g(
            "house",
            "mars",
            false,
            vec![
                r("h1", "longevity", "challenging"),
                r("h2", "career", "challenging"),
                r("h3", "career", "favourable"),
                r("h4", "career", "neutral"),
            ],
        ),
        g(
            "maha",
            "saturn",
            false,
            vec![r("m1", "general", "neutral"), r("m2", "general", "neutral"), r("m3", "general", "timing")],
        ),
        g("antar", "venus", true, vec![r("a1", "general", "favourable"), r("a2", "general", "favourable")]),
        g("antar", "sun", false, vec![r("n1", "general", "neutral"), r("n2", "general", "neutral")]),
        g(
            "gochar",
            "saturn",
            false,
            vec![
                r("phal_go_saturn_sadesati", "transit", "challenging"),
                r("phal_go_saturn_1", "transit", "challenging"),
            ],
        ),
    ];
    let cut = |s: &phal::Selection, k: &str| -> (Vec<String>, Vec<String>) {
        let c = s.cuts.iter().find(|c| c.key == k).unwrap();
        (c.shown.iter().map(|x| x.id.clone()).collect(), c.all.iter().map(|x| x.id.clone()).collect())
    };
    let s = phal::select(&groups, &[("gajakesari", false), ("sasa", true), ("hamsa", false), ("other", true)], false);
    assert_eq!(
        cut(&s, "lagna"),
        (vec!["l1".into(), "l2".into(), "l4".into()], vec!["l1".into(), "l2".into(), "l3".into(), "l4".into()])
    );
    assert_eq!(cut(&s, "moon").1, vec!["phal_gr_moon_x".to_string()], "the Moon's sign readings only");
    assert_eq!(cut(&s, "maha").0, vec!["m1".to_string(), "m3".into()], "one of each kind on the dasha card");
    assert_eq!(cut(&s, "antar").0, vec!["a1".to_string()]);
    assert_eq!(cut(&s, "next").0, vec!["n1".to_string()]);
    assert_eq!(cut(&s, "sadesati").0, vec!["phal_go_saturn_sadesati".to_string()]);
    assert_eq!(cut(&s, "gochar_saturn").0, vec!["phal_go_saturn_1".to_string()]);
    assert!(cut(&s, "gochar_rahu").1.is_empty(), "every slot is there, empty without its heading");
    // career: the lagna's l3 (not shown above) and the house's, the longevity one left out; sorted by kind
    assert_eq!(cut(&s, "area_career").0, vec!["l3".to_string(), "h4".into(), "h3".into(), "h2".into()]);
    assert!(cut(&s, "area_nature").1.iter().all(|x| x != "l1"), "shown in the first section");
    assert_eq!(s.cuts.iter().filter(|c| c.key.starts_with("area_")).count(), phal::AREAS.len());
    assert_eq!(s.key_yogas, vec!["hamsa".to_string(), "gajakesari".into()], "allow-list order, never sensitive");
    assert_eq!(s.yogas, 2);
    // with sensitive: sensitive and longevity readings, never a child's sex
    let s = phal::select(&groups, &[("sasa", true)], true);
    assert_eq!(cut(&s, "lagna").1[0], "l_s");
    assert!(!cut(&s, "lagna").1.contains(&"l_son".to_string()));
    assert!(s.key_yogas.is_empty() && s.yogas == 1);
    // the guard: whole words in English, the Hindi words anywhere
    let ok = |en: &str, hi: &str| {
        let mut x = r("x", "career", "neutral");
        (x.text, x.text_hi) = (en.into(), hi.into());
        phal::showable(&x, true)
    };
    assert!(!ok("Daughters are indicated.", "") && !ok("x", "धन और पुत्र-प्राप्ति") && !ok("SONS", ""));
    assert!(ok("A person of reason and sound judgement.", "कन्या लग्न") && ok("Sonorous voice; parsons", ""));
}

fn explain_spec(lang: &str) -> Spec {
    let mut s = spec("brief", lang);
    s.pages = vec!["explain".into()];
    s
}

/// An invented Manglik birth (the bridge's match fixture, mid-Pacific), its time graded C (approximate).
fn manglik_spec(lang: &str) -> Spec {
    Spec {
        client_name: "Demo Manglik".into(),
        birth_local: "02-10-2016 10:43 UT".into(),
        place: "Pacific Ocean".into(),
        jd_ut: engine_rs::julday(2016, 10, 2, 10.0 + 43.9 / 60.0),
        lat: 23.6759,
        lon: 156.9197,
        tz: None,
        accuracy: Some("C".into()),
        ..explain_spec(lang)
    }
}

#[test]
fn explain_page_shows_the_selection_with_the_apps_wording() {
    for lang in ["en", "hi"] {
        let r = build(explain_spec(lang)).unwrap();
        let x = r.explain.as_ref().unwrap();
        let text = page_texts(&r).concat();
        for k in [
            "xp_title",
            "xp_who",
            "xp_dasha",
            "xp_doshas",
            "key_yogas",
            "xp_now",
            "xp_areas",
            "xp_health_note",
            "xp_disclaimer",
        ] {
            assert!(has(&text, &label(k, lang)), "{lang}: {k}");
        }
        // every reading picked is printed with its first source, and nothing the filter keeps out
        let txt =
            |r: &phal::Reading| if lang == "hi" && !r.text_hi.is_empty() { r.text_hi.clone() } else { r.text.clone() };
        for r in x.shown.values().flatten() {
            // its opening words (justified English may hyphenate further on)
            assert!(has(&text, &txt(r).split_whitespace().take(5).collect::<Vec<_>>().join(" ")), "{lang}: {}", r.id);
            assert!(phal::showable(r, false), "{}", r.id);
            if let Some(c) = r.sources.first() {
                assert!(has(&text, c), "{lang}: {c}");
            }
        }
        assert!(x.shown.values().any(|v| !v.is_empty()));
        assert!(!text.contains("xp_") && !text.contains("phal_"), "{lang}: no raw ids");
        // Manglik, Kemadruma (this chart's houses), Kala Sarpa (modern), the Sade Sati line
        assert!(has(&text, &label("manglik", lang)));
        // (Typst's text runs repeat some Devanagari conjuncts: names are checked in English)
        assert!(lang == "hi" || has(&text, &x.kemadruma.rule.name));
        assert!(has(&text, &label("xp_modern_belief", lang)) && has(&text, &x.kala_sarpa.1.text));
        let k = &x.kemadruma;
        assert_eq!(k.on, k.p2.is_empty() && k.p12.is_empty(), "Kemadruma as the rule reads the 2nd and 12th");
        assert!(!x.sade_sati_change.is_empty(), "within 40 years");
        assert!(has(&text, &x.sade_sati_change));
        assert!(!has(&text, &label("xp_uncertain", lang)), "{lang}: a recorded time, no caution");
    }
    assert!(build(spec("brief", "en")).unwrap().explain.is_none(), "computed only for its page");
}

#[test]
fn explain_page_follows_the_sensitive_toggle_and_the_birth_time_grade() {
    let mut on = explain_spec("en");
    on.include_sensitive = true;
    let (off, on) = (build(explain_spec("en")).unwrap(), build(on).unwrap());
    let n = |r: &Report| r.explain.as_ref().unwrap().shown.values().flatten().filter(|x| x.sensitive).count();
    assert_eq!(n(&off), 0);
    assert!(n(&on) > 0, "the test chart has sensitive readings to show when ticked");
    for g in ["C", "DD", "B"] {
        let mut s = explain_spec("hi");
        s.accuracy = Some(g.into());
        let r = build(s).unwrap();
        let text = page_texts(&r).concat();
        let cautions = text.matches(&label("xp_uncertain", "hi").split_whitespace().collect::<String>()).count();
        assert_eq!(cautions, if g == "B" { 0 } else { 2 }, "{g}: by the lagna and by Manglik");
    }
}

/// The page's labels are the app's sentences (app_en.arb / app_hi.arb), the disclaimer and the health line verbatim.
#[test]
fn explain_labels_are_the_apps_wording() {
    let arb = |f: &str| serde_json::from_str::<serde_json::Value>(f).unwrap();
    let (en, hi) =
        (arb(include_str!("../../app/lib/l10n/app_en.arb")), arb(include_str!("../../app/lib/l10n/app_hi.arb")));
    let mut pairs = vec![
        ("xp_title", "undTitle"),
        ("xp_who", "undWho"),
        ("xp_uncertain", "exfUncertainTime"),
        ("xp_dasha", "undDasha"),
        ("xp_outside", "outsideCycle"),
        ("xp_until", "shellUntil"),
        ("xp_next", "undNext"),
        ("xp_maha_plain", "exfDashaMaha"),
        ("xp_dasha_plain", "exfDashaPlain"),
        ("xp_doshas", "undDoshas"),
        ("xp_no_dosha", "undNoDosha"),
        ("xp_present", "undPresent"),
        ("xp_absent", "undAbsent"),
        ("xp_cancelled", "undCancelled"),
        ("xp_relieved", "rfRelieved"),
        ("xp_no_mars", "rulesManglikNoMars"),
        ("xp_kema_none", "exfKemaNone"),
        ("xp_kema_empty", "exfKemaEmpty"),
        ("xp_kema_houses", "exfKemaHouses"),
        ("xp_cancellation", "undCancellation"),
        ("xp_modern_belief", "undModernBelief"),
        ("xp_sade_sati", "timeSadeSati"),
        ("xp_dhaiya", "undDhaiya"),
        ("xp_ss1", "timeSadeSati1"),
        ("xp_ss2", "timeSadeSati2"),
        ("xp_ss3", "timeSadeSati3"),
        ("xp_from_moon", "undFromMoon"),
        ("xp_ss_next", "exfSadeSatiNext"),
        ("xp_ss_ends", "exfSadeSatiEnds"),
        ("xp_no_yoga", "undNoYoga"),
        ("xp_modern", "undModern"),
        ("xp_now", "undNow"),
        ("xp_areas", "undAreas"),
        ("xp_health_note", "undHealthNote"),
        ("xp_disclaimer", "undDisclaimer"),
        ("key_yogas", "undYogas"),
        ("moon_sign", "undMoonSign"),
        ("phal_none", "rulesPhalNone"),
    ];
    let areas: Vec<(String, String)> = phal::AREAS
        .iter()
        .map(|(a, _)| (format!("xp_area_{a}"), format!("undArea{}{}", a[..1].to_uppercase(), &a[1..])))
        .collect();
    pairs.extend(areas.iter().map(|(a, b)| (a.as_str(), b.as_str())));
    for (k, arb_key) in pairs {
        assert_eq!(label(k, "en"), en[arb_key].as_str().unwrap(), "{k}");
        assert_eq!(label(k, "hi"), hi[arb_key].as_str().unwrap(), "{k} hi");
    }
    let both = |a: &serde_json::Value| {
        format!("{}: {}", a["matchmaking"].as_str().unwrap(), a["rulesManglikBoth"].as_str().unwrap())
    };
    assert_eq!((label("xp_manglik_match", "en"), label("xp_manglik_match", "hi")), (both(&en), both(&hi)));
}

/// The rendered page's text, line by line per page, against report_rs/src/snapshots/explain_<lang>.txt
/// (UPDATE_SNAPSHOTS=1 cargo test explain_snapshot writes them).
#[test]
fn explain_snapshot() {
    for lang in ["en", "hi"] {
        let doc = report_world(&build(explain_spec(lang)).unwrap()).unwrap().compile().unwrap();
        let mut got = String::new();
        for (i, p) in doc.pages().iter().enumerate() {
            let mut rows = vec![];
            lines(&p.frame, 0.0, &mut rows);
            rows.sort_by_key(|r| r.0);
            got += &format!("--- page {}\n", i + 1);
            for (_, l) in rows {
                got += &format!("{}\n", l.trim_end());
            }
        }
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join(format!("src/snapshots/explain_{lang}.txt"));
        if std::env::var("UPDATE_SNAPSHOTS").is_ok() {
            std::fs::create_dir_all(path.parent().unwrap()).unwrap();
            std::fs::write(&path, &got).unwrap();
        }
        let want = std::fs::read_to_string(&path).expect("snapshot: UPDATE_SNAPSHOTS=1 cargo test explain_snapshot");
        assert!(got == want, "{lang}: the page changed; review it and UPDATE_SNAPSHOTS=1 cargo test explain_snapshot");
    }
}

/// The text runs of a frame by their baseline (y rounded to the point), in reading order within a line.
pub fn lines(f: &Frame, y0: f64, rows: &mut Vec<(i64, String)>) {
    for (pos, it) in f.items() {
        let y = y0 + pos.y.to_pt();
        match it {
            FrameItem::Group(g) => lines(&g.frame, y, rows),
            FrameItem::Text(t) => match rows.iter_mut().find(|r| r.0 == y.round() as i64) {
                Some(r) => r.1.push_str(&t.text),
                None => rows.push((y.round() as i64, t.text.to_string())),
            },
            _ => {}
        }
    }
}

/// Renders the Explain page for review: EXPLAIN_OUT=<dir> cargo test dump_explain -- --ignored
#[test]
#[ignore]
fn dump_explain() {
    let out = std::path::PathBuf::from(std::env::var("EXPLAIN_OUT").unwrap());
    std::fs::create_dir_all(&out).unwrap();
    for (name, lang) in [("demo", "en"), ("demo", "hi"), ("manglik", "en"), ("manglik", "hi")] {
        let s = if name == "demo" { explain_spec(lang) } else { manglik_spec(lang) };
        let (pdf, pngs) = render_with_pages(&build(s).unwrap(), 110.0).unwrap();
        std::fs::write(out.join(format!("explain_{name}_{lang}.pdf")), pdf).unwrap();
        for (i, p) in pngs.iter().enumerate() {
            std::fs::write(out.join(format!("explain_{name}_{lang}_p{:02}.png", i + 1)), p).unwrap();
        }
    }
}
