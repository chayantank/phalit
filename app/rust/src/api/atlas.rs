//! Bridge API for the atlas (engine_rs::atlas): place search/resolve and local clock time <-> UT.
//! Datetimes cross the bridge as naive seconds since 1970-01-01 (wall clock or UTC), as in engine_rs::atlas.
use engine_rs::atlas as a;
use std::sync::Mutex;

pub(crate) static ATLAS: Mutex<Option<a::Atlas>> = Mutex::new(None);

pub struct Place {
    pub id: i64, // 0 = entered by hand, not in the atlas
    pub name: String,
    pub admin1: Option<String>,
    pub country: Option<String>,
    pub lat: f64,
    pub lon: f64,
    pub population: i64,
    pub tz: String,
    pub matched: Option<String>,
    /// Hindi place and state names (GeoNames, South Asia), for display in Hindi; None when the atlas has none.
    pub name_hi: Option<String>,
    pub admin1_hi: Option<String>,
}

pub struct Reading {
    pub jd_ut: f64,
    pub utc: i64,
    pub offset: i64,
    pub zone_name: String,
    pub source_rule: String,
}

pub struct ToUt {
    /// None when status is "ambiguous" or "nonexistent": the user must pick an alternative.
    pub chosen: Option<Reading>,
    pub warnings: Vec<String>,
    pub alternatives: Vec<Reading>,
    /// ok | uncertain | lmt | ambiguous | nonexistent | manual
    pub status: String,
}

pub struct LocalTime {
    pub local: i64,
    pub offset: i64,
    pub zone_name: String,
    pub warnings: Vec<String>,
}

fn to_core(p: &Place) -> a::Place {
    a::Place {
        id: p.id,
        name: p.name.clone(),
        admin1: p.admin1.clone(),
        admin2: None,
        country: p.country.clone(),
        lat: p.lat,
        lon: p.lon,
        elevation: None,
        population: p.population,
        tz: p.tz.clone(),
        matched: None,
        name_hi: p.name_hi.clone(),
        admin1_hi: p.admin1_hi.clone(),
    }
}

fn from_core(p: a::Place) -> Place {
    Place {
        id: p.id,
        name: p.name,
        admin1: p.admin1,
        country: p.country,
        lat: p.lat,
        lon: p.lon,
        population: p.population,
        tz: p.tz,
        matched: p.matched,
        name_hi: p.name_hi,
        admin1_hi: p.admin1_hi,
    }
}

fn with_atlas<T, E: ToString>(f: impl FnOnce(&a::Atlas) -> Result<T, E>) -> Result<T, String> {
    let g = ATLAS.lock().map_err(|e| e.to_string())?;
    f(g.as_ref().ok_or("atlas not opened")?).map_err(|e| e.to_string())
}

/// Open the atlas database (places_ship.sqlite) read-only; call once at startup.
#[flutter_rust_bridge::frb(sync)]
pub fn atlas_open(path: String) -> Result<(), String> {
    let db = a::Atlas::open(&path).map_err(|e| format!("{path}: {e}"))?;
    *ATLAS.lock().map_err(|e| e.to_string())? = Some(db);
    Ok(())
}

#[flutter_rust_bridge::frb(sync)]
pub fn atlas_search(query: String, country: Option<String>, limit: i64) -> Result<Vec<Place>, String> {
    with_atlas(|db| db.search(&query, country.as_deref(), limit).map(|v| v.into_iter().map(from_core).collect()))
}

#[flutter_rust_bridge::frb(sync)]
pub fn atlas_resolve(id: i64) -> Result<Option<Place>, String> {
    with_atlas(|db| db.resolve(id).map(|p| p.map(from_core)))
}

/// Wall-clock time at the place -> UT. `manual`: "LMT", "+05:30[:00]" or an override rule id.
#[flutter_rust_bridge::frb(sync)]
pub fn local_to_ut(local: i64, place: Place, manual: Option<String>) -> Result<ToUt, String> {
    let r = a::to_ut(local, &to_core(&place), manual.as_deref().map(a::Override::Text))?;
    let reading = |c: a::Reading| Reading {
        jd_ut: c.jd_ut,
        utc: c.utc,
        offset: c.offset,
        zone_name: c.zone_name,
        source_rule: c.source_rule,
    };
    Ok(ToUt {
        chosen: match (r.jd_ut, r.utc, r.offset) {
            (Some(jd_ut), Some(utc), Some(offset)) => {
                Some(Reading { jd_ut, utc, offset, zone_name: r.zone_name, source_rule: r.source_rule })
            }
            _ => None,
        },
        warnings: r.warnings,
        alternatives: r.alternatives.into_iter().map(reading).collect(),
        status: r.status.into(),
    })
}

/// UTC (naive seconds) -> wall-clock time at the place, with the same default rules as local_to_ut.
#[flutter_rust_bridge::frb(sync)]
pub fn ut_to_local(utc: i64, place: Place) -> Result<LocalTime, String> {
    let r = a::from_ut(utc, &to_core(&place), None)?;
    Ok(LocalTime {
        local: r.reading.local,
        offset: r.reading.offset,
        zone_name: r.reading.zone_name,
        warnings: r.warnings,
    })
}
