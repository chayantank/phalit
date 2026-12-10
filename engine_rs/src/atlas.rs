//! Atlas + historical time zones: norm, search, resolve, to_ut, from_ut, as tools/atlas.py (which builds the atlas).
//! Zones: the TZif files of the PyPI `tzdata` 2026.6 package (IANA 2026f), i.e. the exact bytes Python's zoneinfo
//! reads, packed into vendor/tzdata/tzdata.bin and read with a port of zoneinfo's lookup (same fold/gap semantics).
//! Overrides: data/geo/tz_overrides_south_asia.yaml, embedded at compile time.
//! Datetimes are naive "seconds since 1970-01-01" on the proleptic Gregorian calendar (local wall clock or UTC);
//! offsets are seconds east of UTC. shortcut: whole seconds only (Python keeps microseconds); birth times are whole.

use rusqlite::{Connection, OpenFlags, Row};
use std::collections::HashMap;
use std::sync::OnceLock;
use unicode_normalization::{char::canonical_combining_class, UnicodeNormalization};
use unicode_properties::{GeneralCategoryGroup as G, UnicodeGeneralCategory};

pub const TZDATA_VERSION: &str = "2026.6";
static TZBLOB: &[u8] = include_bytes!("../vendor/tzdata/tzdata.bin");
static OVERRIDES: &str = include_str!("../../data/geo/tz_overrides_south_asia.yaml");

// ---------------------------------------------------------------- calendar

pub fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y - era * 400;
    let doy = (153 * ((m + 9) % 12) + 2) / 5 + d - 1;
    era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468
}

pub fn civil_from_days(z: i64) -> (i64, i64, i64) {
    let z = z + 719468;
    let era = z.div_euclid(146097);
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let (d, m) = (doy - (153 * mp + 2) / 5 + 1, if mp < 10 { mp + 3 } else { mp - 9 });
    (yoe + era * 400 + (m <= 2) as i64, m, d)
}

/// (y, mo, d, h, mi, s) -> naive seconds since 1970-01-01.
pub fn naive(y: i64, mo: i64, d: i64, h: i64, mi: i64, s: i64) -> i64 {
    days_from_civil(y, mo, d) * 86400 + h * 3600 + mi * 60 + s
}

/// naive seconds -> (y, mo, d, h, mi, s).
pub fn ymdhms(t: i64) -> (i64, i64, i64, i64, i64, i64) {
    let (y, mo, d) = civil_from_days(t.div_euclid(86400));
    let s = t.rem_euclid(86400);
    (y, mo, d, s / 3600, s % 3600 / 60, s % 60)
}

fn year(t: i64) -> i64 {
    ymdhms(t).0
}

fn fmt_minute(t: i64) -> String {
    let (y, mo, d, h, mi, _) = ymdhms(t);
    format!("{y:04}-{mo:02}-{d:02} {h:02}:{mi:02}")
}

fn is_leap(y: i64) -> bool {
    y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)
}

// ---------------------------------------------------------------- IANA zones (port of CPython zoneinfo)

#[derive(Clone, Debug, PartialEq)]
struct Tti {
    off: i64,
    abbr: String,
}

#[derive(Debug)]
struct DayRule {
    kind: (i64, i64, i64), // Mm.w.d as (m, w, d); n or Jn as (0, n, julian)
    time: i64,
}

impl DayRule {
    fn epoch(&self, year: i64) -> i64 {
        let before = days_from_civil(year, 1, 1); // zoneinfo's _post_epoch_days_before_year + 1
        let day = match self.kind {
            (0, n, julian) => before - 1 + n + (julian == 1 && n >= 60 && is_leap(year)) as i64,
            (m, w, d) => {
                let first = days_from_civil(year, m, 1);
                let dim = days_from_civil(year + (m == 12) as i64, m % 12 + 1, 1) - first;
                let mut md = (d - ((first + 3).rem_euclid(7) + 1)).rem_euclid(7) + 1 + (w - 1) * 7;
                if md > dim {
                    md -= 7;
                }
                first + md - 1
            }
        };
        day * 86400 + self.time
    }
}

#[derive(Debug)]
enum After {
    Fixed(Tti),
    Rule { std: Tti, dst: Tti, diff: i64, start: DayRule, end: DayRule },
}

impl After {
    fn info(&self, ts: i64, year: i64, fold: usize) -> &Tti {
        match self {
            After::Fixed(t) => t,
            After::Rule { std, dst, diff, start, end } => {
                let (mut s, mut e) = (start.epoch(year), end.epoch(year));
                if (fold == 1) == (*diff >= 0) {
                    e -= diff
                } else {
                    s += diff
                }
                let isdst = if s < e { s <= ts && ts < e } else { !(e <= ts && ts < s) };
                if isdst {
                    dst
                } else {
                    std
                }
            }
        }
    }

    fn info_fromutc(&self, ts: i64, year: i64) -> (&Tti, bool) {
        let After::Rule { std, dst, diff, start, end } = self else { unreachable!() };
        let (s, e) = (start.epoch(year) - std.off, end.epoch(year) - dst.off);
        let isdst = if s < e { s <= ts && ts < e } else { !(e <= ts && ts < s) };
        let (a0, a1) = if *diff > 0 { (e, e + diff) } else { (s, s - diff) };
        (if isdst { dst } else { std }, a0 <= ts && ts < a1)
    }
}

#[derive(Debug)]
struct Zone {
    trans_utc: Vec<i64>,
    trans_local: [Vec<i64>; 2],
    ttis: Vec<Tti>, // in effect after each transition
    before: Tti,
    after: After,
}

impl Zone {
    /// Wall-clock time (naive seconds) + fold -> reading, as ZoneInfo.utcoffset/tzname.
    fn find(&self, ts: i64, fold: usize) -> &Tti {
        let lt = &self.trans_local[fold];
        if !lt.is_empty() && ts < lt[0] {
            &self.before
        } else if lt.is_empty() || ts > *lt.last().unwrap() {
            self.after.info(ts, year(ts), fold)
        } else {
            &self.ttis[lt.partition_point(|&x| x <= ts) - 1]
        }
    }

    /// UTC (naive seconds) -> (reading, fold), as ZoneInfo.fromutc in CPython's C module (_zoneinfo.c), which
    /// unlike the pure-Python twin also detects the fold right after the last listed transition.
    fn fromutc(&self, ts: i64) -> (&Tti, bool) {
        let tu = &self.trans_utc;
        let n = tu.len();
        if n >= 1 && ts < tu[0] {
            return (&self.before, false);
        }
        if n == 0 || ts > tu[n - 1] {
            let (tti, mut fold) = match &self.after {
                After::Fixed(t) => (t, false),
                a => a.info_fromutc(ts, year(ts)),
            };
            if n > 0 {
                let prev = if n == 1 { &self.before } else { &self.ttis[n - 2] };
                let diff = prev.off - tti.off;
                fold |= diff > 0 && ts < tu[n - 1] + diff;
            }
            return (tti, fold);
        }
        let idx = tu.partition_point(|&x| x <= ts);
        let (prev, tti) =
            if idx >= 2 { (&self.ttis[idx - 2], &self.ttis[idx - 1]) } else { (&self.before, &self.ttis[0]) };
        (tti, prev.off - tti.off > ts - tu[idx - 1])
    }
}

fn be(b: &[u8], i: usize, n: usize) -> i64 {
    let v = b[i..i + n].iter().fold(0u64, |a, &x| a << 8 | x as u64);
    if n == 4 {
        v as u32 as i32 as i64
    } else {
        v as i64
    }
}

fn parse_tzif(b: &[u8]) -> Zone {
    let cnt = |at: usize| -> Vec<usize> { (0..6).map(|k| be(b, at + 20 + 4 * k, 4) as usize).collect() };
    let c = cnt(0); // isutcnt isstdcnt leapcnt timecnt typecnt charcnt
    assert!(&b[..4] == b"TZif" && b[4] >= b'2', "TZif v2+ expected");
    let h2 = 44 + c[3] * 5 + c[4] * 6 + c[5] + c[2] * 8 + c[1] + c[0];
    let [isut, isstd, leap, timecnt, typecnt, charcnt] = cnt(h2)[..] else { unreachable!() };
    let mut p = h2 + 44;
    let trans_utc: Vec<i64> = (0..timecnt).map(|i| be(b, p + 8 * i, 8)).collect();
    p += 8 * timecnt;
    let idx: Vec<usize> = b[p..p + timecnt].iter().map(|&x| x as usize).collect();
    p += timecnt;
    let types: Vec<(i64, bool, usize)> =
        (0..typecnt).map(|i| (be(b, p + 6 * i, 4), b[p + 6 * i + 4] != 0, b[p + 6 * i + 5] as usize)).collect();
    p += 6 * typecnt;
    let chars = &b[p..p + charcnt];
    p += charcnt + isut + isstd + leap * 12;
    let abbr = |i: usize| {
        String::from_utf8_lossy(&chars[i..i + chars[i..].iter().position(|&x| x == 0).unwrap()]).into_owned()
    };
    let tt: Vec<Tti> = types.iter().map(|&(off, _, a)| Tti { off, abbr: abbr(a) }).collect();
    assert_eq!(b[p], b'\n');
    let footer = std::str::from_utf8(&b[p + 1..p + 1 + b[p + 1..].iter().position(|&x| x == b'\n').unwrap()]).unwrap();

    let mut trans_local = [trans_utc.clone(), trans_utc.clone()];
    for i in 0..timecnt {
        let (a, z) = (tt[if i == 0 { 0 } else { idx[i - 1] }].off, tt[idx[i]].off);
        trans_local[0][i] += a.max(z);
        trans_local[1][i] += a.min(z);
    }
    let ttis: Vec<Tti> = idx.iter().map(|&i| tt[i].clone()).collect();
    let before = types.iter().position(|t| !t.1).map(|i| tt[i].clone()).unwrap_or_else(|| ttis[0].clone());
    let after = if footer.is_empty() {
        After::Fixed(ttis.last().unwrap_or(tt.last().unwrap()).clone())
    } else {
        parse_posix(footer)
    };
    Zone { trans_utc, trans_local, ttis, before, after }
}

/// POSIX TZ string (TZif footer) -> After, as zoneinfo._parse_tz_str: std offset [dst [offset] ,start[/time],end[/time]].
/// Panics on malformed data (embedded and tested).
fn parse_posix(s: &str) -> After {
    let mut i = 0;
    let std = Tti { abbr: posix_name(s, &mut i), off: -posix_hms(s, &mut i) };
    if i == s.len() {
        return After::Fixed(std);
    }
    let abbr = posix_name(s, &mut i);
    let off = if s.as_bytes()[i] != b',' { -posix_hms(s, &mut i) } else { std.off + 3600 };
    let (start, end) = (posix_day(s, &mut i), posix_day(s, &mut i));
    After::Rule { diff: off - std.off, std, dst: Tti { off, abbr }, start, end }
}

fn posix_name(s: &str, i: &mut usize) -> String {
    let (b, st) = (s.as_bytes(), *i);
    if b[st] == b'<' {
        *i = st + s[st..].find('>').unwrap() + 1;
        return s[st + 1..*i - 1].into();
    }
    while *i < b.len() && b[*i].is_ascii_alphabetic() {
        *i += 1
    }
    s[st..*i].into()
}

fn posix_num(s: &str, i: &mut usize) -> i64 {
    let st = *i;
    while *i < s.len() && s.as_bytes()[*i].is_ascii_digit() {
        *i += 1
    }
    s[st..*i].parse().unwrap()
}

/// [+-]h[:mm[:ss]] -> seconds, sign as written.
fn posix_hms(s: &str, i: &mut usize) -> i64 {
    let b = s.as_bytes();
    let neg = b[*i] == b'-';
    if neg || b[*i] == b'+' {
        *i += 1
    }
    let mut t = posix_num(s, i) * 3600;
    for unit in [60, 1] {
        if *i < b.len() && b[*i] == b':' {
            *i += 1;
            t += posix_num(s, i) * unit;
        }
    }
    if neg {
        -t
    } else {
        t
    }
}

fn posix_day(s: &str, i: &mut usize) -> DayRule {
    let b = s.as_bytes();
    *i += 1; // ','
    let kind = if b[*i] == b'M' {
        let mut n = || {
            *i += 1;
            posix_num(s, i)
        }; // skips 'M' and each '.'
        (n(), n(), n())
    } else {
        let julian = (b[*i] == b'J') as i64;
        *i += julian as usize;
        (0, posix_num(s, i), julian)
    };
    let time = if *i < b.len() && b[*i] == b'/' {
        *i += 1;
        posix_hms(s, i)
    } else {
        7200
    };
    DayRule { kind, time }
}

fn zones() -> &'static HashMap<String, Zone> {
    static Z: OnceLock<HashMap<String, Zone>> = OnceLock::new();
    Z.get_or_init(|| {
        let (mut m, mut p) = (HashMap::new(), 0);
        while p < TZBLOB.len() {
            let nul = p + TZBLOB[p..].iter().position(|&x| x == 0).unwrap();
            let n = be(TZBLOB, nul + 1, 4) as usize;
            m.insert(String::from_utf8(TZBLOB[p..nul].to_vec()).unwrap(), parse_tzif(&TZBLOB[nul + 5..nul + 5 + n]));
            p = nul + 5 + n;
        }
        m
    })
}

fn zone(tz: &str) -> Result<&'static Zone, String> {
    zones().get(tz).ok_or_else(|| format!("No time zone found with key {tz}"))
}

// ---------------------------------------------------------------- places

#[derive(Clone, Debug, PartialEq)]
pub struct Place {
    pub id: i64,
    pub name: String,
    pub admin1: Option<String>,
    pub admin2: Option<String>,
    pub country: Option<String>,
    pub lat: f64,
    pub lon: f64,
    pub elevation: Option<i64>,
    pub population: i64,
    pub tz: String,
    /// search() only: the name or alternate name that matched (e.g. "Bombay" for Mumbai).
    pub matched: Option<String>,
    /// Hindi names (GeoNames alternate names tagged `hi`, South Asia only), for display in Hindi.
    pub name_hi: Option<String>,
    pub admin1_hi: Option<String>,
}

/// Case- and diacritic-insensitive key: "Bénarès" -> "benares" (Python: casefold, NFKD, drop combining marks,
/// runs of characters that are neither alphanumeric nor spacing marks (Devanagari vowel signs) -> one space).
pub fn norm(s: &str) -> String {
    let mut out = String::new();
    let mut gap = false;
    for c in caseless::default_case_fold_str(s).nfkd().filter(|&c| canonical_combining_class(c) == 0) {
        let word = matches!(c.general_category_group(), G::Letter | G::Number | G::Mark); // Python str.isalnum or M*
        if !word {
            gap = true;
        } else {
            if gap && !out.is_empty() {
                out.push(' ');
            }
            gap = false;
            out.push(c);
        }
    }
    out
}

const CONS: [(char, &str); 35] = [
    ('क', "k"),
    ('ख', "kh"),
    ('ग', "g"),
    ('घ', "gh"),
    ('ङ', "n"),
    ('च', "ch"),
    ('छ', "chh"),
    ('ज', "j"),
    ('झ', "jh"),
    ('ञ', "n"),
    ('ट', "t"),
    ('ठ', "th"),
    ('ड', "d"),
    ('ढ', "dh"),
    ('ण', "n"),
    ('त', "t"),
    ('थ', "th"),
    ('द', "d"),
    ('ध', "dh"),
    ('न', "n"),
    ('प', "p"),
    ('फ', "ph"),
    ('ब', "b"),
    ('भ', "bh"),
    ('म', "m"),
    ('य', "y"),
    ('र', "r"),
    ('ल', "l"),
    ('व', "v"),
    ('श', "sh"),
    ('ष', "sh"),
    ('स', "s"),
    ('ह', "h"),
    ('ळ', "l"),
    ('\0', ""),
];
const NUKTA: [(char, &str); 7] = [('क', "q"), ('ख', "kh"), ('ग', "g"), ('ज', "z"), ('ड', "r"), ('ढ', "rh"), ('फ', "f")];
const VOWEL: [(char, &str); 12] = [
    ('अ', "a"),
    ('आ', "a"),
    ('इ', "i"),
    ('ई', "i"),
    ('उ', "u"),
    ('ऊ', "u"),
    ('ऋ', "ri"),
    ('ए', "e"),
    ('ऐ', "ai"),
    ('ओ', "o"),
    ('औ', "au"),
    ('ऑ', "o"),
];
const SIGN: [(char, &str); 12] = [
    ('ा', "a"),
    ('ि', "i"),
    ('ी', "i"),
    ('ु', "u"),
    ('ू', "u"),
    ('ृ', "ri"),
    ('े', "e"),
    ('ै', "ai"),
    ('ो', "o"),
    ('ौ', "au"),
    ('ॉ', "o"),
    ('ॅ', "e"),
];

fn look(t: &[(char, &'static str)], c: Option<char>) -> Option<&'static str> {
    c.and_then(|c| t.iter().find(|x| x.0 == c && c != '\0').map(|x| x.1))
}

/// Devanagari -> Latin search keys, so जयपुर finds Jaipur when the atlas has no Devanagari name for a place
/// (`deva_latin` in tools/atlas.py). Two readings: the inherent a dropped at word ends, and also between VC_CV (Hindi schwa
/// deletion, right to left). shortcut: a rough reading for search only; a real transliterator if users report misses.
pub fn deva_latin(s: &str) -> Vec<String> {
    let s: Vec<char> = s.nfc().collect();
    let mut syl: Vec<(String, &str, bool)> = vec![]; // consonant, vowel, inherent a?
    let mut i = 0;
    while i < s.len() {
        let (c, mut n) = (s[i], s.get(i + 1).copied());
        if let Some(mut base) = look(&CONS, Some(c)) {
            if n == Some('\u{93c}') {
                base = look(&NUKTA, Some(c)).unwrap_or(base);
                i += 1;
                n = s.get(i + 1).copied();
            }
            if n == Some('\u{94d}') {
                syl.push((base.into(), "", false));
                i += 1;
            } else if let Some(v) = look(&SIGN, n) {
                syl.push((base.into(), v, false));
                i += 1;
            } else {
                syl.push((base.into(), "a", true));
            }
        } else if let Some(v) = look(&VOWEL, Some(c)) {
            syl.push((String::new(), v, false));
        } else if c == '\u{902}' || c == '\u{901}' {
            syl.push(("\u{902}".into(), "", false));
        } else if c != '\u{93c}' && c != '\u{94d}' {
            syl.push((c.into(), "", false));
        }
        i += 1;
    }
    for j in 0..syl.len() {
        if syl[j].0 == "\u{902}" {
            let labial = syl.get(j + 1).is_some_and(|x| x.0.starts_with(['p', 'b', 'm']));
            syl[j].0 = (if labial { "m" } else { "n" }).into();
        }
    }
    let letter =
        |j: usize| syl.get(j).is_some_and(|x| x.0.chars().next().is_some_and(char::is_alphabetic) || !x.1.is_empty());
    let mut out: Vec<String> = vec![];
    for medial in [false, true] {
        let mut vs: Vec<&str> = syl.iter().map(|x| x.1).collect();
        for j in (1..syl.len()).rev() {
            if !syl[j].2 {
                continue;
            }
            if !letter(j + 1) || (medial && !vs[j - 1].is_empty() && !syl[j + 1].0.is_empty() && !vs[j + 1].is_empty())
            {
                vs[j] = "";
            }
        }
        let k = norm(&syl.iter().zip(&vs).map(|(x, v)| format!("{}{v}", x.0)).collect::<String>());
        if !k.is_empty() && !out.contains(&k) {
            out.push(k);
        }
    }
    out
}

/// norm(query), plus Latin readings when it has Devanagari.
pub fn search_keys(query: &str) -> Vec<String> {
    let mut keys = vec![norm(query)];
    if query.chars().any(|c| ('\u{900}'..='\u{97f}').contains(&c)) {
        keys.extend(deva_latin(query));
    }
    let mut out: Vec<String> = vec![];
    for k in keys {
        if !k.is_empty() && !out.contains(&k) {
            out.push(k);
        }
    }
    out
}

pub struct Atlas(Connection);

const COLS: &str = "p.id, p.name, p.admin1, p.admin2, p.country, p.lat, p.lon, p.elevation, p.population, p.tz, p.name_hi, p.admin1_hi";

fn place_row(r: &Row, matched: bool) -> rusqlite::Result<Place> {
    Ok(Place {
        id: r.get(0)?,
        name: r.get(1)?,
        admin1: r.get(2)?,
        admin2: r.get(3)?,
        country: r.get(4)?,
        lat: r.get(5)?,
        lon: r.get(6)?,
        elevation: r.get(7)?,
        population: r.get(8)?,
        tz: r.get(9)?,
        name_hi: r.get(10)?,
        admin1_hi: r.get(11)?,
        matched: if matched { r.get(13)? } else { None },
    })
}

impl Atlas {
    /// Open places_ship.sqlite (or places.sqlite) read-only.
    pub fn open(path: &str) -> rusqlite::Result<Self> {
        Connection::open_with_flags(path, OpenFlags::SQLITE_OPEN_READ_ONLY).map(Atlas)
    }

    /// Prefix search over names and alternate names, biggest places first.
    pub fn search(&self, query: &str, country: Option<&str>, limit: i64) -> rusqlite::Result<Vec<Place>> {
        let keys = search_keys(query);
        if keys.is_empty() {
            return Ok(vec![]);
        }
        // same SQL as tools/atlas.py, so SQLite resolves ties (rank, and which label is "matched") the same way
        let sql = format!(
            "SELECT {COLS}, min(length(n.label)) AS _len, n.label AS matched FROM name n JOIN place p ON p.id = n.id \
            WHERE ({}){} GROUP BY p.id ORDER BY p.population DESC, length(p.name) LIMIT ?",
            vec!["n.key >= ? AND n.key < ?"; keys.len()].join(" OR "),
            if country.is_some() { " AND p.country = ?" } else { "" }
        );
        let mut args: Vec<rusqlite::types::Value> = vec![];
        for k in keys {
            let hi = format!("{k}\u{10ffff}");
            args.extend([k.into(), hi.into()]);
        }
        args.extend(country.map(|c| c.to_uppercase().into()));
        args.push(limit.into());
        let mut st = self.0.prepare(&sql)?;
        let rows = st.query_map(rusqlite::params_from_iter(args), |r| place_row(r, true))?.collect();
        rows
    }

    pub fn resolve(&self, id: i64) -> rusqlite::Result<Option<Place>> {
        let mut st = self.0.prepare(&format!("SELECT {COLS} FROM place p WHERE p.id = ?1"))?;
        let mut rows = st.query_map([id], |r| place_row(r, false))?;
        rows.next().transpose()
    }
}

// ---------------------------------------------------------------- override rules

#[derive(Clone, Debug)]
pub struct Rule {
    pub id: String,
    pub countries: Option<Vec<String>>,
    pub admin1: Option<Vec<String>>,
    pub exclude_admin1: Vec<String>,
    pub center: Option<(f64, f64, f64)>, // lat, lon, radius_km
    pub from: Option<i64>,
    pub to: Option<i64>,
    pub offset: String,
    pub zone_name: String,
    pub default: bool,
    pub warning: String,
}

pub fn rules() -> &'static [Rule] {
    static R: OnceLock<Vec<Rule>> = OnceLock::new();
    R.get_or_init(|| {
        use yaml_rust2::{Yaml, YamlLoader};
        let doc = &YamlLoader::load_from_str(OVERRIDES).expect("overrides yaml")[0];
        let strs = |y: &Yaml| y.as_vec().map(|v| v.iter().map(|x| x.as_str().unwrap().to_string()).collect::<Vec<_>>());
        let date = |y: &Yaml| {
            y.as_str().map(|s| {
                let p: Vec<i64> = s.split('-').map(|x| x.parse().expect("from/to: YYYY-MM-DD")).collect();
                naive(p[0], p[1], p[2], 0, 0, 0)
            })
        };
        let f = |y: &Yaml| y.as_f64().or(y.as_i64().map(|v| v as f64)).unwrap();
        doc["rules"]
            .as_vec()
            .unwrap()
            .iter()
            .map(|r| {
                let g = &r["region"];
                Rule {
                    id: r["id"].as_str().unwrap().into(),
                    countries: strs(&g["countries"]),
                    admin1: strs(&g["admin1"]),
                    exclude_admin1: strs(&g["exclude_admin1"]).unwrap_or_default(),
                    center: g["center"].as_vec().map(|c| (f(&c[0]), f(&c[1]), f(&g["radius_km"]))),
                    from: date(&r["from"]),
                    to: date(&r["to"]),
                    offset: r["offset"].as_str().unwrap().into(),
                    zone_name: r["zone_name"].as_str().unwrap().into(),
                    default: r["default"].as_bool().unwrap_or(false),
                    warning: r["warning"].as_str().unwrap().into(),
                }
            })
            .collect()
    })
}

fn km(lat1: f64, lon1: f64, lat2: f64, lon2: f64) -> f64 {
    let (p1, p2, dl) = (lat1.to_radians(), lat2.to_radians(), (lon2 - lon1).to_radians());
    6371.0 * (p1.sin() * p2.sin() + p1.cos() * p2.cos() * dl.cos()).min(1.0).acos()
}

fn in_region(p: &Place, r: &Rule) -> bool {
    let has = |list: &Option<Vec<String>>, v: &Option<String>| {
        list.as_ref().is_none_or(|l| v.as_ref().is_some_and(|v| l.contains(v)))
    };
    has(&r.countries, &p.country)
        && has(&r.admin1, &p.admin1)
        && !p.admin1.as_ref().is_some_and(|a| r.exclude_admin1.contains(a))
        && r.center.is_none_or(|(la, lo, rad)| km(p.lat, p.lon, la, lo) <= rad)
}

/// Override rules whose region holds the place and whose [from, to) holds the local clock time.
pub fn matching_rules(p: &Place, local: i64) -> Vec<&'static Rule> {
    rules()
        .iter()
        .filter(|r| in_region(p, r) && r.from.is_none_or(|f| local >= f) && r.to.is_none_or(|t| local < t))
        .collect()
}

/// Rule boundaries (clock changes) within 3 h: the exact switch hour is rarely recorded.
fn near_boundary(p: &Place, local: i64) -> Vec<(i64, &'static Rule)> {
    rules()
        .iter()
        .filter(|r| in_region(p, r))
        .flat_map(|r| {
            [r.from, r.to].into_iter().flatten().filter(move |&w| (w - local).abs() <= 3 * 3600).map(move |w| (w, r))
        })
        .collect()
}

// ---------------------------------------------------------------- local <-> UT

/// Local mean time of a longitude (east positive), to the second (ties to even, like Python's round).
pub fn lmt_offset(lon: f64) -> i64 {
    (lon * 240.0).round_ties_even() as i64
}

/// A manual offset for to_ut/from_ut: seconds east of UTC, or text: "LMT", "+04:51[:00]", or an override rule id.
#[derive(Clone, Copy, Debug)]
pub enum Override<'a> {
    Seconds(i64),
    Text(&'a str),
}

fn parse_offset(v: Override, p: &Place) -> Result<i64, String> {
    let s = match v {
        Override::Seconds(s) => return Ok(s),
        Override::Text("LMT") => return Ok(lmt_offset(p.lon)),
        Override::Text(s) => s,
    };
    let b = s.as_bytes();
    let ok = matches!(b.len(), 6 | 9)
        && (b[0] == b'+' || b[0] == b'-')
        && b[3] == b':'
        && (b.len() == 6 || b[6] == b':')
        && [1, 2, 4, 5, 7, 8].iter().all(|&i| i >= b.len() || b[i].is_ascii_digit());
    if !ok {
        return Err(format!("bad offset {s:?}"));
    }
    let n = |i: usize| if i < b.len() { s[i..i + 2].parse::<i64>().unwrap() } else { 0 };
    let t = n(1) * 3600 + n(4) * 60 + n(7);
    Ok(if b[0] == b'-' { -t } else { t })
}

pub fn fmt_offset(s: i64) -> String {
    let (sign, a) = (if s < 0 { "-" } else { "+" }, s.abs());
    let (h, m, sec) = (a / 3600, a % 3600 / 60, a % 60);
    format!("{sign}{h:02}:{m:02}") + &if sec != 0 { format!(":{sec:02}") } else { String::new() }
}

pub fn jd_from_utc(u: i64) -> f64 {
    let (y, mo, d, h, mi, s) = ymdhms(u);
    let hour = h as f64 + mi as f64 / 60.0 + (s as f64 + 0.0 / 1e6) / 3600.0;
    unsafe { crate::ffi::swe_julday(y as i32, mo as i32, d as i32, hour, 1) }
}

/// JD (UT) -> naive UTC seconds, rounded to the second as tools/atlas.py from_ut does.
pub fn utc_from_jd(jd: f64) -> i64 {
    let (mut y, mut m, mut d, mut h) = (0, 0, 0, 0.0);
    unsafe { crate::ffi::swe_revjul(jd, 1, &mut y, &mut m, &mut d, &mut h) };
    naive(y as i64, m as i64, d as i64, 0, 0, 0) + (h * 3600.0).round_ties_even() as i64
}

#[derive(Clone, Debug, PartialEq)]
pub struct Reading {
    pub jd_ut: f64,
    pub utc: i64,
    pub offset: i64,
    pub zone_name: String,
    pub source_rule: String,
}

/// to_ut result. jd_ut/utc/offset are None when status is "ambiguous" or "nonexistent" (choose an alternative).
#[derive(Clone, Debug, PartialEq)]
pub struct ToUt {
    pub jd_ut: Option<f64>,
    pub utc: Option<i64>,
    pub offset: Option<i64>,
    pub zone_name: String,
    pub source_rule: String,
    pub warnings: Vec<String>,
    pub alternatives: Vec<Reading>,
    pub status: &'static str, // ok | uncertain | lmt | ambiguous | nonexistent | manual
}

fn cand(local: i64, offset: i64, zone_name: String, source_rule: String) -> Reading {
    Reading { jd_ut: jd_from_utc(local - offset), utc: local - offset, offset, zone_name, source_rule }
}

fn rule_cand(local: i64, r: &Rule, p: &Place) -> Reading {
    cand(
        local,
        parse_offset(Override::Text(&r.offset), p).expect("rule offset"),
        r.zone_name.clone(),
        format!("override:{}", r.id),
    )
}

fn done(c: Reading, warnings: Vec<String>, alternatives: Vec<Reading>, status: &'static str) -> ToUt {
    ToUt {
        jd_ut: Some(c.jd_ut),
        utc: Some(c.utc),
        offset: Some(c.offset),
        zone_name: c.zone_name,
        source_rule: c.source_rule,
        warnings,
        alternatives,
        status,
    }
}

/// IANA reading(s) of a wall-clock time: one, or two at a DST fold/gap.
fn iana_candidates(local: i64, p: &Place) -> Result<(Vec<Reading>, &'static str), String> {
    let z = zone(&p.tz)?;
    let (mut cands, mut status, mut seen) = (vec![], "ok", vec![]);
    for fold in 0..2 {
        let t = z.find(local, fold);
        if seen.contains(&t.off) {
            continue;
        }
        seen.push(t.off);
        if t.abbr == "LMT" {
            cands.push(cand(local, lmt_offset(p.lon), "LMT (place longitude)".into(), "iana:LMT->place".into()));
            cands.push(cand(local, t.off, format!("{} LMT of zone city", p.tz), format!("iana:{}", p.tz)));
            status = "lmt";
        } else {
            cands.push(cand(local, t.off, format!("{} ({})", p.tz, t.abbr), format!("iana:{}", p.tz)));
        }
    }
    if seen.len() == 2 {
        let back = |o: i64| local - o + z.fromutc(local - o).0.off == local;
        status = if seen.iter().all(|&o| back(o)) { "ambiguous" } else { "nonexistent" };
    }
    Ok((cands, status))
}

/// Wall-clock birth time at a place -> UT. See tools/atlas.py to_ut.
pub fn to_ut(local: i64, p: &Place, ovr: Option<Override>) -> Result<ToUt, String> {
    if let Some(o) = ovr {
        let rule = match o {
            Override::Text(s) => rules().iter().find(|r| r.id == s),
            _ => None,
        };
        let c = match (rule, o) {
            (Some(r), _) => rule_cand(local, r, p),
            (None, Override::Text("LMT")) => {
                cand(local, lmt_offset(p.lon), "LMT (place longitude)".into(), "manual:LMT".into())
            }
            _ => {
                let off = parse_offset(o, p)?;
                cand(local, off, format!("UTC{}", fmt_offset(off)), "manual:offset".into())
            }
        };
        let warnings = match rule {
            Some(r) if !matching_rules(p, local).iter().any(|m| m.id == r.id) => {
                vec![format!("Rule {} does not normally apply to this place/date; used because requested.", r.id)]
            }
            _ => vec![],
        };
        return Ok(done(c, warnings, vec![], "manual"));
    }

    let (cands, mut status) = iana_candidates(local, p)?;
    let mut warnings = vec![];
    let matched = matching_rules(p, local);
    let has_default = matched.iter().any(|r| r.default);
    let near = near_boundary(p, local);
    let near_cands: Vec<Reading> = near
        .iter()
        .filter(|(_, r)| !matched.iter().any(|m| m.id == r.id))
        .map(|(_, r)| rule_cand(local, r, p))
        .collect();
    if (status == "ambiguous" || status == "nonexistent") && !has_default {
        let what = if status == "ambiguous" {
            "occurs twice (clocks were set back)"
        } else {
            "never occurred on the clock (clocks were set forward)"
        };
        warnings.push(format!("{} {what} in {}; choose one of the alternatives.", fmt_minute(local), p.tz));
        warnings.extend(matched.iter().map(|r| r.warning.clone()));
        let offs: Vec<i64> = cands.iter().map(|c| c.offset).collect();
        let mut alternatives = cands;
        alternatives.extend(near_cands.into_iter().filter(|c| !offs.contains(&c.offset)));
        return Ok(ToUt {
            jd_ut: None,
            utc: None,
            offset: None,
            zone_name: p.tz.clone(),
            source_rule: format!("iana:{}", p.tz),
            warnings,
            alternatives,
            status,
        });
    }
    if status == "lmt" {
        warnings.push(
            "Before standard time here: using local mean time of the place's longitude; \
                       the alternative is the IANA zone city's LMT."
                .into(),
        );
    }
    let mut it = cands.into_iter();
    let (mut primary, mut alts): (Reading, Vec<Reading>) = (it.next().unwrap(), it.collect());
    for r in &matched {
        let c = rule_cand(local, r, p);
        if r.default {
            // later (more specific) default rules win
            alts.insert(0, std::mem::replace(&mut primary, c));
        } else {
            alts.push(c);
        }
        warnings.push(r.warning.clone());
    }
    alts.extend(near_cands);
    for (when, r) in &near {
        warnings.push(format!(
            "Within 3 h of a clock change at {} ({}); the exact hour of the switch is not well recorded, \
                               so check the alternatives.",
            fmt_minute(*when),
            r.id
        ));
    }
    let mut seen = vec![primary.offset];
    let uniq: Vec<Reading> = alts
        .into_iter()
        .filter(|a| {
            !seen.contains(&a.offset) && {
                seen.push(a.offset);
                true
            }
        })
        .collect();
    if (!uniq.is_empty() && status == "ok") || status == "ambiguous" || status == "nonexistent" {
        // a default rule settled the gap/fold
        status = "uncertain";
    }
    Ok(done(primary, warnings, uniq, status))
}

#[derive(Clone, Debug, PartialEq)]
pub struct LocalReading {
    pub local: i64,
    pub offset: i64,
    pub zone_name: String,
    pub source_rule: String,
}

#[derive(Clone, Debug, PartialEq)]
pub struct FromUt {
    pub reading: LocalReading,
    pub warnings: Vec<String>,
    pub alternatives: Vec<LocalReading>,
}

/// UTC (naive seconds; see utc_from_jd) -> local wall-clock time at the place, applying the same default rules
/// as to_ut, so from_ut(to_ut(t)) gives t back.
pub fn from_ut(utc: i64, p: &Place, ovr: Option<Override>) -> Result<FromUt, String> {
    let lr = |off: i64, zone_name: String, source_rule: String| LocalReading {
        local: utc + off,
        offset: off,
        zone_name,
        source_rule,
    };
    if let Some(o) = ovr {
        let rule = match o {
            Override::Text(s) => rules().iter().find(|r| r.id == s),
            _ => None,
        };
        let off = match rule {
            Some(r) => parse_offset(Override::Text(&r.offset), p)?,
            None => parse_offset(o, p)?,
        };
        let name = rule.map_or_else(|| format!("UTC{}", fmt_offset(off)), |r| r.zone_name.clone());
        return Ok(FromUt { reading: lr(off, name, "manual".into()), warnings: vec![], alternatives: vec![] });
    }
    let z = zone(&p.tz)?;
    let (t, fold) = z.fromutc(utc);
    let a = z.find(utc + t.off, fold as usize);
    let mut cur = if a.abbr == "LMT" {
        lr(lmt_offset(p.lon), "LMT (place longitude)".into(), "iana:LMT->place".into())
    } else {
        lr(a.off, format!("{} ({})", p.tz, a.abbr), format!("iana:{}", p.tz))
    };
    let (mut warnings, mut alts) = (vec![], vec![]);
    for r in matching_rules(p, cur.local) {
        let roff = parse_offset(Override::Text(&r.offset), p)?;
        let rr = lr(roff, r.zone_name.clone(), format!("override:{}", r.id));
        if r.default {
            alts.push(std::mem::replace(&mut cur, rr));
        } else {
            alts.push(rr);
        }
        warnings.push(r.warning.clone());
    }
    let off = cur.offset;
    Ok(FromUt { reading: cur, warnings, alternatives: alts.into_iter().filter(|x| x.offset != off).collect() })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn place(id: i64, admin1: &str, country: &str, lat: f64, lon: f64, tz: &str) -> Place {
        Place {
            id,
            name: String::new(),
            admin1: Some(admin1.into()),
            admin2: None,
            country: Some(country.into()),
            lat,
            lon,
            elevation: None,
            population: 0,
            tz: tz.into(),
            matched: None,
            name_hi: None,
            admin1_hi: None,
        }
    }
    const H: i64 = 3600;

    #[test]
    fn zones_overrides_and_folds() {
        assert!(zones().len() > 500 && rules().len() == 12);
        let kolkata = place(1275004, "West Bengal", "IN", 22.56263, 88.36304, "Asia/Kolkata");
        let delhi = place(1261481, "Delhi", "IN", 28.63576, 77.22445, "Asia/Kolkata");
        let mumbai = place(1275339, "Maharashtra", "IN", 19.07283, 72.88261, "Asia/Kolkata");
        let ny = place(5128581, "New York", "US", 40.71427, -74.00597, "America/New_York");
        let off = |t: i64, p: &Place| to_ut(t, p, None).unwrap().offset;
        assert_eq!(off(naive(1930, 1, 1, 12, 0, 0), &kolkata), Some(5 * H + 53 * 60 + 20));
        assert_eq!(off(naive(1946, 6, 1, 12, 0, 0), &kolkata), Some(6 * H + 1800));
        assert_eq!(off(naive(1941, 10, 2, 12, 0, 0), &delhi), Some(5 * H + 1800));
        assert_eq!(off(naive(1944, 6, 1, 12, 0, 0), &delhi), Some(6 * H + 1800));
        assert_eq!(off(naive(1890, 3, 1, 6, 0, 0), &mumbai), Some(4 * H + 51 * 60));
        assert_eq!(to_ut(naive(1942, 5, 14, 23, 30, 0), &kolkata, None).unwrap().status, "ambiguous");
        let r = to_ut(naive(1906, 1, 1, 0, 0, 0), &kolkata, None).unwrap(); // IANA gap settled by Calcutta Time
        assert_eq!((r.status, r.offset), ("uncertain", Some(5 * H + 53 * 60 + 20)));
        let r = to_ut(naive(2023, 3, 12, 2, 30, 0), &ny, None).unwrap(); // after the last transition: POSIX rule
        assert_eq!((r.status, r.alternatives.len()), ("nonexistent", 2));
        let r = to_ut(naive(2045, 11, 5, 1, 30, 0), &ny, None).unwrap();
        assert_eq!(
            (r.status, r.alternatives.iter().map(|a| a.offset).collect::<Vec<_>>()),
            ("ambiguous", vec![-4 * H, -5 * H])
        );
        assert_eq!(to_ut(naive(1883, 11, 18, 12, 1, 0), &ny, None).unwrap().status, "ambiguous"); // LMT fold
        let r = to_ut(naive(1984, 8, 15, 10, 30, 0), &delhi, None).unwrap();
        assert!((r.jd_ut.unwrap() - (2445927.5 + 5.0 / 24.0)).abs() < 1e-9);
        for (p, t) in [
            (&mumbai, naive(1930, 5, 5, 5, 55, 0)),
            (&kolkata, naive(1940, 1, 1, 23, 59, 0)),
            (&ny, naive(2023, 7, 1, 12, 0, 0)),
        ] {
            let r = to_ut(t, p, None).unwrap();
            assert_eq!(from_ut(utc_from_jd(r.jd_ut.unwrap()), p, None).unwrap().reading.local, t);
        }
        let r = to_ut(naive(1930, 5, 5, 6, 0, 0), &mumbai, Some(Override::Text("bombay_time_1906_1950"))).unwrap();
        assert_eq!(r.utc, Some(naive(1930, 5, 5, 1, 9, 0)));
        assert_eq!(norm("  BÉNARÈS_(Kāśī) "), "benares kasi");
        assert_eq!(deva_latin("उदयपुर"), ["udayapur", "udaypur"]);
        assert_eq!(deva_latin("पिंपरी"), ["pimpari"]);
    }

    #[test]
    fn search_if_db_present() {
        let path = std::env::var("ATLAS_DB")
            .unwrap_or(concat!(env!("CARGO_MANIFEST_DIR"), "/../data/geo/places_ship.sqlite").into());
        let Ok(a) = Atlas::open(&path) else { return };
        let Ok(hits) = a.search("Bombay", Some("in"), 10) else { return }; // no DB in a fresh checkout
        assert_eq!((hits[0].id, hits[0].matched.as_deref()), (1275339, Some("Bombay")));
        assert_eq!(a.resolve(1275339).unwrap().unwrap().admin1.as_deref(), Some("Maharashtra"));
        let jaipur = &a.search("जयपुर", None, 5).unwrap()[0];
        assert_eq!(
            (jaipur.id, jaipur.name_hi.as_deref(), jaipur.admin1_hi.as_deref()),
            (1269515, Some("जयपुर"), Some("राजस्थान"))
        );
        assert_eq!(a.search("जयपु", Some("IN"), 1).unwrap()[0].id, 1269515); // typing: a prefix finds it
        assert!(a.search("लंदन", None, 3).unwrap().iter().any(|p| p.name == "London"));
    }
}
