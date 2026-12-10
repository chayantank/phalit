//! cargo run --release --example sample -- <out_dir> [logo] [black-and-white logo] [logo with name (wordmark)]
//! The fixed synthetic test chart (no real person) and a placeholder practice in every built-in model, English and
//! Hindi, plus black-and-white and A5 reports; each PDF with its pages as PNGs, and timings. The logos (files, e.g. the
//! app's monogram SVG) replace the test logo.
use report_rs::{MODELS, Partner, Spec, model_spec};
use std::time::Instant;

fn main() {
    let out = std::path::PathBuf::from(std::env::args().nth(1).unwrap_or_else(|| "target/sample".into()));
    std::fs::create_dir_all(&out).unwrap();
    let logo = |i| std::env::args().nth(i).map(|p| std::fs::read(p).unwrap());
    let (colour_logo, bw_logo, wordmark) = (logo(2), logo(3), logo(4));
    let spec = |model: &str, lang: &str| {
        Spec {
        lang: lang.into(), chart_style: "north".into(),
        practice_name: "Acharya Demo Jyotish".into(), practice_title: "Jyotish Acharya".into(),
        practice_name_hi: "आचार्य डेमो ज्योतिष".into(), practice_title_hi: "ज्योतिषाचार्य".into(), practice_phone: "+91 00000 00000".into(),
        practice_email: "demo@example.invalid".into(), practice_website: "example.invalid".into(),
        practice_address: "Demo Nagar, Jaipur".into(), prepared_by: true,
        practice_logo: br##"<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40"><circle cx="20" cy="20" r="18" fill="#7a1f1f"/><circle cx="20" cy="20" r="8" fill="#f3e6e6"/></svg>"##.to_vec(),
        client_name: "Demo Native".into(), birth_local: "01-01-2000 17:30 IST".into(), place: "Bengaluru, Karnataka".into(),
        jd_ut: engine_rs::julday(2000, 1, 1, 12.0), lat: 13.0, lon: 77.58, tz: Some("Asia/Kolkata".into()),
        ayanamsa: "lahiri".into(), dasha_year: "saura".into(), now_jd: engine_rs::julday(2026, 12, 7, 0.0),
        generated_on: "07-12-2026".into(), father: "Demo Father".into(), gotra: "Kashyap".into(),
        partner: Some(Partner { name: "Demo Partner".into(), birth_local: "15-06-1998 10:30 IST".into(), place: "Pune, Maharashtra".into(),
            sex: Some("female".into()), jd_ut: engine_rs::julday(1998, 6, 15, 5.0), lat: 18.52, lon: 73.86 }),
        ..model_spec(model)
    }
    };
    let spec = |model: &str, lang: &str| {
        let mut s = spec(model, lang);
        if let Some(l) = &colour_logo {
            s.practice_logo = l.clone();
        }
        if let Some(w) = &wordmark {
            s.practice_wordmark = w.clone();
        }
        s
    };
    let mut jobs: Vec<(String, Spec)> = vec![];
    for (model, _) in MODELS {
        for lang in ["en", "hi"] {
            let mut s = spec(model, lang);
            s.theme = match model {
                "traditional" => "traditional",
                "match" | "brief" => "saffron",
                _ => "plain",
            }
            .into();
            jobs.push((format!("{model}_{lang}"), s));
        }
    }
    let mut bw = spec("traditional", "hi");
    (bw.bw, bw.theme) = (true, "traditional".into());
    jobs.push(("traditional_hi_bw".into(), bw));
    let mut bw = spec("traditional", "en");
    (bw.bw, bw.theme) = (true, "traditional".into());
    jobs.push(("traditional_en_bw".into(), bw));
    for (_, s) in jobs.iter_mut().filter(|(_, s)| s.bw) {
        if let Some(l) = &bw_logo {
            s.practice_logo = l.clone();
        }
    }
    let mut a5 = spec("brief", "hi");
    (a5.paper, a5.theme) = ("a5".into(), "saffron".into());
    jobs.push(("brief_hi_a5".into(), a5));
    for (name, s) in jobs {
        let t = Instant::now();
        let r = report_rs::build(s).unwrap();
        let (pdf, pages) = report_rs::render_with_pages(&r, 110.0).unwrap();
        println!("{name}.pdf: {} pages, {:.1?}, {} bytes", pages.len(), t.elapsed(), pdf.len());
        std::fs::write(out.join(format!("{name}.pdf")), pdf).unwrap();
        for (i, p) in pages.iter().enumerate() {
            std::fs::write(out.join(format!("{name}_p{}.png", i + 1)), p).unwrap();
        }
    }
}
