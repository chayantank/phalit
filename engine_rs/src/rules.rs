//! Rules-engine evaluator: conditions and find_yogas over the rule files in content/.
//! Conditions are the YAML rule DSL as JSON values (the caller loads the rule files).
//! Three-valued logic: a primitive that lacks an input (birth moment, shadbala, a chara karaka lost to a tie)
//! raises NotComputable; `all`/`any`/`n_of` still decide when the known branches suffice (see p_all, p_any).
//! Core tables are core.yaml facts (BPHS 3.49-58, 3.55 relationships, graha drishti).

use crate::jaimini::{self, Pos, SChart};
use crate::*;
use serde_json::{json, Map, Value};

#[derive(Clone, Debug, PartialEq)]
pub enum E {
    NotComputable(String),
    Fail(String),
}
type R<T> = Result<T, E>;
fn fail<T>(m: impl Into<String>) -> R<T> {
    Err(E::Fail(m.into()))
}
fn nc<T>(m: impl Into<String>) -> R<T> {
    Err(E::NotComputable(m.into()))
}

/// Rules-engine chart. Optional inputs left empty make their primitives NotComputable.
#[derive(Clone, Debug, Default)]
pub struct RChart {
    pub lagna: Option<Pos>,
    /// (planet, position, daily speed if known)
    pub planets: Vec<(&'static str, Pos, Option<f64>)>,
    pub sex: Option<String>,
    pub sun_above_horizon: Option<bool>,
    /// shadbala "strong" per planet; None = no shadbala at all
    pub strong: Option<Vec<(&'static str, Option<bool>)>>,
    /// hora_lagna, ghatika_lagna, bhava_lagna when the birth moment is known
    pub special_lagnas: Vec<(&'static str, Pos)>,
    pub minutes_from_meridian: Option<f64>,
    /// time-based upagraha longitudes (mandi, mandi_pd, ...)
    pub upagrahas: Vec<(&'static str, f64)>,
    pub karaka_scheme: Option<String>,
    pub upapada_rule: Option<String>,
}

impl RChart {
    /// From the chart as JSON, an object of these fields (planet names must be among PLANETS).
    pub fn from_json(v: &Value) -> Result<RChart, String> {
        let pos = |v: &Value| -> Result<Pos, String> {
            Ok(Pos { sign: v["sign"].as_u64().ok_or("sign")? as usize, deg: v["deg"].as_f64().ok_or("deg")? })
        };
        let name = |n: &str| {
            PLANETS
                .iter()
                .chain(&TIME_UPAGRAHAS)
                .chain(&SPECIAL_LAGNAS)
                .find(|x| **x == n)
                .copied()
                .ok_or_else(|| format!("unknown name {n}"))
        };
        let obj = |k: &str| v.get(k).and_then(|x| x.as_object());
        let mut c = RChart { lagna: v.get("lagna").map(pos).transpose()?, ..Default::default() };
        for (n, p) in obj("planets").ok_or("planets")? {
            c.planets.push((name(n)?, pos(p)?, p.get("speed").and_then(|x| x.as_f64())));
        }
        c.sex = v.get("sex").and_then(|x| x.as_str()).map(String::from);
        c.sun_above_horizon = v.get("sun_above_horizon").and_then(|x| x.as_bool());
        c.strong = obj("shadbala")
            .map(|m| {
                m.iter()
                    .map(|(n, x)| Ok((name(n)?, x.get("strong").and_then(|b| b.as_bool()))))
                    .collect::<Result<_, String>>()
            })
            .transpose()?;
        for k in SPECIAL_LAGNAS {
            if let Some(p) = v.get(k) {
                c.special_lagnas.push((k, pos(p)?));
            }
        }
        c.minutes_from_meridian = v.get("minutes_from_meridian").and_then(|x| x.as_f64());
        if let Some(m) = obj("upagrahas") {
            for (n, x) in m {
                c.upagrahas.push((name(n)?, x.as_f64().ok_or("upagraha")?));
            }
        }
        c.karaka_scheme = v.get("karaka_scheme").and_then(|x| x.as_str()).map(String::from);
        c.upapada_rule = v.get("upapada_rule").and_then(|x| x.as_str()).map(String::from);
        Ok(c)
    }
}

const SEVEN: [&str; 7] = ["sun", "moon", "mars", "mercury", "jupiter", "venus", "saturn"];
const KARAKAS: [&str; 8] = [
    "atmakaraka",
    "amatyakaraka",
    "bhratrikaraka",
    "matrikaraka",
    "pitrikaraka",
    "putrakaraka",
    "jnatikaraka",
    "darakaraka",
];
const SPECIAL_LAGNAS: [&str; 3] = ["hora_lagna", "ghatika_lagna", "bhava_lagna"];
const SUN_UPAGRAHAS: [&str; 5] = upagraha::SUN_BASED;
const TIME_UPAGRAHAS: [&str; 5] = upagraha::TIME_BASED;
const NOT_REFS: [&str; 9] = ["in", "signs", "kinds", "a", "b", "where", "if", "then", "conditions"];

// --- core.yaml facts ------------------------------------------------------------------------------
fn exaltation(p: &str) -> Option<usize> {
    SEVEN.iter().position(|x| *x == p).map(|i| [0, 1, 9, 5, 3, 11, 6][i])
}
/// Moolatrikona (sign, from, to), both ends inclusive.
fn moolatrikona(p: &str) -> Option<(usize, f64, f64)> {
    SEVEN.iter().position(|x| *x == p).map(|i| {
        [
            (4, 0.0, 20.0),
            (1, 3.0, 30.0),
            (0, 0.0, 12.0),
            (5, 15.0, 20.0),
            (8, 0.0, 10.0),
            (6, 0.0, 15.0),
            (10, 0.0, 20.0),
        ][i]
    })
}
fn house_group(s: &str) -> R<Vec<i64>> {
    Ok(match s {
        "kendra" => vec![1, 4, 7, 10],
        "trikona" => vec![1, 5, 9],
        "dusthana" => vec![6, 8, 12],
        "upachaya" => vec![3, 6, 10, 11],
        "panaphara" => vec![2, 5, 8, 11],
        "apoklima" => vec![3, 6, 9, 12],
        "maraka" => vec![2, 7],
        _ => return fail(format!("KeyError: house group {s}")),
    })
}
fn planet_set(s: &str) -> R<Vec<String>> {
    let v: &[&str] = match s {
        "seven" => &SEVEN,
        "tara_grahas" => &["mars", "mercury", "jupiter", "venus", "saturn"],
        "natural_benefics" => &["jupiter", "venus", "mercury"],
        "natural_malefics" => &["sun", "mars", "saturn", "rahu", "ketu"],
        _ => return fail(format!("KeyError: planet set {s}")),
    };
    Ok(v.iter().map(|x| x.to_string()).collect())
}
fn sign_group(s: &str) -> R<Vec<usize>> {
    Ok(match s {
        "movable" => vec![0, 3, 6, 9],
        "fixed" => vec![1, 4, 7, 10],
        "dual" => vec![2, 5, 8, 11],
        _ => return fail(format!("KeyError: sign group {s}")),
    })
}
fn aspect_offsets(p: &str) -> &'static [usize] {
    match p {
        "mars" => &[4, 7, 8],
        "jupiter" => &[5, 7, 9],
        "saturn" => &[3, 7, 10],
        _ => &[7],
    }
}

/// "lord_N" / "lord_N_from_REF" and "house_N" / "house_N_from_REF": (N, REF).
fn parse_ref<'a>(s: &'a str, prefix: &str) -> Option<(i64, Option<&'a str>)> {
    let rest = s.strip_prefix(prefix)?;
    let d = rest.find(|c: char| !c.is_ascii_digit()).unwrap_or(rest.len());
    let n = rest[..d].parse().ok()?;
    match &rest[d..] {
        "" => Some((n, None)),
        t => t
            .strip_prefix("_from_")
            .filter(|w| !w.is_empty() && w.chars().all(|c| c.is_ascii_alphanumeric() || c == '_'))
            .map(|w| (n, Some(w))),
    }
}

fn s_of(v: &Value) -> R<&str> {
    v.as_str().map_or_else(|| fail(format!("TypeError: expected a string, got {v}")), Ok)
}
fn i_of(v: &Value) -> R<i64> {
    v.as_i64().map_or_else(|| fail(format!("TypeError: expected an int, got {v}")), Ok)
}
fn get<'a>(a: &'a Map<String, Value>, k: &str) -> R<&'a Value> {
    a.get(k).map_or_else(|| fail(format!("KeyError: {k}")), Ok)
}
fn list(v: &Value) -> R<&Vec<Value>> {
    v.as_array().map_or_else(|| fail(format!("TypeError: expected a list, got {v}")), Ok)
}

pub struct Engine<'a> {
    pub chart: &'a RChart,
    jaimini: Option<Map<String, Value>>,
}

impl<'a> Engine<'a> {
    pub fn new(chart: &'a RChart) -> Self {
        Engine { chart, jaimini: None }
    }

    fn pos(&self, who: &str) -> R<Pos> {
        if who == "lagna" {
            return self.chart.lagna.map_or_else(|| fail("KeyError: lagna"), Ok);
        }
        self.chart.planets.iter().find(|x| x.0 == who).map(|x| x.1).map_or_else(|| fail(format!("KeyError: {who}")), Ok)
    }

    // --- basics ---------------------------------------------------------------------------------
    pub fn sign(&mut self, who: &str) -> R<usize> {
        if let Some((n, r)) = parse_ref(who, "house_") {
            let rv = self.ref_(&json!(r.unwrap_or("lagna")))?;
            return Ok(((self.sign(s_of(&rv)?)? as i64 + n - 1).rem_euclid(12)) as usize);
        }
        if SPECIAL_LAGNAS.contains(&who) {
            return self
                .chart
                .special_lagnas
                .iter()
                .find(|x| x.0 == who)
                .map(|x| x.1.sign)
                .map_or_else(|| nc(format!("{who} needs the birth moment")), Ok);
        }
        if who.starts_with("arudha_") || who == "upapada" || who == "karakamsa" {
            let j = self.jaimini()?;
            return j
                .get(who)
                .and_then(|v| v.as_u64())
                .map(|x| x as usize)
                .map_or_else(|| fail(format!("KeyError: {who}")), Ok);
        }
        if SUN_UPAGRAHAS.contains(&who) || TIME_UPAGRAHAS.contains(&who) {
            return Ok(pyfloordiv(self.lon(who)?, 30.0) as usize);
        }
        Ok(self.pos(who)?.sign)
    }

    fn upagraha(&mut self, who: &str) -> R<f64> {
        if let Some(i) = SUN_UPAGRAHAS.iter().position(|x| *x == who) {
            return Ok(upagraha::sun_based(self.lon("sun")?)[i]);
        }
        self.chart
            .upagrahas
            .iter()
            .find(|x| x.0 == who)
            .map(|x| x.1)
            .map_or_else(|| nc(format!("{who} needs the birth moment")), Ok)
    }

    fn jaimini(&mut self) -> R<&Map<String, Value>> {
        if self.jaimini.is_none() {
            let c = self.chart;
            if PLANETS.iter().any(|p| !c.planets.iter().any(|x| x.0 == *p)) {
                return fail("KeyError: jaimini needs all nine planets");
            }
            let sc = SChart { lagna: self.pos("lagna")?, planets: c.planets.iter().map(|x| (x.0, x.1)).collect() };
            let scheme = c.karaka_scheme.as_deref().unwrap_or("8");
            let mut m = Map::new();
            for (k, v) in jaimini::points(&sc, scheme, c.upapada_rule.as_deref().unwrap_or("a12")).map_err(E::Fail)? {
                m.insert(k, json!(v));
            }
            for (role, ps) in jaimini::chara_karakas(&sc, scheme).map_err(E::Fail)? {
                m.insert(role.into(), if ps.len() == 1 { json!(ps[0]) } else { json!(ps) });
            }
            self.jaimini = Some(m);
        }
        Ok(self.jaimini.as_ref().unwrap())
    }

    pub fn house(&mut self, planet: &str, r: &str) -> R<i64> {
        Ok((self.sign(planet)? as i64 - self.sign(r)? as i64).rem_euclid(12) + 1)
    }

    pub fn houses(&self, spec: &Value) -> R<Vec<i64>> {
        if let Some(s) = spec.as_str() {
            return house_group(s);
        }
        list(spec)?.iter().map(i_of).collect()
    }

    pub fn planets(&self, spec: &Value) -> R<Vec<String>> {
        if let Some(s) = spec.as_str() {
            return planet_set(s);
        }
        list(spec)?.iter().map(|v| s_of(v).map(String::from)).collect()
    }

    pub fn lord(&mut self, house_no: i64, r: &str) -> R<&'static str> {
        Ok(SIGN_LORDS[(self.sign(r)? as i64 + house_no - 1).rem_euclid(12) as usize])
    }

    pub fn aspected_signs(&mut self, planet: &str) -> R<Vec<usize>> {
        if SUN_UPAGRAHAS.contains(&planet) || TIME_UPAGRAHAS.contains(&planet) {
            return nc(format!("aspect of {planet} is not defined"));
        }
        let s = self.sign(planet)?;
        Ok(aspect_offsets(planet).iter().map(|h| (s + h - 1) % 12).collect())
    }

    /// Dignities of a planet in its sign, or in sign s (the navamsa, no moolatrikona degree test).
    pub fn dignities(&mut self, planet: &str, s: Option<usize>) -> R<Vec<&'static str>> {
        let deg = if s.is_none() {
            Some(
                self.chart
                    .planets
                    .iter()
                    .find(|x| x.0 == planet)
                    .map(|x| x.1.deg)
                    .map_or_else(|| fail(format!("KeyError: {planet}")), Ok)?,
            )
        } else {
            None
        };
        let s = match s {
            Some(s) => s,
            None => self.sign(planet)?,
        };
        let mut out = vec![];
        if let Some(e) = exaltation(planet) {
            if s == e {
                out.push("exalted");
            }
            if s == (e + 6) % 12 {
                out.push("debilitated");
            }
        }
        if SIGN_LORDS[s] == planet {
            out.push("own");
        }
        if let (Some((ms, from, to)), Some(d)) = (moolatrikona(planet), deg) {
            if s == ms && from <= d && d <= to {
                out.push("moolatrikona");
            }
        }
        let lord = SIGN_LORDS[s];
        if SEVEN.contains(&planet) && lord != planet {
            out.push(["enemy", "neutral", "friend"][(vargas::natural(planet, lord) + 1) as usize]);
        }
        Ok(out)
    }

    // --- logic ----------------------------------------------------------------------------------
    fn values(&mut self, conds: &[Value]) -> R<Vec<Option<bool>>> {
        conds
            .iter()
            .map(|c| match self.eval(c) {
                Ok(b) => Ok(Some(b)),
                Err(E::NotComputable(_)) => Ok(None),
                Err(e) => Err(e),
            })
            .collect()
    }

    fn p_all(&mut self, a: &[Value]) -> R<bool> {
        let v = self.values(a)?;
        if v.contains(&Some(false)) {
            return Ok(false);
        }
        if v.contains(&None) {
            return nc("all");
        }
        Ok(true)
    }

    fn p_any(&mut self, a: &[Value]) -> R<bool> {
        let v = self.values(a)?;
        if v.contains(&Some(true)) {
            return Ok(true);
        }
        if v.contains(&None) {
            return nc("any");
        }
        Ok(false)
    }

    fn in_range(n: i64, a: &Map<String, Value>) -> R<bool> {
        let min = a.get("min").map_or(Ok(0), i_of)?;
        let max = a.get("max").map_or(Ok(99), i_of)?;
        Ok(min <= n && n <= max)
    }

    pub fn signs(&self, spec: &Value) -> R<Vec<usize>> {
        if let Some(s) = spec.as_str() {
            return sign_group(s);
        }
        list(spec)?
            .iter()
            .map(|v| {
                let n = s_of(v)?;
                SIGNS.iter().position(|x| *x == n).map_or_else(|| fail(format!("KeyError: {n}")), Ok)
            })
            .collect()
    }

    pub fn navamsa(&self, who: &str) -> R<usize> {
        let d = self.pos(who)?;
        Ok((d.sign * 9 + pyfloordiv(d.deg * 9.0, 30.0) as usize) % 12)
    }

    pub fn lon(&mut self, who: &str) -> R<f64> {
        if SUN_UPAGRAHAS.contains(&who) || TIME_UPAGRAHAS.contains(&who) {
            return self.upagraha(who);
        }
        let d = self.pos(who)?;
        Ok((d.sign * 30) as f64 + d.deg)
    }

    /// Resolve planet references: chara karaka roles, lord_N[_from_REF], {dispositor: X}, {navamsa_lord: X}.
    pub fn ref_(&mut self, v: &Value) -> R<Value> {
        if let Some(s) = v.as_str() {
            if KARAKAS.contains(&s) {
                return match self.jaimini()?.get(s) {
                    Some(Value::String(p)) => Ok(json!(p)),
                    _ => nc(format!("{s}: chara karaka tie")),
                };
            }
            if let Some((n, r)) = parse_ref(s, "lord_") {
                return Ok(json!(self.lord(n, r.unwrap_or("lagna"))?));
            }
            return Ok(v.clone());
        }
        if let Some(l) = v.as_array() {
            return Ok(Value::Array(l.iter().map(|x| self.ref_(x)).collect::<R<_>>()?));
        }
        if let Some(m) = v.as_object() {
            if m.len() == 1 {
                let (kind, x) = m.iter().next().unwrap();
                if kind == "dispositor" || kind == "navamsa_lord" {
                    let x = self.ref_(x)?;
                    let x = s_of(&x)?;
                    let s = if kind == "dispositor" { self.sign(x)? } else { self.navamsa(x)? };
                    return Ok(json!(SIGN_LORDS[s]));
                }
            }
        }
        Ok(v.clone())
    }

    fn related(&mut self, x: &str, y: &str, kinds: &[Value]) -> R<bool> {
        let own = |p: &str| (0..12).filter(|&i| SIGN_LORDS[i] == p).collect::<Vec<_>>();
        for k in kinds {
            let hit = match s_of(k)? {
                "conjunction" => self.sign(x)? == self.sign(y)?,
                "mutual_aspect" => {
                    let (sx, sy) = (self.sign(x)?, self.sign(y)?);
                    self.aspected_signs(x)?.contains(&sy) && self.aspected_signs(y)?.contains(&sx)
                }
                "exchange" => own(y).contains(&self.sign(x)?) && own(x).contains(&self.sign(y)?),
                o => return fail(format!("KeyError: {o}")),
            };
            if hit {
                return Ok(true);
            }
        }
        Ok(false)
    }

    fn relation(&mut self, x: &str, y: &str) -> R<&'static str> {
        if !SEVEN.contains(&x) {
            return fail(format!("KeyError: {x}"));
        }
        let n = vargas::natural(x, y) as i64;
        let t = if [2, 3, 4, 10, 11, 12].contains(&self.house(y, x)?) { 1 } else { -1 };
        Ok(["adhishatru", "shatru", "sama", "mitra", "adhimitra"][(n + t + 2) as usize])
    }

    fn strong(&self, p: &str) -> R<bool> {
        if p == "rahu" || p == "ketu" {
            return nc(format!("no shadbala minimum for {p}"));
        }
        if !SEVEN.contains(&p) {
            return fail(format!("strength is defined for planets, not {p:?}"));
        }
        self.chart
            .strong
            .as_ref()
            .and_then(|v| v.iter().find(|x| x.0 == p).and_then(|x| x.1))
            .map_or_else(|| nc(format!("shadbala of {p} not available")), Ok)
    }

    fn bind(cond: &Value, p: &str) -> Value {
        match cond {
            Value::Object(m) => Value::Object(m.iter().map(|(k, v)| (k.clone(), Self::bind(v, p))).collect()),
            Value::Array(l) => Value::Array(l.iter().map(|v| Self::bind(v, p)).collect()),
            Value::String(s) if s == "$p" => json!(p),
            v => v.clone(),
        }
    }

    fn count_planets(&mut self, spec: &Value, mut f: impl FnMut(&mut Self, &str) -> R<bool>) -> R<i64> {
        let mut n = 0;
        for p in self.planets(spec)? {
            if f(self, &p)? {
                n += 1;
            }
        }
        Ok(n)
    }

    /// Evaluate one condition {primitive: argument}.
    pub fn eval(&mut self, cond: &Value) -> R<bool> {
        let m = cond
            .as_object()
            .filter(|m| m.len() == 1)
            .map_or_else(|| fail(format!("ValueError: not a condition: {cond}")), Ok)?;
        let (name, arg) = m.iter().next().unwrap();
        let name = name.as_str();
        let arg = match arg {
            Value::Object(o) if !["all", "any", "not"].contains(&name) => {
                let mut r = Map::new();
                for (k, v) in o {
                    r.insert(k.clone(), if NOT_REFS.contains(&k.as_str()) { v.clone() } else { self.ref_(v)? });
                }
                Value::Object(r)
            }
            v => v.clone(),
        };
        let empty = Map::new();
        let a = arg.as_object().unwrap_or(&empty);
        let st = |k: &str| get(a, k).and_then(s_of).map(String::from);
        match name {
            "all" => self.p_all(list(&arg)?),
            "any" => self.p_any(list(&arg)?),
            "not" => Ok(!self.eval(&arg)?),
            "dignity" => {
                let d = self.dignities(&st("planet")?, None)?;
                self.any_in(&d, get(a, "in")?)
            }
            "house_of" => {
                let h = self.house(&st("planet")?, &st("from")?)?;
                Ok(self.houses(get(a, "in")?)?.contains(&h))
            }
            "count" => {
                let (hs, from) = (self.houses(get(a, "in")?)?, st("from")?);
                let ex = match a.get("exclude") {
                    Some(v) => self.planets(v)?,
                    None => vec![],
                };
                let n = self.count_planets(get(a, "planets")?, |e, p| {
                    Ok(!ex.iter().any(|x| x == p) && hs.contains(&e.house(p, &from)?))
                })?;
                Self::in_range(n, a)
            }
            "same_sign" => {
                let mut s = vec![];
                for p in list(get(a, "planets")?)? {
                    s.push(self.sign(s_of(p)?)?);
                }
                s.sort();
                s.dedup();
                Ok(s.len() == 1)
            }
            "lord_in" => {
                let r = match a.get("from") {
                    Some(v) => s_of(v)?.to_string(),
                    None => "lagna".into(),
                };
                let l = self.lord(i_of(get(a, "lord_of")?)?, &r)?;
                let h = self.house(l, &r)?;
                Ok(self.houses(get(a, "in")?)?.contains(&h))
            }
            "same_lord" => {
                let (mut x, mut y) = (vec![], vec![]);
                for h in self.houses(get(a, "houses_a")?)? {
                    x.push(self.lord(h, "lagna")?);
                }
                for h in self.houses(get(a, "houses_b")?)? {
                    y.push(self.lord(h, "lagna")?);
                }
                Ok(x.iter().any(|l| y.contains(l)))
            }
            "association" => {
                let kinds = list(get(a, "kinds")?)?;
                for i in list(get(a, "a")?)? {
                    for j in list(get(a, "b")?)? {
                        let (li, lj) = (self.lord(i_of(i)?, "lagna")?, self.lord(i_of(j)?, "lagna")?);
                        if li != lj && self.related(li, lj, kinds)? {
                            return Ok(true);
                        }
                    }
                }
                Ok(false)
            }
            "exchange" => {
                for i in list(get(a, "a")?)? {
                    for j in list(get(a, "b")?)? {
                        let (i, j) = (i_of(i)?, i_of(j)?);
                        if i == j {
                            continue;
                        }
                        let (li, lj) = (self.lord(i, "lagna")?, self.lord(j, "lagna")?);
                        if li != lj && self.house(li, "lagna")? == j && self.house(lj, "lagna")? == i {
                            return Ok(true);
                        }
                    }
                }
                Ok(false)
            }
            "sign_count" => {
                let ss = self.signs(get(a, "signs")?)?;
                let n = self.count_planets(get(a, "planets")?, |e, p| Ok(ss.contains(&e.sign(p)?)))?;
                Self::in_range(n, a)
            }
            "distinct_signs" => {
                let mut s = vec![];
                for p in self.planets(get(a, "planets")?)? {
                    s.push(self.sign(&p)?);
                }
                s.sort();
                s.dedup();
                Self::in_range(s.len() as i64, a)
            }
            "dignity_count" => {
                let want = get(a, "in")?.clone();
                let n = self.count_planets(get(a, "planets")?, |e, p| {
                    let d = e.dignities(p, None)?;
                    e.any_in(&d, &want)
                })?;
                Self::in_range(n, a)
            }
            "vargottama" => {
                let p = st("point")?;
                Ok(self.navamsa(&p)? == self.sign(&p)?)
            }
            "aspect_count" => self.aspect_count(a, "planets"),
            "aspected_by" => self.aspect_count(a, "by"),
            "distinct_planets" => {
                let l = list(get(a, "planets")?)?;
                Ok(l.iter().enumerate().all(|(i, x)| !l[..i].contains(x)))
            }
            "joined" => {
                let p = st("point")?;
                let s = self.sign(&p)?;
                let n = self.count_planets(get(a, "with")?, |e, q| Ok(q != p && e.sign(q)? == s))?;
                Self::in_range(n, a)
            }
            "owns" => {
                let r = match a.get("from") {
                    Some(v) => s_of(v)?.to_string(),
                    None => "lagna".into(),
                };
                let pl = st("planet")?;
                for h in self.houses(get(a, "houses")?)? {
                    if self.lord(h, &r)? == pl {
                        return Ok(true);
                    }
                }
                Ok(false)
            }
            "in_set" => {
                let p = st("point")?;
                Ok(self.planets(get(a, "set")?)?.contains(&p))
            }
            "n_of" => {
                let v = self.values(list(get(a, "conditions")?)?)?;
                let t = v.iter().filter(|x| **x == Some(true)).count() as i64;
                let u = v.iter().filter(|x| x.is_none()).count() as i64;
                let outcomes: Vec<bool> = (t..=t + u).map(|k| Self::in_range(k, a)).collect::<R<_>>()?;
                if outcomes.iter().any(|&o| o != outcomes[0]) {
                    return nc("n_of");
                }
                Ok(outcomes[0])
            }
            "any_planet" => {
                let w = get(a, "where")?;
                let conds: Vec<Value> = self.planets(get(a, "planets")?)?.iter().map(|p| Self::bind(w, p)).collect();
                self.p_any(&conds)
            }
            "all_planets" => {
                let (i, t) = (get(a, "if")?, get(a, "then")?);
                let conds: Vec<Value> = self
                    .planets(get(a, "planets")?)?
                    .iter()
                    .map(|p| json!({"any": [{"not": Self::bind(i, p)}, Self::bind(t, p)]}))
                    .collect();
                self.p_all(&conds)
            }
            "navamsa_in" => {
                let n = self.navamsa(&st("point")?)?;
                if let Some(h) = a.get("houses") {
                    let k = ((n + 12 - self.navamsa("lagna")?) % 12 + 1) as i64;
                    return Ok(self.houses(h)?.contains(&k));
                }
                Ok(self.signs(get(a, "signs")?)?.contains(&n))
            }
            "navamsa_dignity" => {
                let p = st("planet")?;
                let n = self.navamsa(&p)?;
                let d = self.dignities(&p, Some(n))?;
                self.any_in(&d, get(a, "in")?)
            }
            "moon_phase" => {
                let e = pymod(self.lon("moon")? - self.lon("sun")?, 360.0);
                for x in list(get(a, "in")?)? {
                    let hit = match s_of(x)? {
                        "waxing" => e < 180.0,
                        "waning" => e >= 180.0,
                        "full" => (168.0..192.0).contains(&e),
                        "new" => e >= 348.0 || e < 12.0,
                        o => return fail(format!("KeyError: {o}")),
                    };
                    if hit {
                        return Ok(true);
                    }
                }
                Ok(false)
            }
            "day_birth" => {
                // shortcut: without sun_above_horizon, the Sun 180-360 deg past the lagna is "day"
                let up = match self.chart.sun_above_horizon {
                    Some(u) => u,
                    None => pymod(self.lon("sun")? - self.lon("lagna")?, 360.0) >= 180.0,
                };
                Ok(Value::Bool(up) == arg)
            }
            "native_sex" => Ok(self.chart.sex.as_ref().map_or(Value::Null, |s| json!(s)) == arg),
            "compound_relation" => {
                let r = self.relation(&st("from")?, &st("to")?)?;
                Ok(list(get(a, "in")?)?.iter().any(|x| x.as_str() == Some(r)))
            }
            "degree_in_sign" => {
                let d = pymod(self.lon(&st("point")?)?, 30.0);
                let min = a.get("min").map_or(Some(0.0), |v| v.as_f64()).ok_or(E::Fail("min".into()))?;
                let max = a.get("max").map_or(Some(30.0), |v| v.as_f64()).ok_or(E::Fail("max".into()))?;
                Ok(min <= d && d < max)
            }
            "hemmed_by_nodes" => {
                let by_sign = a.get("by").and_then(|v| v.as_str()) == Some("sign");
                let pos = |e: &mut Self, w: &str| -> R<f64> {
                    if by_sign {
                        Ok((e.sign(w)? * 30) as f64)
                    } else {
                        e.lon(w)
                    }
                };
                let (r, k) = (pos(self, "rahu")?, pos(self, "ketu")?);
                let mut ps = vec![];
                for p in self.planets(get(a, "planets")?)? {
                    ps.push(pos(self, &p)?);
                }
                Ok([(r, k), (k, r)].iter().any(|&(s, e)| ps.iter().all(|x| pymod(x - s, 360.0) <= pymod(e - s, 360.0))))
            }
            "navamsa_count" => {
                let f = st("from")?;
                let r = if f == "karakamsa" {
                    self.jaimini()?.get("karakamsa").and_then(|v| v.as_u64()).unwrap() as usize
                } else {
                    self.navamsa(&f)?
                };
                let hs = self.houses(get(a, "in")?)?;
                let n = self.count_planets(get(a, "planets")?, |e, p| {
                    Ok(hs.contains(&(((e.navamsa(p)? + 12 - r) % 12 + 1) as i64)))
                })?;
                Self::in_range(n, a)
            }
            "rasi_aspect_count" => {
                let t = st("target")?;
                let ts = self.sign(&t)?;
                let n = self.count_planets(get(a, "planets")?, |e, p| {
                    Ok(p != t && jaimini::rasi_aspects(e.sign(p)?).contains(&ts))
                })?;
                Self::in_range(n, a)
            }
            "near_meridian" => {
                let m =
                    self.chart.minutes_from_meridian.map_or_else(|| nc("near_meridian needs the birth moment"), Ok)?;
                Ok(m <= get(a, "minutes")?.as_f64().ok_or(E::Fail("minutes".into()))?)
            }
            "strong" => self.strong(&st("point")?),
            "weak" => Ok(!self.strong(&st("point")?)?), // ASSUMPTION: weak = below the 27.32-33 minimum
            "retrograde" => {
                let p = st("point")?;
                if p == "rahu" || p == "ketu" {
                    return fail("retrograde is defined for the seven planets");
                }
                if p == "sun" || p == "moon" {
                    return Ok(false);
                }
                let v =
                    self.chart.planets.iter().find(|x| x.0 == p).map_or_else(|| fail(format!("KeyError: {p}")), Ok)?.2;
                v.map_or_else(|| nc(format!("speed of {p} not available")), |v| Ok(v < 0.0))
            }
            "combust" => {
                // Surya Siddhanta 9.6-9 orbs (crate::combust); Mercury's and Venus's depend on retrograde motion
                let p = st("point")?;
                let speed =
                    self.chart.planets.iter().find(|x| x.0 == p).map_or_else(|| fail(format!("KeyError: {p}")), Ok)?.2;
                let retro = match (p.as_str(), speed) {
                    ("mercury" | "venus", None) => return nc(format!("speed of {p} not available")),
                    (_, v) => v.is_some_and(|v| v < 0.0),
                };
                Ok(combust(&p, self.lon(&p)?, self.lon("sun")?, retro))
            }
            _ => fail(format!("unknown primitive: {name}")),
        }
    }

    fn any_in(&self, have: &[&str], want: &Value) -> R<bool> {
        Ok(list(want)?.iter().any(|w| w.as_str().is_some_and(|w| have.contains(&w))))
    }

    fn aspect_count(&mut self, a: &Map<String, Value>, key: &str) -> R<bool> {
        let t = s_of(get(a, "target")?)?.to_string();
        let ts = self.sign(&t)?;
        let n = self.count_planets(get(a, key)?, |e, p| Ok(p != t && e.aspected_signs(p)?.contains(&ts)))?;
        Self::in_range(n, a)
    }
}

/// A rules-engine chart with every optional input filled (speeds, shadbala `strong`, day birth, special
/// lagnas, time-based upagrahas, minutes from the solar meridian). CRC sunrise throughout. The default is Lahiri with
/// the mean node; `aya` and `true_node` give the chart's own settings (houses stay whole sign: the rules count signs).
pub fn birth_chart(jd: f64, lat: f64, lon: f64, aya: Ayanamsa, true_node: bool) -> Result<RChart, String> {
    let c = shadbala::chart_with(jd, lat, lon, "surya_siddhanta", aya, true_node)?;
    let pos = |x: f64| Pos { sign: pyfloordiv(pymod(x, 360.0), 30.0) as usize, deg: pymod(x, 30.0) };
    let st = shadbala::shadbala(&c, &shadbala::Options::default());
    let (sl, _) = jaimini::special_lagnas(jd, lat, lon, aya, "crc")?; // [bhava, hora, ghatika]
    let up = upagraha::time_based(jd, lat, lon, "crc", aya)?;
    let _g = swe_lock();
    // only the speed is read here: KP's shift from Lahiri changes it by under 1e-8 deg/day
    sid_shift_locked(jd, aya);
    let mut planets = vec![];
    for (i, p) in PLANETS.iter().enumerate() {
        let speed =
            if i < 7 { Some(calc(jd, PLANET_IDS[i], SEFLG_SWIEPH | SEFLG_SIDEREAL | SEFLG_SPEED)?[3]) } else { None };
        planets.push((*p, pos(c.lon[i]), speed));
    }
    let mut near = f64::INFINITY; // first two upper and lower transits after jd - 1 bracket the birth
    for kind in [4, 8] {
        // SE_CALC_MTRANSIT, SE_CALC_ITRANSIT
        let t = panchang::rise_trans_raw(jd - 1.0, kind, lat, lon, 0.0, 0.0)?;
        for x in [t, panchang::rise_trans_raw(t + 0.1, kind, lat, lon, 0.0, 0.0)?] {
            near = near.min((x - jd).abs());
        }
    }
    Ok(RChart {
        lagna: Some(pos(c.asc)),
        planets,
        sex: None,
        sun_above_horizon: Some(jd < c.sunset),
        strong: Some(SEVEN.iter().enumerate().map(|(i, p)| (*p, st[i].strong)).collect()),
        special_lagnas: vec![("hora_lagna", pos(sl[1])), ("ghatika_lagna", pos(sl[2])), ("bhava_lagna", pos(sl[0]))],
        minutes_from_meridian: Some(near * 1440.0),
        upagrahas: TIME_UPAGRAHAS.iter().zip(up).map(|(k, v)| (*k, v)).collect(),
        karaka_scheme: None,
        upapada_rule: None,
    })
}

/// Dasha-lord binding (content/phal/README.md): every string `maha_lord` / `antar_lord` in a condition, lists
/// included, replaced by the running lords; the result is an ordinary condition for the natal chart.
pub fn bind_lords(cond: &Value, maha: &str, antar: &str) -> Value {
    match cond {
        Value::Object(m) => Value::Object(m.iter().map(|(k, v)| (k.clone(), bind_lords(v, maha, antar))).collect()),
        Value::Array(l) => Value::Array(l.iter().map(|v| bind_lords(v, maha, antar)).collect()),
        Value::String(s) if s == "maha_lord" => json!(maha),
        Value::String(s) if s == "antar_lord" => json!(antar),
        v => v.clone(),
    }
}

/// Ids of the rules that fire (rules_engine.find_yogas), and the rules skipped as NotComputable (id, reason).
/// A rule with `needs` is not evaluated; yields_to (BJ 12.10/12.12) drops a rule when one it yields to fires.
pub fn find_yogas(chart: &RChart, yogas: &[Value]) -> Result<(Vec<String>, Vec<(String, String)>), String> {
    let mut e = Engine::new(chart);
    let (mut hits, mut skipped) = (vec![], vec![]);
    for y in yogas {
        if y.get("needs").is_some() {
            continue;
        }
        let id = y["id"].as_str().unwrap_or_default().to_string();
        match e.eval(&y["condition"]) {
            Ok(true) => hits.push(y),
            Ok(false) => {}
            Err(E::NotComputable(why)) => skipped.push((id, why)),
            Err(E::Fail(m)) => return Err(format!("{id}: {m}")),
        }
    }
    let ids: Vec<&str> = hits.iter().filter_map(|y| y["id"].as_str()).collect();
    let fired = hits
        .iter()
        .filter(|y| {
            !y.get("yields_to")
                .and_then(|v| v.as_array())
                .is_some_and(|l| l.iter().any(|x| x.as_str().is_some_and(|x| ids.contains(&x))))
        })
        .filter_map(|y| y["id"].as_str().map(String::from))
        .collect();
    Ok((fired, skipped))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn chart(mercury_speed: Option<f64>) -> RChart {
        let p = |sign, deg| Pos { sign, deg };
        RChart {
            lagna: Some(p(0, 5.0)),
            planets: vec![
                ("sun", p(0, 10.0), Some(1.0)),
                ("mercury", p(0, 23.0), mercury_speed),
                ("mars", p(1, 0.0), Some(0.5)),
                ("rahu", p(0, 11.0), None),
            ],
            ..Default::default()
        }
    }

    #[test]
    fn combust_primitive() {
        let c = chart(Some(1.2));
        let mut e = Engine::new(&c);
        // Mercury 13 deg from the Sun: within 14 (direct), not within 12 (retrograde); Mars 20 deg: outside 17
        assert_eq!(e.eval(&json!({"combust": {"point": "mercury"}})), Ok(true));
        assert_eq!(e.eval(&json!({"combust": {"point": "mars"}})), Ok(false));
        assert_eq!(e.eval(&json!({"combust": {"point": "rahu"}})), Ok(false));
        // lord_1 of an Aries lagna is Mars
        assert_eq!(e.eval(&json!({"not": {"combust": {"point": "lord_1"}}})), Ok(true));
        let r = chart(Some(-0.5));
        assert_eq!(Engine::new(&r).eval(&json!({"combust": {"point": "mercury"}})), Ok(false));
        let u = chart(None);
        assert!(matches!(Engine::new(&u).eval(&json!({"combust": {"point": "mercury"}})), Err(E::NotComputable(_))));
    }

    #[test]
    fn dasha_lords_bind_everywhere() {
        let c = json!({"all": [{"house_of": {"planet": "maha_lord", "from": "antar_lord", "in": [1]}},
            {"joined": {"point": "maha_lord", "with": ["antar_lord", "moon"]}}]});
        assert_eq!(
            bind_lords(&c, "sun", "mars"),
            json!({"all": [{"house_of": {"planet": "sun", "from": "mars", "in": [1]}},
            {"joined": {"point": "sun", "with": ["mars", "moon"]}}]})
        );
    }
}
