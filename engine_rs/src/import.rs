//! Chart import: `.jhd` birth files and CSV, into the fields of the app's chart record
//! (app/lib/data/db.dart `ChartRecord`). Stateless: the app adds `id`, `profile_id` and timestamps.
//! Truth is the typed local time + place + the chosen time-zone reading; `jd_ut` is derived from them.
//!
//! Trust boundary: the whole input is checked (size, encoding, control characters, numbers, ranges) before anything is
//! returned. A bad CSV row becomes that row's error; the other rows still import.
//!
//! API (the bridge wraps these; `atlas` is the opened atlas, or None when the build has none):
//! - `import_jhd(bytes, file_name, atlas) -> Result<ImportedChart, String>`: one chart per file, named after the file.
//! - `import_csv(bytes, atlas) -> Result<CsvImport, String>`: Err only for a whole-file problem; per row see `CsvRow`.
//! - `ImportedChart::record_json()`: the chart as a `.kundli.json` / `ChartRecord.fromJson` map minus id/profile_id.
//!
//! ## `.jhd` layout
//! The format has no published specification. Layout read from sample birth files shared publicly, checked against the
//! known coordinates and zones of their places. The test fixtures
//! (`tests/fixtures/import/*.jhd`) are written by hand in this layout with invented names, dates and times; the city
//! names and coordinates are kept only where a test needs the atlas's zone history for that city.
//! Plain text, one value per line, CRLF or LF:
//!  1 month, 2 day, 3 year (Gregorian)
//!  4 local clock time, H.MM: hours, then minutes as the first two decimals, more decimals = fraction of a minute
//!    ("14.20" = 14:20, "12.0901667" = 12:09:01)
//!  5 time-zone offset used, H.MM, **east negative** ("-5.30" = UTC+05:30, "8.00" = UTC-08:00, "-5.0883333" = +05:08:50).
//!    It already includes DST when the flag (line 11) is set.
//!  6 longitude, D.MM (degrees, minutes as decimals), **east negative / west positive** ("-77.35" = 77°35' E)
//!  7 latitude, D.MM, north positive, south negative ("-33.52128" = 33°52.128' S)
//!  8 altitude (ignored)
//!  9 standard offset of the zone, 10 its DST offset: decimal hours, east negative ("-5.5"); 11 DST flag 0/1
//! 12 an internal zone/atlas index (ignored), 13 city, 14 state/country ("^" stands for a space; "Unknown" = none)
//! 15-18 (1, pressure 1013.25 mbar, temperature 20 °C, a 0/1/2 code that is not consistently the sex) are ignored.
//! Only lines 1-7 are required. West longitude is positive in the file (entry screens often show it as negative).
//! Sign checks: Los Angeles 118.145667/34.031333 -> 118.2428 W, 34.0522 N (GeoNames 118.2437 W, 34.0522 N); Bangalore
//! -77.35/12.59 -> 77.583 E, 12.983 N; Sydney -151.12558/-33.52128 -> 151.2093 E, 33.8688 S; zones: IST -5.30,
//! PST 8.0, AEDT -11.0 with flag 1 (std -10, DST -11).
//! Fixtures: `Sample Native` (CRLF, float noise "10.449999999999999", full 18 lines), `west_lon_1926` (west positive),
//! `south_lat_dst_1985` (south negative, DST flag set), `lmt_1901_minimal` (7 lines, zone with fractional minutes),
//! `war_time_1944` (file says IST, Calcutta clocks were on +06:30), `dst_flag_mismatch_1946` (flag says summer time,
//! zone is standard), `latin1_west` (Latin-1 place name), `bad_minutes` (minutes 75: rejected).
//!
//! ## CSV columns
//! UTF-8 (or Latin-1), comma-separated, RFC 4180 quotes. A header row is detected when its first row names both `name`
//! and `date` (any case; aliases below); columns may then be in any order and unknown ones are ignored with a warning.
//! Without a header the order is: name, date, time, place, lat, lon, tz, gender, notes, tags, phone, email.
//! - name (required); date `YYYY-MM-DD` (1800-2399, the ephemeris range); time `HH:MM[:SS]`, 24-hour clock
//! - place: text, matched to the atlas (the part before the first comma); lat/lon: decimal degrees, north/east positive.
//!   Give place or lat+lon (both best: the atlas place must lie within ~30 km of the coordinates).
//! - tz: `+05:30` / `-04:00[:SS]` (optionally prefixed UTC/GMT), `UTC`, `LMT`, or an IANA zone (`Asia/Kolkata`);
//!   blank = the atlas reading for the place (an error if the clock time is ambiguous there).
//! - gender: m/male/f/female/blank; notes: free text; tags: separated by `;`; phone (alias mobile) and email: the
//!   client's, as written.

use crate::atlas::{
    civil_from_days, days_from_civil, fmt_offset, jd_from_utc, lmt_offset, to_ut, ymdhms, Atlas, Place, Reading,
};

pub const JHD_MAX_BYTES: usize = 16 * 1024;
pub const CSV_MAX_BYTES: usize = 8 * 1024 * 1024;
pub const CSV_MAX_ROWS: usize = 50_000;

/// One chart in the shape of the app's chart record (ChartRecord in app/lib/data/db.dart). `tz_label`/`tz_source_rule`/`utc_offset_s` form
/// `tz_choice`. `warnings`: what the user should check before saving (shown in the import preview).
#[derive(Clone, Debug, PartialEq)]
pub struct ImportedChart {
    pub name: String,
    pub sex: Option<String>,
    /// Clock time as written in the source, "YYYY-MM-DDTHH:MM:SS", no zone.
    pub birth_local: String,
    pub place_name: String,
    /// GeoNames id when the place was found in the atlas.
    pub place_id: Option<i64>,
    pub lat: f64,
    pub lon: f64,
    pub country: Option<String>,
    pub admin1: Option<String>,
    /// IANA zone of the place, or "manual" when no place/zone is known.
    pub tz_zone: String,
    pub tz_label: String,
    pub tz_source_rule: String,
    pub utc_offset_s: i64,
    pub jd_ut: f64,
    pub notes: Option<String>,
    pub tags: Vec<String>,
    pub phone: Option<String>,
    pub email: Option<String>,
    pub warnings: Vec<String>,
}

impl ImportedChart {
    /// The `ChartRecord.fromJson` map without `id` and `profile_id` (the app adds those, plus timestamps).
    pub fn record_json(&self) -> serde_json::Value {
        serde_json::json!({
            "kind": "natal", "name": self.name, "sex": self.sex, "birth_local": self.birth_local,
            "place_name": self.place_name, "place_id": self.place_id, "lat": self.lat, "lon": self.lon,
            "country": self.country, "admin1": self.admin1, "tz_zone": self.tz_zone,
            "tz_choice": {"label": self.tz_label, "source_rule": self.tz_source_rule, "offset": self.utc_offset_s},
            "utc_offset_s": self.utc_offset_s, "jd_ut": self.jd_ut, "notes": self.notes, "tags": self.tags,
            "phone": self.phone, "email": self.email,
        })
    }
}

/// One CSV row in file order: `row` is the line the record starts on (header = 1). Exactly one of chart/error is set.
#[derive(Clone, Debug, PartialEq)]
pub struct CsvRow {
    pub row: usize,
    pub chart: Option<ImportedChart>,
    pub error: Option<String>,
}

#[derive(Clone, Debug, PartialEq)]
pub struct CsvImport {
    pub rows: Vec<CsvRow>,
    /// File-level notes (ignored columns, no header found).
    pub warnings: Vec<String>,
}

enum Tz {
    Atlas,
    Offset(i64),
    Lmt,
    Zone(String),
}

/// What a source gives, before the atlas and time-zone checks.
struct Raw {
    name: String,
    sex: Option<String>,
    local: i64,
    place: String,
    coords: Option<(f64, f64)>,
    tz: Tz,
    notes: Option<String>,
    tags: Vec<String>,
    phone: Option<String>,
    email: Option<String>,
}

// ---------------------------------------------------------------- shared checks

/// Bytes -> text: size limit, UTF-8 (BOM stripped) else Latin-1, no control characters but tab/CR/LF.
fn decode(data: &[u8], max: usize) -> Result<String, String> {
    if data.len() > max {
        return Err(format!("the file is {} bytes; the limit is {max}", data.len()));
    }
    let data = data.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(data);
    // shortcut: Latin-1, not Windows-1252, so 0x80-0x9F (curly quotes) come through as C1 characters; add cp1252 if seen.
    let s = std::str::from_utf8(data).map_or_else(|_| data.iter().map(|&b| b as char).collect(), str::to_string);
    if s.chars().any(|c| (c < ' ' && !matches!(c, '\t' | '\r' | '\n')) || c == '\u{7f}') {
        return Err("not a text file (control characters; UTF-16 files must be saved as UTF-8)".into());
    }
    Ok(s)
}

fn num(s: &str) -> Result<f64, String> {
    s.trim().parse::<f64>().ok().filter(|v| v.is_finite()).ok_or_else(|| format!("{s:?} is not a number"))
}

/// Naive seconds of a date's midnight, for real dates in the ephemeris range only.
fn day(y: i64, m: i64, d: i64) -> Result<i64, String> {
    if !(1800..=2399).contains(&y) {
        return Err(format!("year {y} is outside 1800-2399 (the ephemeris range)"));
    }
    let n = days_from_civil(y, m, d);
    if !(1..=12).contains(&m) || civil_from_days(n) != (y, m, d) {
        return Err(format!("{y:04}-{m:02}-{d:02} is not a date"));
    }
    Ok(n * 86400)
}

/// A packed sexagesimal number -> decimal units: "-5.30" = -5.5, "118.145667" = 118 + 14.5667/60.
fn sexa(v: f64, what: &str, max: f64) -> Result<f64, String> {
    let (whole, min) = (v.abs().trunc(), v.abs().fract() * 100.0);
    let dec = whole + min / 60.0;
    if min >= 60.0 + 1e-6 || dec > max {
        return Err(format!("{what} {v} is out of range (H.MM / D.MM: minutes below 60, at most {max})"));
    }
    Ok(dec.copysign(v))
}

/// Within ~30 km (0.27 degree of latitude, and of longitude scaled by cos(lat)).
fn near(p: &Place, lat: f64, lon: f64) -> bool {
    (p.lat - lat).abs() < 0.27
        && ((p.lon - lon + 540.0).rem_euclid(360.0) - 180.0).abs() * lat.to_radians().cos() < 0.27
}

fn label(p: &Place) -> String {
    [Some(&p.name), p.admin1.as_ref(), p.country.as_ref()].into_iter().flatten().cloned().collect::<Vec<_>>().join(", ")
}

/// Atlas place for a source place name: the one near the given coordinates, else (no coordinates) the biggest match.
fn lookup(
    atlas: Option<&Atlas>, place: &str, coords: Option<(f64, f64)>,
) -> Result<(Option<Place>, Vec<String>), String> {
    let key = place.split(',').next().unwrap_or("").trim();
    let Some(db) = atlas.filter(|_| !key.is_empty()) else { return Ok((None, vec![])) };
    let hits = db.search(key, None, 20).map_err(|e| format!("atlas: {e}"))?;
    Ok(match coords {
        Some((lat, lon)) => match hits.into_iter().find(|p| near(p, lat, lon)) {
            Some(p) => (Some(p), vec![]),
            None => (
                None,
                vec![format!(
                    "No atlas place named {key:?} lies within 30 km of the coordinates; kept the coordinates."
                )],
            ),
        },
        None => match hits.into_iter().next() {
            Some(p) => {
                let w = format!(
                    "Place {place:?} was matched by name only to {} (the most populous match); check it.",
                    label(&p)
                );
                (Some(p), vec![w])
            }
            None => return Err(format!("place {place:?} is not in the atlas; give lat and lon")),
        },
    })
}

/// Choose the time-zone reading (prefer the imported offset, compare it with the atlas) and build the chart.
fn finish(r: Raw, place: Option<Place>, mut w: Vec<String>) -> Result<ImportedChart, String> {
    let (lat, lon) = r
        .coords
        .or(place.as_ref().map(|p| (p.lat, p.lon)))
        .ok_or("no coordinates: give lat and lon, or a place the atlas knows")?;
    let atlas_place = place.clone();
    let mut place = place;
    if let Tz::Zone(z) = &r.tz {
        match &mut place {
            Some(p) => {
                if p.tz != *z {
                    w.push(format!("The atlas puts {} in {}; using the given zone {z}.", p.name, p.tz));
                }
                p.tz = z.clone();
            }
            None => {
                place = Some(Place {
                    id: 0,
                    name: r.place.clone(),
                    admin1: None,
                    admin2: None,
                    country: None,
                    lat,
                    lon,
                    elevation: None,
                    population: 0,
                    tz: z.clone(),
                    matched: None,
                    name_hi: None,
                    admin1_hi: None,
                })
            }
        }
    }
    let given = match r.tz {
        Tz::Offset(s) => Some(s),
        Tz::Lmt => Some(lmt_offset(lon)),
        _ => None,
    };
    let manual = |o: i64| Reading {
        jd_ut: jd_from_utc(r.local - o),
        utc: r.local - o,
        offset: o,
        zone_name: format!("UTC{}", fmt_offset(o)),
        source_rule: "manual:offset".into(),
    };
    let chosen = match place.as_mut() {
        None => {
            let o = given.ok_or("no time zone: give a UTC offset or an IANA zone, or a place the atlas knows")?;
            w.push("The place is not in the atlas, so the time zone was not checked against its history.".into());
            manual(o)
        }
        Some(p) => {
            (p.lat, p.lon) = (lat, lon); // LMT readings use the chart's own longitude
            let t = to_ut(r.local, p, None)?;
            let primary = t.jd_ut.map(|jd| Reading {
                jd_ut: jd,
                utc: t.utc.unwrap(),
                offset: t.offset.unwrap(),
                zone_name: t.zone_name.clone(),
                source_rule: t.source_rule.clone(),
            });
            w.extend(t.warnings.iter().cloned());
            match given {
                None => primary.ok_or_else(|| format!("{} Give a UTC offset to choose.", t.warnings.join(" ")))?,
                Some(o) => {
                    match primary.iter().chain(&t.alternatives).find(|x| x.offset == o) {
                        Some(x) => {
                            match &primary {
                                Some(p) if p.offset != o => w.push(format!(
                                    "Using the imported offset UTC{} ({}); the atlas default for this \
                                place and date is UTC{} ({}).",
                                    fmt_offset(o),
                                    x.zone_name,
                                    fmt_offset(p.offset),
                                    p.zone_name
                                )),
                                None => w.push(format!("The imported offset UTC{} settles it.", fmt_offset(o))),
                                _ => {}
                            }
                            x.clone()
                        }
                        None => {
                            let atlas = primary
                                .as_ref()
                                .map_or(String::new(), |p| format!(": {} (UTC{})", p.zone_name, fmt_offset(p.offset)));
                            w.push(format!("The imported offset UTC{} differs from the atlas reading for this place and date{atlas}; \
                                        kept the imported offset, check which is right.", fmt_offset(o)));
                            manual(o)
                        }
                    }
                }
            }
        }
    };
    let (y, mo, d, h, mi, s) = ymdhms(r.local);
    let a = atlas_place.as_ref();
    Ok(ImportedChart {
        name: r.name,
        sex: r.sex,
        birth_local: format!("{y:04}-{mo:02}-{d:02}T{h:02}:{mi:02}:{s:02}"),
        place_name: if !r.place.is_empty() { r.place } else { a.map_or_else(|| format!("{lat:.4}, {lon:.4}"), label) },
        place_id: a.map(|p| p.id),
        lat,
        lon,
        country: a.and_then(|p| p.country.clone()),
        admin1: a.and_then(|p| p.admin1.clone()),
        tz_zone: place.map_or("manual".into(), |p| p.tz),
        tz_label: chosen.zone_name,
        tz_source_rule: chosen.source_rule,
        utc_offset_s: chosen.offset,
        jd_ut: chosen.jd_ut,
        notes: r.notes,
        tags: r.tags,
        phone: r.phone,
        email: r.email,
        warnings: w,
    })
}

// ---------------------------------------------------------------- .jhd

fn parse_jhd(text: &str, file_name: &str) -> Result<(Raw, Vec<String>), String> {
    let l: Vec<&str> = text.lines().map(str::trim).collect();
    if l.len() < 7 {
        return Err(
            "not a .jhd birth file: it needs 7 lines (month, day, year, time, zone, longitude, latitude)".into()
        );
    }
    let int = |i: usize| l[i].parse::<i64>().map_err(|_| format!("line {}: {:?} is not a whole number", i + 1, l[i]));
    let f = |i: usize| num(l[i]).map_err(|e| format!("line {}: {e}", i + 1));
    let midnight = day(int(2)?, int(0)?, int(1)?).map_err(|e| format!("lines 1-3: {e}"))?;
    let t = sexa(f(3)?, "line 4: time", 24.0)?;
    let secs = (t * 3600.0).round() as i64;
    if !(0..86400).contains(&secs) {
        return Err(format!("line 4: time {} is not a clock time", l[3]));
    }
    let off = -(sexa(f(4)?, "line 5: time zone", 15.0)? * 3600.0).round() as i64;
    let lon = -sexa(f(5)?, "line 6: longitude", 180.0)?;
    let lat = sexa(f(6)?, "line 7: latitude", 90.0)?;

    let mut w = vec![];
    let opt = |i: usize| l.get(i).and_then(|s| num(s).ok());
    if let (Some(flag), Some(std), Some(dst)) = (l.get(10).and_then(|s| s.parse::<i64>().ok()), opt(8), opt(9)) {
        let want = (-(if flag == 1 { dst } else { std }) * 3600.0).round() as i64;
        if want != off {
            w.push(format!(
                "The file's daylight-saving flag says {} time (UTC{}), but its time zone is UTC{}; using the file's \
                            time zone.",
                if flag == 1 { "summer" } else { "standard" },
                fmt_offset(want),
                fmt_offset(off)
            ));
        }
    }
    let text = |i: usize| {
        l.get(i)
            .map(|s| s.replace('^', " ").trim().to_string())
            .filter(|s| !s.is_empty() && s != "Unknown" && num(s).is_err())
    };
    let place = [text(12), text(13)].into_iter().flatten().collect::<Vec<_>>().join(", ");
    let stem = std::path::Path::new(file_name).file_stem().and_then(|s| s.to_str()).unwrap_or("").trim();
    let raw = Raw {
        name: if stem.is_empty() { "Imported chart".into() } else { stem.into() },
        sex: None,
        local: midnight + secs,
        place,
        coords: Some((lat, lon)),
        tz: Tz::Offset(off),
        notes: None,
        tags: vec![],
        phone: None,
        email: None,
    };
    Ok((raw, w))
}

/// One `.jhd` file -> one chart named after the file. The file's offset is kept; a disagreement with the atlas is a warning.
pub fn import_jhd(data: &[u8], file_name: &str, atlas: Option<&Atlas>) -> Result<ImportedChart, String> {
    let (raw, mut w) = parse_jhd(&decode(data, JHD_MAX_BYTES)?, file_name)?;
    let (place, w2) = lookup(atlas, &raw.place, raw.coords)?;
    w.extend(w2);
    finish(raw, place, w)
}

// ---------------------------------------------------------------- CSV

const FIELDS: [&str; 12] =
    ["name", "date", "time", "place", "lat", "lon", "tz", "gender", "notes", "tags", "phone", "email"];

fn field(h: &str) -> Option<usize> {
    let h = h.trim().to_lowercase().replace([' ', '-'], "_");
    let f = match h.as_str() {
        "birth_date" | "dob" | "date_of_birth" => "date",
        "birth_time" | "tob" | "time_of_birth" => "time",
        "city" | "place_name" | "birth_place" | "location" => "place",
        "latitude" => "lat",
        "lng" | "long" | "longitude" => "lon",
        "zone" | "timezone" | "time_zone" | "offset" | "utc_offset" => "tz",
        "sex" => "gender",
        "note" => "notes",
        "tag" => "tags",
        "mobile" | "phone_number" | "whatsapp" => "phone",
        "e_mail" | "mail" => "email",
        _ => &h,
    };
    FIELDS.iter().position(|&x| x == f)
}

/// RFC 4180 records with the line each starts on. Err for a quote that never closes (row bounds are then unknown).
fn records(text: &str) -> Result<Vec<(usize, Vec<String>)>, String> {
    let (mut out, mut rec, mut cell) = (vec![], vec![], String::new());
    let (mut line, mut start, mut quoted) = (1, 1, false);
    let mut it = text.chars().peekable();
    while let Some(c) = it.next() {
        if quoted {
            match c {
                '"' if it.peek() == Some(&'"') => {
                    it.next();
                    cell.push('"');
                }
                '"' => quoted = false,
                _ => {
                    line += (c == '\n') as usize;
                    cell.push(c);
                }
            }
            continue;
        }
        match c {
            '"' if cell.is_empty() => quoted = true,
            ',' => rec.push(std::mem::take(&mut cell)),
            '\r' => {}
            '\n' => {
                rec.push(std::mem::take(&mut cell));
                out.push((start, std::mem::take(&mut rec)));
                line += 1;
                start = line;
            }
            _ => cell.push(c),
        }
        if out.len() > CSV_MAX_ROWS {
            return Err(format!("more than {CSV_MAX_ROWS} rows; split the file"));
        }
    }
    if quoted {
        return Err(format!("row {start}: a quoted field is never closed"));
    }
    if !cell.is_empty() || !rec.is_empty() {
        rec.push(cell);
        out.push((start, rec));
    }
    Ok(out)
}

fn parse_tz(s: &str) -> Result<Tz, String> {
    if s.is_empty() {
        return Ok(Tz::Atlas);
    }
    if s.eq_ignore_ascii_case("LMT") {
        return Ok(Tz::Lmt);
    }
    let t = s.strip_prefix("UTC").or(s.strip_prefix("GMT")).unwrap_or(s);
    if t.is_empty() {
        return Ok(Tz::Offset(0));
    }
    let bad = || format!("tz {s:?}: expected an offset like +05:30, LMT, or an IANA zone like Asia/Kolkata");
    if let Some(rest) = t.strip_prefix(['+', '-']) {
        let p: Vec<&str> = rest.split(':').collect();
        if p.len() > 3 || p.iter().any(|x| x.is_empty() || x.len() > 2 || !x.bytes().all(|b| b.is_ascii_digit())) {
            return Err(bad());
        }
        let v: Vec<i64> = p.iter().map(|x| x.parse().unwrap()).collect();
        let (h, m, sec) = (v[0], v.get(1).copied().unwrap_or(0), v.get(2).copied().unwrap_or(0));
        if h > 14 || m > 59 || sec > 59 {
            return Err(format!("tz {s:?} is out of range"));
        }
        let o = h * 3600 + m * 60 + sec;
        return Ok(Tz::Offset(if t.starts_with('-') { -o } else { o }));
    }
    if s.contains('/') && !s.contains(char::is_whitespace) {
        Ok(Tz::Zone(s.into()))
    } else {
        Err(bad())
    }
}

fn csv_row(cells: &[String], cols: &[Option<usize>; 12], atlas: Option<&Atlas>) -> Result<ImportedChart, String> {
    let get = |k: usize| cols[k].and_then(|i| cells.get(i)).map_or("", |s| s.trim());
    let ints = |s: &str, sep: char, what: &str| -> Result<Vec<i64>, String> {
        s.split(sep)
            .map(|x| x.parse::<i64>().ok().filter(|_| !x.starts_with(['+', '-'])))
            .collect::<Option<Vec<_>>>()
            .ok_or_else(|| format!("{what} {s:?} is not {}", if sep == '-' { "YYYY-MM-DD" } else { "HH:MM[:SS]" }))
    };
    let name = get(0);
    if name.is_empty() {
        return Err("name is empty".into());
    }
    let d = ints(get(1), '-', "date")?;
    if d.len() != 3 {
        return Err(format!("date {:?} is not YYYY-MM-DD", get(1)));
    }
    let midnight = day(d[0], d[1], d[2])?;
    let t = ints(get(2), ':', "time")?;
    if !(2..=3).contains(&t.len()) || t[0] > 23 || t[1] > 59 || t.get(2).is_some_and(|&s| s > 59) {
        return Err(format!("time {:?} is not a 24-hour HH:MM[:SS]", get(2)));
    }
    let coords = match (get(4), get(5)) {
        ("", "") => None,
        ("", _) | (_, "") => return Err("give both lat and lon, or neither".into()),
        (a, b) => {
            let (lat, lon) = (num(a).map_err(|e| format!("lat {e}"))?, num(b).map_err(|e| format!("lon {e}"))?);
            if lat.abs() > 90.0 || lon.abs() > 180.0 {
                return Err(format!("lat {lat} / lon {lon} is out of range"));
            }
            Some((lat, lon))
        }
    };
    let mut w = vec![];
    let sex = match get(7).to_lowercase().as_str() {
        "" => None,
        "m" | "male" => Some("m".into()),
        "f" | "female" => Some("f".into()),
        g => {
            w.push(format!("Gender {g:?} not recognised (m/f); left blank."));
            None
        }
    };
    let raw = Raw {
        name: name.into(),
        sex,
        local: midnight + t[0] * 3600 + t[1] * 60 + t.get(2).unwrap_or(&0),
        place: get(3).into(),
        coords,
        tz: parse_tz(get(6))?,
        notes: Some(get(8).to_string()).filter(|s| !s.is_empty()),
        tags: get(9).split(';').map(str::trim).filter(|s| !s.is_empty()).map(String::from).collect(),
        phone: Some(get(10).to_string()).filter(|s| !s.is_empty()),
        email: Some(get(11).to_string()).filter(|s| !s.is_empty()),
    };
    let (place, w2) = lookup(atlas, &raw.place, raw.coords)?;
    w.extend(w2);
    finish(raw, place, w)
}

/// A CSV of charts (columns in the module doc). Err only when the file as a whole is unusable.
pub fn import_csv(data: &[u8], atlas: Option<&Atlas>) -> Result<CsvImport, String> {
    let recs: Vec<_> = records(&decode(data, CSV_MAX_BYTES)?)?
        .into_iter()
        .filter(|(_, r)| r.iter().any(|c| !c.trim().is_empty()))
        .collect();
    let Some((_, first)) = recs.first() else { return Err("the file has no rows".into()) };
    let mut warnings = vec![];
    let mut cols = [None; 12];
    let header = [0, 1].iter().all(|k| first.iter().any(|h| field(h) == Some(*k)));
    if header {
        for (i, h) in first.iter().enumerate() {
            match field(h) {
                Some(k) if cols[k].is_some() => return Err(format!("column {:?} appears twice", FIELDS[k])),
                Some(k) => cols[k] = Some(i),
                None if h.trim().is_empty() => {}
                None => warnings.push(format!("Column {:?} is not used.", h.trim())),
            }
        }
        if cols[2].is_none() {
            return Err("the header has no time column".into());
        }
    } else {
        cols = std::array::from_fn(Some);
        warnings.push(format!("No header row; reading columns as {}.", FIELDS.join(", ")));
    }
    let rows = recs
        .iter()
        .skip(header as usize)
        .map(|(row, cells)| match csv_row(cells, &cols, atlas) {
            Ok(c) => CsvRow { row: *row, chart: Some(c), error: None },
            Err(e) => CsvRow { row: *row, chart: None, error: Some(e) },
        })
        .collect();
    Ok(CsvImport { rows, warnings })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::atlas::{naive, Override};

    fn fixture(n: &str) -> Vec<u8> {
        std::fs::read(format!("{}/tests/fixtures/import/{n}", env!("CARGO_MANIFEST_DIR"))).unwrap()
    }
    fn jhd(n: &str) -> Raw {
        parse_jhd(&decode(&fixture(n), JHD_MAX_BYTES).unwrap(), n).unwrap().0
    }
    fn place(id: i64, name: &str, admin1: &str, country: &str, lat: f64, lon: f64, tz: &str) -> Place {
        Place {
            id,
            name: name.into(),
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
    fn close(a: f64, b: f64, tol: f64) -> bool {
        (a - b).abs() < tol
    }
    const H: i64 = 3600;

    #[test]
    fn jhd_layout_and_signs() {
        let r = jhd("Sample Native.jhd"); // CRLF, "10.449999999999999"
        let (lat, lon) = r.coords.unwrap();
        assert_eq!(
            (r.name.as_str(), r.local, r.place.as_str()),
            ("Sample Native", naive(2001, 6, 15, 10, 45, 0), "Bangalore, India")
        );
        assert!(matches!(r.tz, Tz::Offset(o) if o == 5 * H + 1800));
        assert!(close(lat, 12.0 + 59.0 / 60.0, 1e-9) && close(lon, 77.0 + 35.0 / 60.0, 1e-9)); // 12°59' N, 77°35' E

        let r = jhd("west_lon_1926.jhd"); // west positive in the file
        let (lat, lon) = r.coords.unwrap();
        assert!(close(lat, 34.05223, 1e-3) && close(lon, -118.24368, 2e-3), "{lat} {lon}"); // GeoNames Los Angeles
        assert!(matches!(r.tz, Tz::Offset(o) if o == -8 * H));
        assert_eq!((r.local, r.place.as_str()), (naive(1926, 11, 5, 9, 30, 0), "Los Angeles, California, USA"));

        let r = jhd("south_lat_dst_1985.jhd"); // south negative, DST flag set
        let (lat, lon) = r.coords.unwrap();
        assert!(close(lat, -33.86880, 1e-4) && close(lon, 151.20930, 1e-4), "{lat} {lon}");
        assert!(matches!(r.tz, Tz::Offset(o) if o == 11 * H));

        let r = jhd("lmt_1901_minimal.jhd"); // 7 lines only, fractional minutes in the zone
        assert!(matches!(r.tz, Tz::Offset(o) if o == 5 * H + 8 * 60 + 50));
        assert_eq!((r.place.as_str(), r.local), ("", naive(1901, 9, 22, 5, 45, 0)));

        assert_eq!(jhd("latin1_west.jhd").place, "San Martín de Prueba, Colombia");
        let (_, w) = parse_jhd(&decode(&fixture("dst_flag_mismatch_1946.jhd"), 9999).unwrap(), "x").unwrap();
        assert!(w[0].contains("summer time (UTC-04:00), but its time zone is UTC-05:00"), "{w:?}");
        assert!(parse_jhd(&decode(&fixture("south_lat_dst_1985.jhd"), 9999).unwrap(), "x").unwrap().1.is_empty());
    }

    #[test]
    fn jhd_rejects_bad_input() {
        let err = |b: &[u8]| import_jhd(b, "x.jhd", None).unwrap_err();
        assert!(err(&fixture("bad_minutes.jhd")).contains("line 4"));
        assert!(err(b"1\n2\n2000\n10.0\n").contains("7 lines"));
        assert!(err(b"2\n30\n1990\n10.0\n-5.3\n-77\n28\n").contains("not a date"));
        assert!(err(b"2\n1\n1700\n10.0\n-5.3\n-77\n28\n").contains("1800-2399"));
        assert!(err(b"2\n1\n1990\nNaN\n-5.3\n-77\n28\n").contains("not a number"));
        assert!(err(b"2\n1\n1990\n10.0\n-5.3\n-181\n28\n").contains("longitude"));
        assert!(err(b"2\n1\n1990\n10.0\n-5.3\n-77\n91\n").contains("latitude"));
        assert!(err(b"2\n1\n1990\n10.0\n-16.0\n-77\n28\n").contains("time zone"));
        assert!(err(b"2\n1\n1990\n24.0\n-5.3\n-77\n28\n").contains("clock time"));
        assert!(err(b"2\x001\n").contains("not a text file"));
        assert!(err(&vec![b'1'; JHD_MAX_BYTES + 1]).contains("limit"));
    }

    #[test]
    fn jhd_offset_vs_atlas() {
        let finish_with = |n: &str, p: Place| finish(jhd(n), Some(p), vec![]).unwrap();
        // matches the atlas: IANA reading used, no "differs" warning
        let c = finish_with(
            "Sample Native.jhd",
            place(1277333, "Bengaluru", "Karnataka", "IN", 12.97194, 77.59369, "Asia/Kolkata"),
        );
        assert_eq!((c.utc_offset_s, c.place_id, c.tz_zone.as_str()), (5 * H + 1800, Some(1277333), "Asia/Kolkata"));
        assert!(!c.tz_source_rule.starts_with("manual") && !c.warnings.iter().any(|w| w.contains("differs")), "{c:?}");
        assert!(close(c.jd_ut, jd_from_utc(naive(2001, 6, 15, 5, 15, 0)), 1e-9));
        let c = finish_with(
            "west_lon_1926.jhd",
            place(5368361, "Los Angeles", "California", "US", 34.05223, -118.24368, "America/Los_Angeles"),
        );
        assert_eq!((c.utc_offset_s, c.tz_source_rule.as_str()), (-8 * H, "iana:America/Los_Angeles"));
        // historical India: Calcutta 1944 ran on war time (+06:30); the file says IST
        let c = finish_with(
            "war_time_1944.jhd",
            place(1275004, "Kolkata", "West Bengal", "IN", 22.56263, 88.36304, "Asia/Kolkata"),
        );
        assert_eq!((c.utc_offset_s, c.tz_source_rule.as_str()), (5 * H + 1800, "manual:offset"));
        assert!(
            c.warnings.iter().any(|w| w.contains("UTC+05:30 differs") && w.contains("UTC+06:30")),
            "{:?}",
            c.warnings
        );
        // Delhi 1901: the file has Delhi's LMT +05:08:50, the same as the atlas default (LMT of the chart's longitude);
        // the atlas still explains the pre-1906 situation
        let c = finish_with(
            "lmt_1901_minimal.jhd",
            place(1261481, "New Delhi", "Delhi", "IN", 28.63576, 77.22445, "Asia/Kolkata"),
        );
        assert_eq!(
            (c.utc_offset_s, c.tz_source_rule.as_str()),
            (5 * H + 530, "override:india_local_mean_time_pre1906")
        );
        assert!(
            c.warnings.iter().any(|w| w.contains("Madras")) && !c.warnings.iter().any(|w| w.contains("differs")),
            "{:?}",
            c.warnings
        );
        // the same file read as Madras railway time (+05:21:10) is a known alternative, not an unknown offset
        let mut r = jhd("lmt_1901_minimal.jhd");
        r.tz = Tz::Offset(5 * H + 21 * 60 + 10);
        let c = finish(r, Some(place(1261481, "New Delhi", "Delhi", "IN", 28.63576, 77.22445, "Asia/Kolkata")), vec![])
            .unwrap();
        assert!(
            !c.tz_source_rule.starts_with("manual") && c.warnings.iter().any(|w| w.contains("atlas default")),
            "{c:?}"
        );
        // New York 1946: the file uses EST, the clocks were on EDT
        let c = finish_with(
            "dst_flag_mismatch_1946.jhd",
            place(5122732, "Jamaica", "New York", "US", 40.69149, -73.80569, "America/New_York"),
        );
        assert!(
            c.utc_offset_s == -5 * H && c.warnings.iter().any(|w| w.contains("differs") && w.contains("UTC-04:00")),
            "{c:?}"
        );
        // no atlas: the file's offset, coordinates kept, a "not checked" warning
        let c = import_jhd(&fixture("south_lat_dst_1985.jhd"), "/some/dir/south_lat_dst_1985.jhd", None).unwrap();
        assert_eq!(
            (c.name.as_str(), c.tz_zone.as_str(), c.place_id, c.utc_offset_s),
            ("south_lat_dst_1985", "manual", None, 11 * H)
        );
        assert!(c.warnings[0].contains("not checked"));
        assert!(close(c.jd_ut, jd_from_utc(naive(1985, 1, 11, 17, 5, 0)), 1e-9));
    }

    #[test]
    fn csv_rows() {
        let r = import_csv(&fixture("charts.csv"), None).unwrap();
        assert!(r.warnings.is_empty(), "{:?}", r.warnings);
        let ok: Vec<_> = r.rows.iter().filter_map(|x| x.chart.as_ref().map(|c| (x.row, c))).collect();
        let bad: Vec<_> = r.rows.iter().filter_map(|x| x.error.as_ref().map(|e| (x.row, e.as_str()))).collect();
        assert_eq!(
            ok.iter().map(|(n, c)| (*n, c.name.as_str())).collect::<Vec<_>>(),
            [(2, "Sample Native"), (3, "Quote \"Q\" Test"), (5, "Sydney DST"), (6, "Delhi LMT"), (17, "Odd gender")]
        );
        let c = ok[0].1;
        assert_eq!(
            (c.sex.as_deref(), c.notes.as_deref(), c.tags.clone(), c.utc_offset_s),
            (Some("m"), Some("synthetic, example 1"), vec!["sample".to_string(), "example".into()], 5 * H + 1800)
        );
        let c = ok[1].1; // IANA zone with no atlas place: zone history still applies (EDT)
        assert_eq!(
            (c.notes.as_deref(), c.sex.as_deref(), c.tz_zone.as_str(), c.utc_offset_s),
            (Some("two\nlines"), Some("f"), "America/New_York", -4 * H)
        );
        assert_eq!((ok[2].1.utc_offset_s, ok[3].1.utc_offset_s), (11 * H, lmt_offset(77.209)));
        assert!(ok[4].1.warnings[0].contains("Gender"));
        let want = [
            (8, "name is empty"),
            (9, "not a date"),
            (10, "24-hour"),
            (11, "out of range"),
            (12, "not a number"),
            (13, "1800-2399"),
            (14, "no time zone"),
            (15, "No time zone found"),
            (16, "out of range"),
        ];
        assert_eq!(bad.len(), want.len(), "{bad:?}");
        for ((n, e), (wn, ws)) in bad.iter().zip(want) {
            assert!(*n == wn && e.contains(ws), "row {n}: {e}");
        }
    }

    #[test]
    fn csv_phone_and_email() {
        // the app's export layout, and the mobile alias
        let r = import_csv(
            b"name,date,time,place,lat,lon,tz,gender,notes,tags,phone,email\nA,2000-01-01,12:00,,10,20,+01:00,,,,+919876543210,a@example.invalid\n",
            None,
        )
        .unwrap();
        let c = r.rows[0].chart.as_ref().unwrap();
        assert_eq!((c.phone.as_deref(), c.email.as_deref()), (Some("+919876543210"), Some("a@example.invalid")));
        assert_eq!(c.record_json()["phone"], "+919876543210");
        let r =
            import_csv(b"Name,DOB,TOB,Lat,Lon,TZ,Mobile\nB,2000-01-01,12:00,10,20,+01:00,98765 43210\n", None).unwrap();
        assert!(r.warnings.is_empty(), "{:?}", r.warnings);
        let c = r.rows[0].chart.as_ref().unwrap();
        assert_eq!((c.phone.as_deref(), c.email.as_deref()), (Some("98765 43210"), None));
    }

    #[test]
    fn csv_headers_and_file_errors() {
        let r = import_csv(b"A,2000-01-01,12:00,,10,20,+01:00\n", None).unwrap(); // no header: default order
        assert!(r.rows[0].chart.is_some() && r.warnings[0].contains("No header"));
        let r = import_csv(
            "\u{feff}DOB,Name,TOB,Latitude,Longitude,Offset,Sex,Extra\r\n2000-01-01,Ann,06:00,10,20,-03:00,F,y\r\n"
                .as_bytes(),
            None,
        )
        .unwrap();
        let c = r.rows[0].chart.as_ref().unwrap();
        assert_eq!(
            (c.name.as_str(), c.sex.as_deref(), c.utc_offset_s, r.warnings.clone()),
            ("Ann", Some("f"), -3 * H, vec!["Column \"Extra\" is not used.".to_string()])
        );
        assert!(import_csv(b"name,date\nA,2000-01-01\n", None).unwrap_err().contains("no time column"));
        assert!(import_csv(b"name,date,time,name\n", None).unwrap_err().contains("twice"));
        assert!(import_csv(b"name,date,time\n\"A,2000\n", None).unwrap_err().contains("never closed"));
        assert!(import_csv(b"\n ,\n", None).unwrap_err().contains("no rows"));
        assert!(import_csv(&vec![b'a'; CSV_MAX_BYTES + 1], None).unwrap_err().contains("limit"));
        assert!(import_csv(&b"x\n".repeat(CSV_MAX_ROWS + 2), None).unwrap_err().contains("rows"));
        let r = import_csv(b"name,date,time,lat,lon,tz\n\xc9mile,2000-01-01,10:00,1,2,+00:00\n", None).unwrap(); // Latin-1
        assert_eq!(r.rows[0].chart.as_ref().unwrap().name, "Émile");
        assert!(import_csv(b"name,date,time,lat,lon,tz\nA,2000-01-01,10:00,1,,+00:00\n", None).unwrap().rows[0]
            .error
            .as_ref()
            .unwrap()
            .contains("both"));
    }

    #[test]
    fn record_round_trip() {
        let c = import_jhd(&fixture("Sample Native.jhd"), "Sample Native.jhd", None).unwrap();
        let j = c.record_json();
        // every key is a ChartRecord field (app/lib/data/db.dart _cols + tags)
        let cols = [
            "kind",
            "name",
            "sex",
            "birth_local",
            "place_name",
            "place_id",
            "lat",
            "lon",
            "country",
            "admin1",
            "tz_zone",
            "tz_choice",
            "utc_offset_s",
            "jd_ut",
            "notes",
            "tags",
            "phone",
            "email",
        ];
        assert_eq!(j.as_object().unwrap().keys().filter(|k| !cols.contains(&k.as_str())).count(), 0);
        assert_eq!(
            (j["birth_local"].as_str(), j["tz_choice"]["offset"].as_i64()),
            (Some("2001-06-15T10:45:00"), Some(19800))
        );
        // the stored truth (local time + chosen offset) gives the stored jd_ut back
        let p = place(0, "", "", "", c.lat, c.lon, "Asia/Kolkata");
        let local = naive(2001, 6, 15, 10, 45, 0);
        let t = to_ut(local, &p, Some(Override::Seconds(j["utc_offset_s"].as_i64().unwrap()))).unwrap();
        assert_eq!(t.jd_ut.unwrap(), j["jd_ut"].as_f64().unwrap());
    }

    #[test]
    fn with_atlas_db_if_present() {
        let path = std::env::var("ATLAS_DB")
            .unwrap_or(concat!(env!("CARGO_MANIFEST_DIR"), "/../data/geo/places_ship.sqlite").into());
        let Ok(db) = Atlas::open(&path) else { return };
        if db.search("Kolkata", None, 1).is_err() {
            return;
        } // no DB in a fresh checkout
        let c = import_jhd(&fixture("war_time_1944.jhd"), "k.jhd", Some(&db)).unwrap();
        assert_eq!((c.place_id, c.country.as_deref(), c.utc_offset_s), (Some(1275004), Some("IN"), 5 * H + 1800));
        assert!(c.warnings.iter().any(|w| w.contains("differs")), "{:?}", c.warnings);
        let c = import_jhd(&fixture("west_lon_1926.jhd"), "la.jhd", Some(&db)).unwrap();
        assert!(c.place_id.is_some() && c.warnings.is_empty(), "{c:?}");
        let r = import_csv(b"name,date,time,place\nA,1990-01-01,10:00,Mumbai\nB,1990-01-01,10:00,Qwxzzy\n", Some(&db))
            .unwrap();
        let a = r.rows[0].chart.as_ref().unwrap();
        assert!(
            a.place_id == Some(1275339) && a.utc_offset_s == 5 * H + 1800 && a.warnings[0].contains("name only"),
            "{a:?}"
        );
        assert!(r.rows[1].error.as_ref().unwrap().contains("not in the atlas"));
    }
}
