//! Marriage matching (Ashtakoota 36 gunas, doshas and their cancellations,
//! Manglik, Dashakoota). Tables: content/reference/matchmaking.yaml (MC = Muhurta Chintamani, PD = its commentary,
//! DM = Daivajna Manohara, MM = Muhurta Martanda, KP = Kalaprakasika, BPHS 80). Results only, no
//! explanation lines; reasons and notes are short codes.

use crate::jaimini::SChart;
use crate::vargas::natural;
use crate::*;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Moon {
    pub sign: usize,
    pub nak: usize,
    pub pada: usize,
    pub navamsa: usize,
}

/// Moon sign, star, pada and (continuous) navamsa of a chart.
pub fn moon(c: &SChart) -> Moon {
    let m = c.pos("moon").expect("moon");
    let x = ((m.sign * 30) as f64 + m.deg) * 3.0; // thirds of a degree: star = 40, pada = 10
    Moon {
        sign: m.sign,
        nak: pyfloordiv(x, 40.0) as usize,
        pada: pyfloordiv(pymod(x, 40.0), 10.0) as usize + 1,
        navamsa: pyfloordiv(x, 10.0) as usize % 12,
    }
}

fn count(a: usize, b: usize) -> usize {
    (b + 27 - a) % 27 + 1
}

/// 1 friend, 0 neutral, -1 enemy (MC 6.27-28 = core.yaml natural relationships).
fn rel(a: &str, b: &str) -> i8 {
    natural(a, b)
}
fn friends(a: &str, b: &str) -> bool {
    a == b || (rel(a, b) == 1 && rel(b, a) == 1)
}

// MC 6.21-31 tables (ashtakoota.yaml)
pub const VARNA_RANK: [u8; 12] = [2, 1, 0, 3, 2, 1, 0, 3, 2, 1, 0, 3]; // shudra 0 .. brahmin 3, by sign
/// Kalaprakasika p.75 vasya list (dashakoota.yaml), by sign.
const VASYA: [&[usize]; 12] =
    [&[4, 7], &[3, 4], &[5], &[7, 8], &[6], &[2, 11], &[9], &[5, 3], &[11], &[10, 0], &[0], &[9]];
// yonis: 0 horse, 1 buffalo, 2 lion, 3 elephant, 4 sheep, 5 monkey, 6 mongoose, 7 serpent, 8 deer, 9 dog, 10 cat, 11 rat, 12 tiger, 13 cow
pub const YONI: [u8; 27] = [0, 3, 4, 7, 7, 9, 10, 4, 10, 11, 11, 13, 1, 12, 1, 12, 8, 8, 9, 5, 6, 5, 2, 0, 2, 13, 3];
const MAHAVAIRA: [(u8, u8); 7] = [(0, 1), (2, 3), (4, 5), (6, 7), (8, 9), (10, 11), (12, 13)];
/// Kalaprakasika yoni variant: Uttara Ashadha is a cow; hostile pairs.
const KP_HOSTILE: [(u8, u8); 8] = [(5, 4), (8, 3), (0, 1), (13, 12), (11, 10), (7, 11), (7, 6), (9, 8)];
// gana: 0 deva, 1 manushya, 2 rakshasa; nadi: 0 adi, 1 madhya, 2 antya
pub const GANA: [u8; 27] = [0, 1, 2, 1, 0, 1, 0, 0, 2, 2, 1, 1, 0, 2, 0, 2, 0, 2, 2, 1, 1, 0, 2, 2, 1, 1, 0];
const GANA_SCORE: [[f64; 3]; 3] = [[6.0, 5.0, 0.0], [4.0, 6.0, 0.0], [2.0, 1.0, 6.0]]; // [groom][bride]
pub const NADI: [u8; 27] = [0, 1, 2, 2, 1, 0, 0, 1, 2, 2, 1, 0, 0, 1, 2, 2, 1, 0, 0, 1, 2, 2, 1, 0, 0, 1, 2];
// Kalaprakasika ch. XIII (dashakoota.yaml): rajju groups (0 pada .. 4 shiro) and vedha pairs
const RAJJU: [u8; 27] = [0, 1, 2, 3, 4, 3, 2, 1, 0, 0, 1, 2, 3, 4, 3, 2, 1, 0, 0, 1, 2, 3, 4, 3, 2, 1, 0];
const VEDHA: [&[usize]; 13] = [
    &[0, 17],
    &[1, 16],
    &[2, 15],
    &[3, 14],
    &[5, 21],
    &[6, 20],
    &[7, 19],
    &[8, 18],
    &[9, 26],
    &[10, 25],
    &[11, 24],
    &[12, 23],
    &[4, 13, 22],
];
/// Kalaprakasika "friendly planets" for rasyadhipati.
fn kp_friends(p: &str) -> &'static [&'static str] {
    match p {
        "mars" => &["mercury", "venus"],
        "venus" => &["mars", "mercury", "jupiter", "saturn"],
        "mercury" => &["moon", "mars", "jupiter", "venus", "saturn"],
        "moon" => &["mercury", "jupiter"],
        "sun" => &["jupiter"],
        "jupiter" => &["sun", "moon", "mercury", "venus", "saturn"],
        _ => &["sun", "moon", "mars", "mercury", "venus"],
    }
}

/// Is the bride's sign vashya to the groom's? MC 6.23 for human-sign and Leo grooms, else Kalaprakasika p.75.
pub fn vashya_to(g: usize, b: usize) -> bool {
    match g {
        2 | 5 | 6 => b != 4,
        4 => b != 7,
        _ => VASYA[g].contains(&b),
    }
}

/// The eight kootas: varna, vashya, tara, yoni, graha_maitri, gana, bhakoot, nadi.
pub fn kootas(g: &Moon, b: &Moon) -> [f64; 8] {
    let good = |n: usize| ![3, 5, 7].contains(&(if n % 9 == 0 { 9 } else { n % 9 }));
    let k = good(count(b.nak, g.nak)) as u8 + good(count(g.nak, b.nak)) as u8;
    let (yg, yb) = (YONI[g.nak], YONI[b.nak]);
    let (lg, lb) = (SIGN_LORDS[g.sign], SIGN_LORDS[b.sign]);
    let gm = if lg == lb {
        5.0
    } else {
        let mut r = [rel(lg, lb), rel(lb, lg)];
        r.sort();
        match r {
            [1, 1] => 5.0,
            [0, 1] => 4.0,
            [0, 0] => 3.0,
            [-1, 1] => 1.0,
            [-1, 0] => 0.5,
            _ => 0.0,
        }
    };
    let pos = [(g.sign + 12 - b.sign) % 12 + 1, (b.sign + 12 - g.sign) % 12 + 1];
    let bad = [(2, 12), (5, 9), (6, 8)].iter().any(|&(x, y)| (pos[0].min(pos[1]), pos[0].max(pos[1])) == (x, y));
    [
        (VARNA_RANK[g.sign] >= VARNA_RANK[b.sign]) as u8 as f64,
        if vashya_to(g.sign, b.sign) { 2.0 } else { 0.0 },
        [0.0, 1.5, 3.0][k as usize],
        if yg == yb {
            4.0
        } else if MAHAVAIRA.iter().any(|&(x, y)| (x, y) == (yg, yb) || (y, x) == (yg, yb)) {
            0.0
        } else {
            2.0
        },
        gm,
        GANA_SCORE[GANA[g.nak] as usize][GANA[b.nak] as usize],
        if bad { 0.0 } else { 7.0 },
        if NADI[g.nak] == NADI[b.nak] { 0.0 } else { 8.0 },
    ]
}

pub const KOOTAS: [&str; 8] = ["varna", "vashya", "tara", "yoni", "graha_maitri", "gana", "bhakoot", "nadi"];

#[derive(Clone, Debug, PartialEq)]
pub struct Exceptions {
    pub doshas: Vec<&'static str>,
    pub cancel: Vec<(&'static str, String)>,
    pub notes: Vec<&'static str>,
}

/// Doshas and the MC 6.32/6.33/6.36 cancellations (scores are left unchanged).
/// Notes: "auspicious_pada" (MC 6.36), "condemned_pada" (MM vivaha 6), "bhakoot_same_nadi" (MC 6.32),
/// "tara_10_19_bad_bhakoot" (PD on MC 6.24).
pub fn exceptions(g: &Moon, b: &Moon, k: &[f64; 8]) -> Exceptions {
    let (gg, gb) = (GANA[g.nak], GANA[b.nak]);
    let mut doshas = vec![];
    if k[7] == 0.0 {
        doshas.push("nadi");
    }
    if k[6] == 0.0 {
        doshas.push("bhakoot");
    }
    if (gg == 2 || gb == 2) && gg != gb {
        doshas.push("gana");
    } // MC 6.30
    if k[4] <= 1.0 {
        doshas.push("graha_maitri");
    }
    if k[2] == 0.0 {
        doshas.push("tara");
    }
    let has = |d: &str, v: &Vec<&str>| v.contains(&d);
    let (mut cancel, mut notes): (Vec<(&'static str, String)>, Vec<&'static str>) = (vec![], vec![]);
    let (same_s, same_n) = (g.sign == b.sign, g.nak == b.nak);
    if same_s != same_n {
        for d in ["nadi", "gana", "tara"] {
            if has(d, &doshas) {
                cancel.push((d, if same_s { "same sign, different star" } else { "same star, different sign" }.into()));
            }
        }
    } else if same_s && same_n {
        notes.push(if g.pada != b.pada { "auspicious_pada" } else { "condemned_pada" });
    }
    let (lg, lb) = (SIGN_LORDS[g.sign], SIGN_LORDS[b.sign]);
    let (ng, nb) = (SIGN_LORDS[g.navamsa], SIGN_LORDS[b.navamsa]);
    let cancelled = |d: &str, c: &Vec<(&str, String)>| c.iter().any(|x| x.0 == d);
    if has("bhakoot", &doshas) {
        if has("nadi", &doshas) && !cancelled("nadi", &cancel) {
            notes.push("bhakoot_same_nadi");
        } else {
            let why: Vec<&str> = [
                ("one lord", lg == lb),
                ("sign lords friends", lg != lb && friends(lg, lb)),
                ("navamsa lords friends (their strength not checked)", friends(ng, nb)),
                ("tara good both ways", k[2] == 3.0),
                ("bride's sign vashya to groom's", vashya_to(g.sign, b.sign)),
            ]
            .iter()
            .filter(|x| x.1)
            .map(|x| x.0)
            .collect();
            if !why.is_empty() {
                cancel.push(("bhakoot", why.join(", ")));
            }
        }
    }
    if has("gana", &doshas) && !cancelled("gana", &cancel) && (friends(lg, lb) || friends(ng, nb)) {
        cancel.push(("gana", if friends(lg, lb) { "sign lords friends" } else { "navamsa lords friends" }.into()));
    }
    if has("graha_maitri", &doshas) && !has("bhakoot", &doshas) {
        cancel.push(("graha_maitri", "good bhakoot".into()));
    }
    if k[2] < 3.0 && (count(b.nak, g.nak) % 9 == 1 || count(g.nak, b.nak) % 9 == 1) && has("bhakoot", &doshas) {
        notes.push("tara_10_19_bad_bhakoot");
    }
    Exceptions { doshas, cancel, notes }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Manglik {
    pub house: usize,
    pub in_houses: bool,
    pub benefic_relief: Vec<&'static str>,
    pub present: bool,
    pub variant_english_no_lagna: bool,
}

/// BPHS 80.47: Mars in 1, 4, 7, 8 or 12 from the lagna with no benefic (Jupiter, Venus, Mercury) aspecting it
/// or in its sign. None when the chart has no Mars.
pub fn manglik(c: &SChart) -> Option<Manglik> {
    let ms = c.pos("mars")?.sign;
    let house = (ms + 12 - c.lagna.sign) % 12 + 1;
    let aspects = |p: &str, s: usize| {
        let hs: &[usize] = match p {
            "mars" => &[4, 7, 8],
            "jupiter" => &[5, 7, 9],
            "saturn" => &[3, 7, 10],
            _ => &[7],
        };
        hs.iter().any(|h| (s + h - 1) % 12 == ms)
    };
    let ben: Vec<&'static str> = ["jupiter", "venus", "mercury"]
        .into_iter()
        .filter(|p| c.pos(p).is_some_and(|x| x.sign == ms || aspects(p, x.sign)))
        .collect();
    let hit = [1, 4, 7, 8, 12].contains(&house);
    Some(Manglik {
        house,
        in_houses: hit,
        present: hit && ben.is_empty(),
        variant_english_no_lagna: [4, 7, 8, 12].contains(&house) && ben.is_empty(),
        benefic_relief: ben,
    })
}

#[derive(Clone, Debug, PartialEq)]
pub struct Dashakoota {
    pub items: [Option<bool>; 10],
    pub ignored: Vec<&'static str>,
    pub agreements: usize,
    pub pass: bool,
}

pub const DASHA_ITEMS: [&str; 10] =
    ["dina", "gana", "mahendra", "stri_dirgha", "yoni", "rasi", "rasyadhipati", "vasya", "rajju", "vedha"];

/// Kalaprakasika ch. XIII: Some(true) agrees, Some(false) fault, None no ruling. Groom's star counted from the bride's.
pub fn dashakoota(g: &Moon, b: &Moon) -> Dashakoota {
    let n = count(b.nak, g.nak);
    let (cyc, p) = ((n - 1) / 9 + 1, (n - 1) % 9 + 1);
    let second_bad = |p: usize| match p {
        3 => 1,
        5 => 4,
        _ => 3,
    };
    let mut dina =
        [2, 4, 6, 8].contains(&p) || ([3, 5, 7].contains(&p) && (cyc == 3 || (cyc == 2 && second_bad(p) != g.pada)));
    if n == 27 || n == 22 || count(g.nak, b.nak) == 22 {
        dina = false;
    }
    let (gg, gb) = (GANA[g.nak], GANA[b.nak]);
    let gana = if gg == gb {
        Some(true)
    } else {
        match (gg, gb) {
            (0, 1) => Some(true),
            (1, 0) => None,
            _ => Some(false),
        }
    };
    let yon = |n: usize| if n == 20 { 13 } else { YONI[n] };
    let (yg, yb) = (yon(g.nak), yon(b.nak));
    let yoni = if yg == yb {
        Some(true)
    } else if KP_HOSTILE.iter().any(|&(x, y)| (x, y) == (yg, yb) || (y, x) == (yg, yb)) {
        Some(false)
    } else {
        None
    };
    let k = (g.sign + 12 - b.sign) % 12 + 1;
    const PASS6: [(usize, usize); 6] = [(0, 5), (8, 1), (6, 11), (10, 3), (4, 9), (2, 7)]; // (bride, groom) signs
    let rasi = if k == 1 {
        None
    } else {
        Some(k >= 7 || (k == 2 && g.sign % 2 == 1) || (k == 6 && PASS6.contains(&(b.sign, g.sign))))
    };
    let (lg, lb) = (SIGN_LORDS[g.sign], SIGN_LORDS[b.sign]);
    let lords_ok = lg == lb || (kp_friends(lg).contains(&lb) && kp_friends(lb).contains(&lg));
    let items = [
        Some(dina),
        gana,
        Some([4, 7, 10, 13, 16, 19, 22, 25].contains(&n)),
        Some(n > 13),
        yoni,
        rasi,
        Some(lords_ok),
        Some(VASYA[b.sign].contains(&g.sign) || VASYA[g.sign].contains(&b.sign)),
        Some(RAJJU[g.nak] != RAJJU[b.nak]),
        Some(!VEDHA.iter().any(|v| v.contains(&g.nak) && v.contains(&b.nak) && g.nak != b.nak)),
    ];
    let item = |name: &str| items[DASHA_ITEMS.iter().position(|x| *x == name).unwrap()];
    let ignored: Vec<&'static str> = if lords_ok || k == 7 {
        ["rajju", "vedha", "gana", "rasi"].into_iter().filter(|i| item(i) == Some(false)).collect()
    } else {
        vec![]
    };
    let agreements = DASHA_ITEMS.iter().zip(items).filter(|(i, x)| *x == Some(true) || ignored.contains(i)).count();
    Dashakoota { items, ignored, agreements, pass: agreements >= 5 }
}

#[derive(Clone, Debug)]
pub struct Match {
    pub groom: Moon,
    pub bride: Moon,
    pub kootas: [f64; 8],
    pub total: f64,
    pub auspicious: bool,
    pub exceptions: Exceptions,
    pub manglik: Option<(Manglik, Manglik, bool, bool)>,
    pub dashakoota: Dashakoota,
}

/// Full match; manglik = (groom, bride, cancelled because both have it (BPHS 80.49), dosha = only one has it).
pub fn match_charts(groom: &SChart, bride: &SChart) -> Match {
    let (g, b) = (moon(groom), moon(bride));
    let k = kootas(&g, &b);
    let total = k.iter().sum::<f64>();
    let mp = match (manglik(groom), manglik(bride)) {
        (Some(mg), Some(mb)) => {
            let (pg, pb) = (mg.present, mb.present);
            Some((mg, mb, pg && pb, pg != pb))
        }
        _ => None,
    };
    Match {
        groom: g,
        bride: b,
        kootas: k,
        total,
        auspicious: total > 18.0,
        exceptions: exceptions(&g, &b, &k),
        manglik: mp,
        dashakoota: dashakoota(&g, &b),
    }
}
