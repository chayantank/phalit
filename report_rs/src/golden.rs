//! Whole-output golden snapshots under src/snapshots/golden/: the readings (phal) that fire for invented births, with
//! why they fire (English and Hindi), and the text of every report page for a few of them (en, hi).
//! After an intended change, bless: `UPDATE_GOLDEN=1 cargo test golden`, then review the diff.
use super::*;
use crate::tests::{lines, partner, spec};

/// Invented births (no real person): id, UT, place, zone, ayanamsa, true node. The first is the tests' demo chart;
/// the others are engine_rs/tests/golden.rs births at their UT.
fn births() -> Vec<(&'static str, Spec)> {
    let at = |id, (y, m, d, h): (i32, i32, i32, f64), lat, lon, tz: &str, aya: &str, true_node| {
        let s = Spec {
            jd_ut: engine_rs::julday(y, m, d, h),
            lat,
            lon,
            tz: Some(tz.into()),
            ayanamsa: aya.into(),
            true_node,
            ..spec("traditional", "en")
        };
        (id, s)
    };
    vec![
        ("r1_demo", spec("traditional", "en")),
        at("r2_sydney", (1995, 1, 20, 3.0 + 5.0 / 60.0), -33.87, 151.21, "Australia/Sydney", "lahiri", true),
        at("r3_new_york", (2003, 7, 5, 2.25), 40.71, -74.01, "America/New_York", "kp_new", false),
        at(
            "r4_year_1905",
            (1905, 8, 15, 6.0 + 6.0 / 60.0 + 40.0 / 3600.0),
            22.57,
            88.36,
            "Asia/Kolkata",
            "raman",
            false,
        ),
        at("r5_london", (2020, 7, 1, 11.0), 51.51, -0.13, "Europe/London", "kp_old", true),
        at(
            "r6_buenos_aires",
            (1978, 10, 1, 2.0 + 50.0 / 60.0),
            -34.60,
            -58.38,
            "America/Argentina/Buenos_Aires",
            "lahiri",
            true,
        ),
    ]
}

/// The first differing line with its chart and section (the last `---`/`==` heading above it), or None.
fn diff(name: &str, want: &str, got: &str) -> Option<String> {
    let (w, g): (Vec<&str>, Vec<&str>) = (want.lines().collect(), got.lines().collect());
    let i = (0..w.len().max(g.len())).find(|&i| w.get(i) != g.get(i))?;
    let head = w[..i.min(w.len())].iter().rev().find(|l| l.starts_with("---") || l.starts_with("==")).unwrap_or(&"");
    let show = |v: &[&str]| v.iter().skip(i).take(4).map(|l| format!("    {l}")).collect::<Vec<_>>().join("\n");
    Some(format!(
        "{name}: line {} under \"{head}\" ({} lines now, {} before)\n  before:\n{}\n  now:\n{}",
        i + 1,
        g.len(),
        w.len(),
        show(&w),
        show(&g)
    ))
}

fn check(name: &str, got: &str, problems: &mut Vec<String>) {
    let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join(format!("src/snapshots/golden/{name}.txt"));
    if std::env::var_os("UPDATE_GOLDEN").is_some() {
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(&path, got).unwrap();
        return;
    }
    match std::fs::read_to_string(&path) {
        Ok(want) => problems.extend(diff(name, &want, got)),
        Err(_) => problems.push(format!("{name}: no {} (UPDATE_GOLDEN=1 cargo test golden)", path.display())),
    }
}

fn finish(problems: Vec<String>) {
    assert!(
        problems.is_empty(),
        "{}\nIf intended: UPDATE_GOLDEN=1 cargo test golden, review the diff, commit.",
        problems.join("\n")
    );
}

/// Every reading, sensitive ones included, grouped by heading: id, tone, tier, sources and why (en, hi). The reading
/// texts themselves are content, checked with it; they show in the pages snapshots, en and hi.
fn readings(s: Spec) -> String {
    let s = Spec { pages: vec!["phal".into()], phal_full: true, include_sensitive: true, ..s };
    let p = build(s).unwrap().phal.unwrap();
    let mut out = format!("not_computable {}\n", p.not_computable);
    for g in &p.groups {
        out += &format!(
            "== {} planet={} maha={} house={} sign={} lord_house={} nak={} pada={} current={} {}..{} more={}\n",
            g.kind,
            g.planet,
            g.maha,
            g.house,
            g.sign,
            g.lord_house,
            g.nakshatra,
            g.pada,
            g.current,
            g.start,
            g.end,
            g.more
        );
        for (r, intro) in g.intro.iter().map(|r| (r, true)).chain(g.readings.iter().map(|r| (r, false))) {
            out += &format!(
                "{}{} [{} {}{}{}] {}\n",
                if intro { "intro " } else { "" },
                r.id,
                r.tone,
                r.tier,
                if r.sensitive { " sensitive" } else { "" },
                if r.hi_draft { " hi_draft" } else { "" },
                r.sources.join("; ")
            );
            for (k, v) in [("why", &r.reason), ("why_hi", &r.reason_hi)] {
                if !v.is_empty() {
                    out += &format!("  {k}: {v}\n");
                }
            }
        }
    }
    out
}

#[test]
fn golden_readings() {
    let mut problems = vec![];
    for (id, s) in births() {
        check(&format!("phal_{id}"), &readings(s), &mut problems);
    }
    finish(problems);
}

/// Every page of a report, line by line (as explain_snapshot reads them).
fn pages_text(s: Spec) -> String {
    let s = Spec {
        pages: PAGES.iter().map(|p| p.to_string()).collect(),
        partner: Some(partner()),
        include_sensitive: true,
        include_broad: true,
        ..s
    };
    let doc = report_world(&build(s).unwrap()).unwrap().compile().unwrap();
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
    got
}

#[test]
fn golden_pages() {
    let b = births();
    let mut problems = vec![];
    for (id, lang) in [(0, "en"), (0, "hi"), (2, "en")] {
        let s = Spec { lang: lang.into(), ..b[id].1.clone() };
        check(&format!("pages_{}_{lang}", b[id].0), &pages_text(s), &mut problems);
    }
    finish(problems);
}

/// Same input, same text.
#[test]
fn golden_is_deterministic() {
    let s = births().remove(2).1;
    assert_eq!(readings(s.clone()), readings(s.clone()));
    assert_eq!(pages_text(s.clone()), pages_text(s));
}
