//! Differential-test CLI for the atlas: `atlas_cli <places.sqlite>`, stdin JSON [{op, ...}] -> stdout JSON results.
//! ops: norm {ss}, search {q, country, limit}, resolve {id}, rules, to_ut {place, local, override}, from_ut {place, jd|utc, override}.
//! Datetimes are "YYYY-MM-DDTHH:MM:SS", offsets seconds, override a string or seconds.
use engine_rs::atlas::*;
use serde_json::{json, Value};

fn iso(t: i64) -> String {
    let (y, mo, d, h, mi, s) = ymdhms(t);
    format!("{y:04}-{mo:02}-{d:02}T{h:02}:{mi:02}:{s:02}")
}

fn parse_iso(v: &Value) -> i64 {
    let n: Vec<i64> = v.as_str().unwrap().split(['-', 'T', ':']).map(|x| x.parse().unwrap()).collect();
    naive(n[0], n[1], n[2], n[3], n[4], n[5])
}

fn place_json(p: &Place) -> Value {
    json!({"id": p.id, "name": p.name, "admin1": p.admin1, "admin2": p.admin2, "country": p.country, "lat": p.lat, "lon": p.lon,
           "elevation": p.elevation, "population": p.population, "tz": p.tz, "matched": p.matched,
           "name_hi": p.name_hi, "admin1_hi": p.admin1_hi})
}

fn place(v: &Value) -> Place {
    let s = |k: &str| v[k].as_str().map(String::from);
    Place {
        id: v["id"].as_i64().unwrap_or(0),
        name: s("name").unwrap_or_default(),
        admin1: s("admin1"),
        admin2: s("admin2"),
        country: s("country"),
        lat: v["lat"].as_f64().unwrap(),
        lon: v["lon"].as_f64().unwrap(),
        elevation: v["elevation"].as_i64(),
        population: v["population"].as_i64().unwrap_or(0),
        tz: s("tz").unwrap(),
        matched: None,
        name_hi: s("name_hi"),
        admin1_hi: s("admin1_hi"),
    }
}

fn reading(r: &Reading) -> Value {
    json!({"jd_ut": r.jd_ut, "utc_datetime": iso(r.utc), "offset": r.offset, "zone_name": r.zone_name, "source_rule": r.source_rule})
}

fn local(r: &LocalReading) -> Value {
    json!({"local_datetime": iso(r.local), "offset": r.offset, "zone_name": r.zone_name, "source_rule": r.source_rule})
}

fn main() {
    let db = std::env::args().nth(1).map(|p| Atlas::open(&p).expect("open db"));
    let input: Vec<Value> = serde_json::from_reader(std::io::stdin()).expect("stdin: JSON array");
    let out: Vec<Value> = input.iter().map(|q| {
        let ovr = match &q["override"] {
            Value::String(s) => Some(Override::Text(s)),
            Value::Number(n) => Some(Override::Seconds(n.as_i64().unwrap())),
            _ => None,
        };
        match q["op"].as_str().unwrap() {
            "norm" => json!(q["ss"].as_array().unwrap().iter().map(|s| norm(s.as_str().unwrap())).collect::<Vec<_>>()),
            "search" => {
                let hits = db.as_ref().unwrap().search(q["q"].as_str().unwrap(), q["country"].as_str(), q["limit"].as_i64().unwrap_or(10));
                json!(hits.unwrap().iter().map(place_json).collect::<Vec<_>>())
            }
            "resolve" => db.as_ref().unwrap().resolve(q["id"].as_i64().unwrap()).unwrap().map_or(Value::Null, |p| { let mut v = place_json(&p); v.as_object_mut().unwrap().remove("matched"); v }),
            "rules" => json!(rules().iter().map(|r| json!({"id": r.id, "offset": r.offset, "zone_name": r.zone_name,
                "default": r.default, "warning": r.warning, "from": r.from.map(iso), "to": r.to.map(iso)})).collect::<Vec<_>>()),
            "to_ut" => match to_ut(parse_iso(&q["local"]), &place(&q["place"]), ovr) {
                Ok(r) => json!({"jd_ut": r.jd_ut, "utc_datetime": r.utc.map(iso), "offset": r.offset, "zone_name": r.zone_name,
                    "source_rule": r.source_rule, "warnings": r.warnings, "status": r.status,
                    "alternatives": r.alternatives.iter().map(reading).collect::<Vec<_>>()}),
                Err(e) => json!({"error": e}),
            },
            "from_ut" => {
                let utc = q["jd"].as_f64().map_or_else(|| parse_iso(&q["utc"]), utc_from_jd);
                match from_ut(utc, &place(&q["place"]), ovr) {
                    Ok(r) => json!({"reading": local(&r.reading), "warnings": r.warnings,
                                    "alternatives": r.alternatives.iter().map(local).collect::<Vec<_>>()}),
                    Err(e) => json!({"error": e}),
                }
            }
            op => panic!("unknown op {op}"),
        }
    }).collect();
    serde_json::to_writer(std::io::stdout(), &out).unwrap();
}
