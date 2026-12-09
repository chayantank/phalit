//! KP event house groups and event rules as data: KSK's Reader III groups and the events with secondary authors'
//! options. Facts only (house numbers); `refs` on each group and option is its page reference, BOOKS the printed
//! book per author. Printed books only.
#![cfg_attr(rustfmt, rustfmt_skip)]

/// A house token: a number, or badhaka (by lagna sign type, R3 p.162) / maraka (KSK's 2, 7, 12).
#[derive(Clone, Copy, Debug)]
pub enum H { N(u8), B, M }
use H::*;

pub struct Opt { pub author: &'static str, pub cusp: Option<u8>, pub support: &'static [H], pub negate: &'static [H], pub need: &'static str, pub refs: &'static str }
pub struct Event { pub name: &'static str, pub cusp: Option<u8>, pub support: Option<&'static str>, pub negate: Option<&'static str>,
                   pub secondary: bool, pub cusp_lords: bool, pub needs_planet: Option<&'static str>, pub options: &'static [Opt] }

/// (name, houses, page reference in KSK Reader III)
pub const GROUPS: &[(&str, &[u8], &str)] = &[
    ("marriage", &[2, 7, 11], "Time of Marriage, p. 300"),
    ("marriage_denial", &[1, 6, 10, 12], "Q&A 12 (horary), p. 431"),
    ("service", &[2, 6, 10], "Service example, p. 150"),
    ("service_end", &[1, 5, 9], "Retirement - when?, p. 195"),
    ("retirement", &[1, 5, 9, 12], "p. 195"),
    ("promotion", &[2, 6, 10, 11], "Reinstatement, p. 371"),
    ("business", &[2, 7, 10], "Independent Business, p. 362"),
    ("business_loss", &[5, 8, 12], "pp. 362-363"),
    ("transfer", &[3, 9, 12], "Transfer, pp. 376, 378"),
    ("children", &[2, 5, 11], "Prayer for progeny, p. 269"),
    ("children_denial", &[1, 4, 10], "p. 425"),
    ("education", &[4, 9, 11], "example, p. 150"),
    ("education_end", &[3, 5, 8], "pp. 265-266"),
    ("higher_studies_abroad", &[9, 12, 11], "Higher studies and foreign country, p. 319"),
    ("scholarship", &[4, 6, 11], "pp. 266, 268"),
    ("property_purchase", &[4, 11, 12], "Purchase of a house, p. 241"),
    ("property_disposal", &[3, 5, 10], "Disposal of a house, p. 245"),
    ("vehicle", &[4, 11], "p. 145"),
    ("foreign_travel", &[3, 9, 12], "Overseas example, pp. 314-315"),
    ("competition_win", &[1, 2, 3, 6, 10, 11], "Gain by lottery, p. 197"),
    ("competition_loss", &[4, 5, 7, 8, 9, 12], "p. 197"),
    ("money_receipt", &[2, 6, 10, 11], "Finance by borrowing, p. 204"),
    ("money_loss", &[8, 12], "p. 182"),
    ("borrowing", &[2, 6], "p. 144"),
    ("debt_repayment", &[4, 5, 8, 12], "pp. 204-205"),
    ("disease", &[6, 8, 12], "Disease, p. 280"),
    ("recovery", &[1, 5, 11], "p. 138 item 11"),
    ("imprisonment", &[2, 12], "Imprisonment, p. 407"),
    ("release", &[2, 11], "p. 407"),
    ("politics", &[1, 6, 9, 10, 11], "Will I be selected as a minister, p. 392"),
    ("pension", &[2, 10, 11], "Time of sanction of pension, p. 388"),
    ("longevity", &[1, 3, 8], "pp. 161, 165"),
    ("maraka", &[2, 7, 12], "pp. 161, 165"),
];

pub const AUTHORS: &[&str] = &["ksk", "as2", "as3", "as4", "as5", "hariharan", "khullar", "naik", "prabhaker", "progeny_romance", "shanmugam", "viswanath"];

/// The book each of AUTHORS is cited from (same order).
pub const BOOKS: &[&str] = &[
    "K.S. Krishnamurti, KP Reader III: Predictive Stellar Astrology",
    "K. Subramaniam (ed.), Astro Secrets and Krishnamurti Padhdhati, Part 2 (Krishman & Co., c. 1996)",
    "K. Subramaniam (ed.), Astro Secrets & KP Part III",
    "K. Subramaniam (ed.), Astro Secrets & KP Part IV: Rectification of Birth Time",
    "K. Subramaniam (ed.), Astro Secrets & KP Part V: Retrograde Planet",
    "K. Hariharan, K.P. How to Judge Longevity",
    "S.P. Khullar, True Astrology - Basic and Traditional Concepts",
    "Satyanarayana Naik, K.P. Dynamics",
    "Arastu Prabhaker, The Times Horary Astrology (based on K.P.)",
    "K. Subramaniam (ed.), K.P. Progeny & Romance",
    "M.P. Shanmugam, Astro Secrets and Krishnamurti Padhdhati, Part 1 (Krishman & Co., c. 1995)",
    "M.K. Viswanath, Basics of Nakshatra Padhathi",
];

pub const EVENTS: &[Event] = &[
    Event { name: "marriage", cusp: Some(7), support: Some("marriage"), negate: Some("marriage_denial"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[N(1), N(6), N(10), N(12)], need: "any", refs: "p. 14, 15, 16" },
        Opt { author: "as3", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[N(1), N(6), N(10)], need: "any", refs: "p. 112-113" },
        Opt { author: "as4", cusp: Some(7), support: &[N(2), N(7), N(11), N(8), N(1), N(5)], negate: &[], need: "any", refs: "p. 114" },
        Opt { author: "naik", cusp: Some(7), support: &[N(2), N(5), N(11)], negate: &[], need: "all", refs: "p. 52" },
        Opt { author: "prabhaker", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "case 26 comments, p. 138; case 29, pp. 144-145" },
        Opt { author: "progeny_romance", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "pp. 170-171 (art. 'My Experiments about Marriage')" },
        Opt { author: "shanmugam", cusp: Some(7), support: &[N(2), N(3), N(7), N(11)], negate: &[N(6), N(10), N(12)], need: "any", refs: "p. 179" },
    ] },
    Event { name: "service", cusp: Some(2), support: Some("service"), negate: Some("service_end"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(10), support: &[N(2), N(6), N(10)], negate: &[], need: "all", refs: "p. 12" },
        Opt { author: "as4", cusp: None, support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 100" },
        Opt { author: "as5", cusp: Some(10), support: &[N(2), N(6), N(10)], negate: &[N(1), N(5), N(9)], need: "any", refs: "p. 191" },
        Opt { author: "naik", cusp: Some(10), support: &[N(2), N(6), N(10)], negate: &[], need: "all", refs: "p. 46" },
        Opt { author: "prabhaker", cusp: None, support: &[N(2), N(6), N(10)], negate: &[], need: "any", refs: "case 30, p. 146" },
        Opt { author: "shanmugam", cusp: Some(10), support: &[N(2), N(10), N(11)], negate: &[N(5), N(8), N(12)], need: "any", refs: "p. 192" },
    ] },
    Event { name: "promotion", cusp: Some(11), support: Some("promotion"), negate: Some("service_end"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(10), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 147, 148, 149, 150" },
        Opt { author: "as3", cusp: Some(10), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 49, 55" },
        Opt { author: "as5", cusp: Some(11), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 187-188" },
        Opt { author: "naik", cusp: Some(11), support: &[N(2), N(6), N(10)], negate: &[], need: "all", refs: "p. 46" },
        Opt { author: "prabhaker", cusp: None, support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "cases 35-37, pp. 156-161" },
        Opt { author: "shanmugam", cusp: Some(6), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 157" },
    ] },
    Event { name: "business", cusp: Some(7), support: Some("business"), negate: Some("business_loss"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(2), N(7), N(10)], negate: &[], need: "any", refs: "p. 189-190" },
        Opt { author: "naik", cusp: Some(10), support: &[N(2), N(7), N(10), N(11)], negate: &[], need: "all", refs: "p. 46" },
        Opt { author: "shanmugam", cusp: Some(7), support: &[N(7), N(11)], negate: &[], need: "all", refs: "p. 179" },
    ] },
    Event { name: "retirement", cusp: None, support: Some("retirement"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as5", cusp: None, support: &[N(1), N(5), N(9), N(8)], negate: &[N(2), N(6), N(10)], need: "any", refs: "p. 110" },
    ] },
    Event { name: "transfer", cusp: None, support: Some("transfer"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: None, support: &[N(3), N(6), N(12)], negate: &[], need: "any", refs: "p. 224" },
        Opt { author: "as3", cusp: Some(4), support: &[N(3), N(10), N(12)], negate: &[N(2), N(4), N(10), N(11)], need: "all", refs: "p. 46" },
        Opt { author: "as5", cusp: None, support: &[N(3), N(10), N(12)], negate: &[], need: "any", refs: "p. 36-37; p. 109" },
        Opt { author: "naik", cusp: Some(10), support: &[N(3), N(10), N(12)], negate: &[], need: "all", refs: "p. 46" },
        Opt { author: "prabhaker", cusp: Some(10), support: &[N(3), N(10), N(12)], negate: &[], need: "any", refs: "case 10, p. 105; case 32, pp. 150-151" },
        Opt { author: "shanmugam", cusp: Some(10), support: &[N(3), N(10), N(12)], negate: &[], need: "all", refs: "p. 192" },
    ] },
    Event { name: "children", cusp: Some(5), support: Some("children"), negate: Some("children_denial"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[N(1), N(4), N(10)], need: "any", refs: "p. 247" },
        Opt { author: "as3", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[N(1), N(4), N(10)], need: "all", refs: "p. 12; p. 47" },
        Opt { author: "as5", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[], need: "any", refs: "p. 132; p. 182-183" },
        Opt { author: "naik", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[], need: "all", refs: "p. 43" },
        Opt { author: "progeny_romance", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[N(1), N(4), N(10)], need: "any", refs: "pp. 1-2 (art. 'Progeny & Romance')" },
        Opt { author: "shanmugam", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[N(4), N(6), N(10), N(12)], need: "any", refs: "p. 152" },
    ] },
    Event { name: "education", cusp: Some(4), support: Some("education"), negate: Some("education_end"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(4), support: &[N(2), N(4), N(9), N(10), N(11)], negate: &[N(3), N(5), N(8)], need: "any", refs: "p. 2, 3, 4" },
        Opt { author: "as3", cusp: Some(4), support: &[N(4), N(9), N(11)], negate: &[N(8), N(12)], need: "any", refs: "p. 45" },
        Opt { author: "as5", cusp: Some(4), support: &[N(6), N(11), N(2), N(10)], negate: &[N(3), N(12), N(8)], need: "all", refs: "p. 81-82" },
        Opt { author: "naik", cusp: Some(4), support: &[N(11)], negate: &[], need: "all", refs: "p. 45" },
        Opt { author: "prabhaker", cusp: None, support: &[N(4), N(9), N(11)], negate: &[], need: "any", refs: "case 12, p. 109; case 13, p. 112" },
        Opt { author: "shanmugam", cusp: Some(4), support: &[N(4), N(9), N(11)], negate: &[N(3), N(12)], need: "all", refs: "p. 117, 118" },
    ] },
    Event { name: "higher_studies_abroad", cusp: Some(9), support: Some("higher_studies_abroad"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "property_purchase", cusp: Some(4), support: Some("property_purchase"), negate: Some("property_disposal"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: None, support: &[N(4), N(11), N(12)], negate: &[], need: "any", refs: "p. 24, 25" },
        Opt { author: "as3", cusp: Some(4), support: &[N(4), N(11), N(12)], negate: &[], need: "all", refs: "p. 12; repeated p. 44, 46" },
        Opt { author: "naik", cusp: Some(4), support: &[N(4), N(11), N(12)], negate: &[], need: "all", refs: "p. 53" },
        Opt { author: "prabhaker", cusp: Some(4), support: &[N(2), N(4), N(11), N(12)], negate: &[N(6)], need: "any", refs: "case 15, pp. 115-116" },
        Opt { author: "shanmugam", cusp: Some(4), support: &[N(4), N(11), N(12)], negate: &[], need: "all", refs: "p. 142" },
    ] },
    Event { name: "vehicle", cusp: Some(4), support: Some("vehicle"), negate: None, secondary: false, cusp_lords: false, needs_planet: Some("venus"), options: &[
        Opt { author: "as3", cusp: None, support: &[N(4), N(9), N(10), N(11)], negate: &[], need: "any", refs: "p. 69-70" },
        Opt { author: "as5", cusp: Some(4), support: &[N(4), N(9), N(11)], negate: &[N(3), N(8), N(10)], need: "any", refs: "p. 23-24" },
        Opt { author: "naik", cusp: Some(4), support: &[N(4), N(6), N(11)], negate: &[], need: "all", refs: "p. 53" },
        Opt { author: "shanmugam", cusp: Some(4), support: &[N(2), N(3), N(4), N(5), N(9), N(10), N(11), N(12)], negate: &[], need: "any", refs: "p. 136, 137" },
    ] },
    Event { name: "foreign_travel", cusp: Some(12), support: Some("foreign_travel"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(12), support: &[N(3), N(9), N(12)], negate: &[], need: "any", refs: "p. 216" },
        Opt { author: "as3", cusp: Some(12), support: &[N(3), N(9), N(12)], negate: &[], need: "any", refs: "p. 58; p. 89" },
        Opt { author: "naik", cusp: Some(9), support: &[N(3), N(7), N(12)], negate: &[N(2), N(5), N(6), N(8), N(11)], need: "all", refs: "pp. 55-56" },
        Opt { author: "prabhaker", cusp: Some(11), support: &[N(9), N(11), N(12)], negate: &[], need: "all", refs: "case 31, pp. 148-149" },
        Opt { author: "shanmugam", cusp: Some(9), support: &[N(3), N(9), N(12)], negate: &[], need: "any", refs: "p. 188" },
    ] },
    Event { name: "litigation_competition", cusp: None, support: Some("competition_win"), negate: Some("competition_loss"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(1), support: &[N(1), N(2), N(3), N(6), N(10), N(11)], negate: &[N(5), N(7), N(8), N(12)], need: "any", refs: "p. 100, 101, 102" },
        Opt { author: "as3", cusp: Some(6), support: &[N(1), N(6), N(11)], negate: &[], need: "all", refs: "p. 50, 43" },
        Opt { author: "naik", cusp: Some(7), support: &[N(2), N(6), N(11)], negate: &[], need: "all", refs: "p. 48" },
        Opt { author: "prabhaker", cusp: Some(6), support: &[N(6)], negate: &[], need: "any", refs: "case 22, pp. 128-129" },
        Opt { author: "shanmugam", cusp: Some(6), support: &[N(6), N(7), N(11)], negate: &[], need: "any", refs: "p. 157" },
    ] },
    Event { name: "money_gain", cusp: Some(11), support: Some("money_receipt"), negate: Some("money_loss"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(2), support: &[N(2), N(6), N(10), N(11)], negate: &[N(8), N(12)], need: "any", refs: "p. 21, 22, 23" },
        Opt { author: "as3", cusp: Some(2), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 173" },
        Opt { author: "as4", cusp: Some(2), support: &[N(2)], negate: &[N(12)], need: "all", refs: "p. 52" },
        Opt { author: "as5", cusp: Some(2), support: &[N(2), N(6), N(10), N(11)], negate: &[], need: "any", refs: "p. 15" },
        Opt { author: "naik", cusp: Some(8), support: &[N(2), N(6), N(11)], negate: &[], need: "all", refs: "p. 50" },
        Opt { author: "prabhaker", cusp: Some(2), support: &[N(2), N(11)], negate: &[N(1)], need: "any", refs: "case 9, pp. 102-103" },
        Opt { author: "shanmugam", cusp: Some(2), support: &[N(2), N(6), N(10), N(11)], negate: &[N(5), N(8), N(12)], need: "all", refs: "p. 65, 66" },
    ] },
    Event { name: "borrowing", cusp: Some(6), support: Some("borrowing"), negate: Some("debt_repayment"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(6), support: &[N(2), N(6), N(11)], negate: &[], need: "any", refs: "p. 50-51" },
        Opt { author: "prabhaker", cusp: Some(6), support: &[N(6)], negate: &[], need: "any", refs: "case 23, p. 131; case 25, pp. 135-136" },
    ] },
    Event { name: "debt_repayment", cusp: Some(12), support: Some("debt_repayment"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(12), support: &[N(5), N(8), N(12)], negate: &[], need: "any", refs: "p. 53; p. 97-98" },
        Opt { author: "prabhaker", cusp: Some(12), support: &[N(12)], negate: &[], need: "any", refs: "case 48, pp. 184-185" },
    ] },
    Event { name: "disease", cusp: Some(1), support: Some("disease"), negate: Some("recovery"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(6), support: &[N(6), N(8), N(12)], negate: &[], need: "any", refs: "p. 49" },
        Opt { author: "hariharan", cusp: Some(1), support: &[N(6)], negate: &[], need: "any", refs: "pp. 36, 58" },
        Opt { author: "naik", cusp: Some(1), support: &[N(1), N(6)], negate: &[], need: "all", refs: "p. 44" },
        Opt { author: "prabhaker", cusp: Some(1), support: &[N(6)], negate: &[], need: "any", refs: "case 1, p. 86" },
        Opt { author: "shanmugam", cusp: Some(6), support: &[N(1), N(6)], negate: &[], need: "all", refs: "p. 153" },
    ] },
    Event { name: "recovery", cusp: Some(11), support: Some("recovery"), negate: Some("disease"), secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(5), N(11)], negate: &[N(6), N(12)], need: "all", refs: "p. 58" },
        Opt { author: "hariharan", cusp: None, support: &[N(11)], negate: &[N(6)], need: "any", refs: "p. 14" },
        Opt { author: "naik", cusp: Some(1), support: &[N(5), N(11)], negate: &[], need: "all", refs: "p. 44" },
        Opt { author: "shanmugam", cusp: Some(1), support: &[N(1), N(3), N(5)], negate: &[], need: "any", refs: "p. 118" },
    ] },
    Event { name: "imprisonment", cusp: None, support: Some("imprisonment"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: None, support: &[N(2), N(3), N(8), N(12)], negate: &[], need: "any", refs: "p. 92, 93" },
        Opt { author: "as3", cusp: Some(12), support: &[N(2), N(3), N(8), N(12)], negate: &[], need: "all", refs: "p. 58" },
        Opt { author: "naik", cusp: Some(12), support: &[N(3), N(8), N(12)], negate: &[], need: "all", refs: "p. 48" },
        Opt { author: "prabhaker", cusp: Some(12), support: &[N(12), N(4)], negate: &[], need: "any", refs: "case 5, p. 94; case 46, pp. 180-181" },
    ] },
    Event { name: "politics", cusp: Some(10), support: Some("politics"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(1), N(6), N(10), N(11)], negate: &[N(5), N(8), N(12)], need: "all", refs: "p. 57" },
        Opt { author: "naik", cusp: Some(5), support: &[N(1), N(6), N(11)], negate: &[], need: "all", refs: "p. 46" },
        Opt { author: "prabhaker", cusp: Some(5), support: &[N(5), N(11)], negate: &[], need: "any", refs: "p. 58; case 7, p. 98; case 43, p. 175" },
        Opt { author: "shanmugam", cusp: Some(9), support: &[N(2), N(9), N(10), N(11)], negate: &[N(5), N(8)], need: "any", refs: "p. 184, 185" },
    ] },
    Event { name: "pension", cusp: None, support: Some("pension"), negate: None, secondary: false, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "danger_to_life", cusp: Some(8), support: Some("maraka"), negate: Some("longevity"), secondary: false, cusp_lords: true, needs_planet: None, options: &[
        Opt { author: "as2", cusp: None, support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "p. 97, 98" },
        Opt { author: "as3", cusp: Some(1), support: &[N(2), N(7), N(12), B], negate: &[N(1), N(3), N(8)], need: "any", refs: "p. 148-149" },
        Opt { author: "as5", cusp: Some(1), support: &[N(2), N(7), N(12), N(6), N(8), B], negate: &[N(1), N(5), N(9), N(10), N(3), N(8)], need: "any", refs: "p. 240-241" },
        Opt { author: "hariharan", cusp: Some(1), support: &[N(2), N(7), N(12)], negate: &[], need: "any", refs: "pp. 7-9" },
        Opt { author: "naik", cusp: Some(1), support: &[N(2), N(7), N(12), N(6), N(8)], negate: &[], need: "all", refs: "p. 44" },
        Opt { author: "shanmugam", cusp: Some(8), support: &[N(2), N(7)], negate: &[], need: "all", refs: "p. 180, 181" },
    ] },
    Event { name: "accident", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(8), support: &[N(8)], negate: &[], need: "any", refs: "p. 57, 58, 62" },
        Opt { author: "as3", cusp: Some(8), support: &[N(1), N(8)], negate: &[], need: "all", refs: "p. 54; p. 37" },
        Opt { author: "hariharan", cusp: Some(1), support: &[N(8)], negate: &[], need: "any", refs: "pp. 36, 58" },
        Opt { author: "naik", cusp: Some(1), support: &[N(6), N(8), N(12)], negate: &[], need: "all", refs: "p. 44" },
    ] },
    Event { name: "suicide", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(8), support: &[N(1), N(6), N(7), N(8), N(12)], negate: &[], need: "any", refs: "p. 118, 182, 208" },
    ] },
    Event { name: "foreign_settlement", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(12), support: &[N(3), N(9), N(12)], negate: &[], need: "all", refs: "p. 112" },
        Opt { author: "naik", cusp: Some(1), support: &[N(9), N(12)], negate: &[], need: "all", refs: "p. 47" },
    ] },
    Event { name: "second_marriage", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(2), support: &[N(2), N(7)], negate: &[], need: "all", refs: "p. 131" },
        Opt { author: "as3", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "p. 41, 52, 116" },
        Opt { author: "progeny_romance", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "pp. 59-60" },
        Opt { author: "naik", cusp: Some(9), support: &[N(2), N(7), N(11)], negate: &[], need: "all", refs: "p. 52" },
    ] },
    Event { name: "journey", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(3), support: &[N(1), N(3), N(12)], negate: &[], need: "any", refs: "p. 135" },
    ] },
    Event { name: "love", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(5), support: &[N(5), N(7), N(11)], negate: &[N(6)], need: "all", refs: "p. 144, 147" },
        Opt { author: "as3", cusp: Some(5), support: &[N(7), N(11)], negate: &[N(6), N(12)], need: "all", refs: "p. 48" },
        Opt { author: "progeny_romance", cusp: Some(7), support: &[N(5), N(11)], negate: &[], need: "all", refs: "pp. 32-33 (art. 'Love Marriage')" },
        Opt { author: "naik", cusp: Some(5), support: &[N(3), N(9), N(5), N(11)], negate: &[], need: "all", refs: "p. 52" },
        Opt { author: "prabhaker", cusp: Some(5), support: &[N(5), N(7), N(11)], negate: &[], need: "all", refs: "case 17, p. 120" },
    ] },
    Event { name: "child_gender", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[], need: "any", refs: "p. 83-84" },
        Opt { author: "progeny_romance", cusp: Some(5), support: &[N(2), N(5), N(11)], negate: &[], need: "any", refs: "pp. 154-157 (art. 'Child of Desired Sex (Natal)')" },
        Opt { author: "prabhaker", cusp: Some(5), support: &[N(5)], negate: &[], need: "any", refs: "case 11, pp. 106-107; case 21, pp. 126-127" },
    ] },
    Event { name: "children_count", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(5), support: &[N(2), N(5), N(7), N(11)], negate: &[], need: "all", refs: "p. 43" },
    ] },
    Event { name: "abortion", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(5), support: &[N(4), N(12)], negate: &[], need: "all", refs: "p. 151" },
        Opt { author: "naik", cusp: Some(5), support: &[N(4), N(10), N(12), N(1)], negate: &[], need: "all", refs: "p. 43" },
    ] },
    Event { name: "lottery_speculation", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(5), support: &[N(2), N(5), N(6), N(8), N(10), N(11)], negate: &[], need: "any", refs: "p. 152" },
        Opt { author: "as2", cusp: Some(5), support: &[N(6), N(11)], negate: &[N(4), N(8), N(12)], need: "any", refs: "p. 106, 107" },
        Opt { author: "as3", cusp: Some(3), support: &[N(3), N(8), N(11)], negate: &[], need: "all", refs: "p. 12, 42" },
        Opt { author: "naik", cusp: Some(5), support: &[N(6), N(11)], negate: &[], need: "all", refs: "p. 46" },
    ] },
    Event { name: "divorce_separation", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(6), support: &[N(7), N(12)], negate: &[], need: "all", refs: "p. 156" },
        Opt { author: "as2", cusp: Some(7), support: &[N(1), N(6), N(10)], negate: &[], need: "any", refs: "p. 33, 34, 35, 36" },
        Opt { author: "as3", cusp: Some(11), support: &[N(1), N(6), N(10), N(12)], negate: &[N(2), N(7), N(11)], need: "any", refs: "p. 115-116" },
        Opt { author: "progeny_romance", cusp: Some(7), support: &[N(2), N(7)], negate: &[N(1), N(4), N(6), N(10), N(12)], need: "any", refs: "pp. 57-59 (art. 'Marriage & Romance Life')" },
        Opt { author: "naik", cusp: Some(5), support: &[N(6), N(7), N(11), N(12)], negate: &[], need: "all", refs: "p. 52" },
        Opt { author: "prabhaker", cusp: Some(7), support: &[N(6)], negate: &[], need: "any", refs: "pp. 55-56; case 28 comments, p. 142" },
    ] },
    Event { name: "multiple_marriage", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(7), support: &[N(2), N(7)], negate: &[], need: "all", refs: "p. 159, 180" },
        Opt { author: "as2", cusp: Some(7), support: &[N(2), N(7), N(11)], negate: &[], need: "any", refs: "p. 247" },
        Opt { author: "prabhaker", cusp: Some(7), support: &[N(2), N(7)], negate: &[], need: "all", refs: "case 28, p. 142" },
    ] },
    Event { name: "widow_marriage", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(7), support: &[N(2), N(7), N(8), N(11)], negate: &[], need: "any", refs: "p. 180, 182, 183" },
    ] },
    Event { name: "inheritance", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "shanmugam", cusp: Some(8), support: &[N(3), N(6), N(8), N(10), N(11)], negate: &[], need: "any", refs: "p. 182" },
    ] },
    Event { name: "cheating", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(2), support: &[N(6), N(10)], negate: &[N(5), N(8), N(12)], need: "any", refs: "p. 107, 108" },
    ] },
    Event { name: "raid", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as2", cusp: Some(12), support: &[N(3), N(6)], negate: &[], need: "all", refs: "p. 110" },
    ] },
    Event { name: "timing", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "horary", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "reunion", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(2), N(7), N(11)], negate: &[], need: "all", refs: "p. 12, 56" },
    ] },
    Event { name: "tenant", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(4), N(6), N(11)], negate: &[], need: "any", refs: "p. 12, 50" },
    ] },
    Event { name: "lost_property", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(2), N(6), N(11)], negate: &[N(5), N(8), N(12)], need: "all", refs: "p. 13, 56-57, 76" },
    ] },
    Event { name: "missing_person", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(2), N(4), N(6), N(11)], negate: &[], need: "all", refs: "p. 13, 56" },
        Opt { author: "naik", cusp: Some(4), support: &[N(7), N(8), N(11)], negate: &[], need: "all", refs: "p. 48" },
    ] },
    Event { name: "residence_change", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(4), support: &[N(3), N(12)], negate: &[], need: "all", refs: "p. 46" },
    ] },
    Event { name: "marital_happiness", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(11), support: &[N(2), N(5), N(7), N(11)], negate: &[], need: "any", refs: "p. 52, 57-58" },
        Opt { author: "as5", cusp: Some(7), support: &[N(2), N(11)], negate: &[N(6), N(12)], need: "any", refs: "p. 115" },
    ] },
    Event { name: "surgery", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(8), support: &[N(6), N(8), N(12)], negate: &[], need: "any", refs: "p. 54" },
        Opt { author: "naik", cusp: Some(1), support: &[N(6), N(8), N(12)], negate: &[], need: "all", refs: "p. 44" },
    ] },
    Event { name: "pilgrimage", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "as3", cusp: Some(9), support: &[N(3), N(9), N(10)], negate: &[], need: "all", refs: "p. 54-55" },
    ] },
    Event { name: "vehicle_sale", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "adoption", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "progeny_romance", cusp: Some(4), support: &[N(8)], negate: &[], need: "any", refs: "p. 279 (art. 'Adoption')" },
    ] },
    Event { name: "hospitalisation", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "hariharan", cusp: Some(1), support: &[N(12)], negate: &[], need: "any", refs: "pp. 36, 58" },
    ] },
    Event { name: "child_health", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(5), support: &[N(5), N(10), N(12), N(4)], negate: &[], need: "all", refs: "p. 43" },
    ] },
    Event { name: "delivery", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(8), support: &[N(1), N(5), N(11)], negate: &[], need: "all", refs: "p. 43" },
    ] },
    Event { name: "assault", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(5), support: &[N(8), N(12)], negate: &[], need: "all", refs: "p. 44" },
    ] },
    Event { name: "meetings", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(3), support: &[N(6), N(11)], negate: &[], need: "all", refs: "p. 45" },
    ] },
    Event { name: "lost_document", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(3), support: &[N(7), N(12)], negate: &[], need: "all", refs: "p. 45" },
    ] },
    Event { name: "travel", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(9), support: &[N(11)], negate: &[], need: "all", refs: "p. 46" },
    ] },
    Event { name: "sports", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(5), support: &[N(1), N(6), N(11)], negate: &[], need: "all", refs: "p. 46" },
    ] },
    Event { name: "spiritual", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(1), support: &[N(5), N(9), N(11), N(12)], negate: &[], need: "all", refs: "p. 46" },
    ] },
    Event { name: "status", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(1), support: &[N(1), N(5), N(10)], negate: &[], need: "all", refs: "p. 51" },
    ] },
    Event { name: "illicit_relation", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(7), support: &[N(2), N(5)], negate: &[], need: "all", refs: "p. 52" },
    ] },
    Event { name: "enemies", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(12), support: &[N(8), N(12)], negate: &[], need: "all", refs: "p. 52" },
    ] },
    Event { name: "residence", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(1), support: &[N(3), N(12)], negate: &[], need: "all", refs: "p. 53" },
    ] },
    Event { name: "theft", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(2), support: &[N(7), N(12)], negate: &[], need: "all", refs: "p. 54" },
    ] },
    Event { name: "misc", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "naik", cusp: Some(1), support: &[N(8), N(12)], negate: &[], need: "all", refs: "p. 54" },
    ] },
    Event { name: "general_promise", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "significators", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "horary_general", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "prabhaker", cusp: Some(1), support: &[N(5), N(11)], negate: &[N(8), N(12)], need: "any", refs: "pp. 76-77" },
    ] },
    Event { name: "retrograde", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "marital_harmony", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "extramarital", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "prabhaker", cusp: Some(7), support: &[N(2), N(11)], negate: &[], need: "any", refs: "case 28 comments, p. 142" },
    ] },
    Event { name: "gain_through_spouse", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "prabhaker", cusp: Some(7), support: &[N(11)], negate: &[], need: "any", refs: "case 28 comments, p. 143" },
    ] },
    Event { name: "popularity", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "lost_article", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
        Opt { author: "prabhaker", cusp: Some(11), support: &[N(2), N(11)], negate: &[N(12)], need: "any", refs: "case 41, pp. 170-171; case 42, p. 173" },
    ] },
    Event { name: "delay", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
    Event { name: "return_home", cusp: None, support: None, negate: None, secondary: true, cusp_lords: false, needs_planet: None, options: &[
    ] },
];
