"""Atlas + historical time zones: birth place + local clock time -> lat, lon, UT.

Places: GeoNames cities500 (CC-BY 4.0) in a local SQLite index, see data/geo/SOURCES.md.
Zones:  IANA tzdb via zoneinfo with the pinned `tzdata` package (same data on Windows and Mac).
India:  IANA has one zone for all of India, so data/geo/tz_overrides_south_asia.yaml adds the
        regional/civil times it leaves out (Bombay Time, Calcutta Time, pre-1906 local time),
        each with its sources.

Nothing here ever picks silently between two readings of a clock time: folds, gaps and
regional-time conflicts come back as `alternatives` plus `warnings`.

Build the index:  python3 -m pip install -r tools/requirements.txt, then python3 tools/atlas.py build
"""
import math
import os
import re
import sqlite3
import sys
import unicodedata
from datetime import date, datetime, timedelta, timezone
from importlib.metadata import version as _pkg_version
from zoneinfo import ZoneInfo, reset_tzpath

from ephe import swe
import yaml

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
GEO = os.path.join(ROOT, "data", "geo")
RAW = os.path.join(GEO, "raw", "geonames_20261205")
RAW_ALT = os.path.join(GEO, "raw", "geonames_alt_20261207")  # alternatenames/<CC>.zip, language-tagged
DB_FULL = os.path.join(GEO, "places.sqlite")
DB_SHIP = os.path.join(GEO, "places_ship.sqlite")
OVERRIDES = os.path.join(GEO, "tz_overrides_south_asia.yaml")

TZDATA_VERSION = _pkg_version("tzdata")  # pinned in SOURCES.md
reset_tzpath([])  # ignore the OS zoneinfo so Mac and Windows both read the pinned tzdata package

# Shipping profile keeps every place in these countries, the rest of the world down to this population.
SHIP_FULL_COUNTRIES = {"IN", "PK", "BD", "LK", "NP", "BT", "MM", "MV", "AF"}
SHIP_MIN_POP = 15000


def norm(s):
    """Case- and diacritic-insensitive key: 'Bénarès' -> 'benares'. Spacing marks (Devanagari vowel signs) stay."""
    s = unicodedata.normalize("NFKD", s.casefold())
    s = "".join(c if c.isalnum() or unicodedata.category(c)[0] == "M" else " "
                for c in s if not unicodedata.combining(c))
    return " ".join(s.split())


# ---------------------------------------------------------------- index build

def build(ship=False):
    """Build data/geo/places.sqlite (all of cities500) or the smaller shipping profile."""
    path = DB_SHIP if ship else DB_FULL
    if os.path.exists(path):
        os.remove(path)
    admin1, admin2, admin1_gid = {}, {}, {}
    with open(os.path.join(RAW, "admin1CodesASCII.txt"), encoding="utf-8") as f:
        for line in f:
            code, name, _, gid = line.rstrip("\n").split("\t")
            admin1[code], admin1_gid[code] = name, int(gid)
    hindi = hindi_names()
    with open(os.path.join(RAW, "admin2Codes.txt"), encoding="utf-8") as f:
        for line in f:
            code, name, *_ = line.rstrip("\n").split("\t")
            admin2[code] = name
    db = sqlite3.connect(path)
    db.executescript("""
        CREATE TABLE place(id INTEGER PRIMARY KEY, name TEXT, admin1 TEXT, admin2 TEXT, country TEXT,
                           lat REAL, lon REAL, elevation INTEGER, population INTEGER, tz TEXT,
                           name_hi TEXT, admin1_hi TEXT);
        CREATE TABLE name(key TEXT, id INTEGER, label TEXT);
    """)
    places, names = [], []
    with open(os.path.join(RAW, "cities500.txt"), encoding="utf-8") as f:
        for line in f:
            r = line.rstrip("\n").split("\t")
            gid, name, ascii_, alts, lat, lon, fclass = r[0], r[1], r[2], r[3], r[4], r[5], r[6]
            cc, a1, a2, pop, elev, dem, tz = r[8], r[10], r[11], int(r[14] or 0), r[15], r[16], r[17]
            if fclass != "P":
                continue
            if ship and cc not in SHIP_FULL_COUNTRIES and pop < SHIP_MIN_POP:
                continue
            elevation = int(elev) if elev else (int(dem) if dem and dem != "-9999" else None)
            hi = pick_hindi(hindi.get(int(gid)), ascii_)
            a1_hi = pick_hindi(hindi.get(admin1_gid.get(f"{cc}.{a1}")), admin1.get(f"{cc}.{a1}", ""))
            places.append((int(gid), name, admin1.get(f"{cc}.{a1}"), admin2.get(f"{cc}.{a1}.{a2}"), cc,
                           float(lat), float(lon), elevation, pop, tz, hi, a1_hi))
            labels = {name, ascii_, *alts.split(","), *(n for _, n in hindi.get(int(gid), []))} - {""}
            if ship:  # shortcut: ship profile keeps Latin and Devanagari (the UI languages); add scripts with new UI languages
                labels = {n for n in labels if all(ord(c) < 0x250 or 0x900 <= ord(c) <= 0x97F or c in "\u200c\u200d" for c in n)}
            keys = {}
            for n in labels:
                k = norm(n)
                if k and not (len(k) <= 3 and n.isupper() and n not in (name, ascii_)):  # drop IATA codes like BOM
                    keys.setdefault(k, n)
            names += [(k, int(gid), n) for k, n in keys.items()]
    db.executemany("INSERT INTO place VALUES (?,?,?,?,?,?,?,?,?,?,?,?)", places)
    db.executemany("INSERT INTO name VALUES (?,?,?)", names)
    db.executescript("CREATE INDEX name_key ON name(key); VACUUM;")
    db.commit()
    db.close()
    return path, len(places), len(names)


def hindi_names():
    """geonameid -> [(not preferred, Hindi name)] from the language-tagged GeoNames alternate names (South Asia files
    in RAW_ALT), file order, Devanagari only, historic and colloquial names left out."""
    out = {}
    for f in sorted(os.listdir(RAW_ALT)):
        if not (len(f) == 6 and f.endswith(".txt")):
            continue
        with open(os.path.join(RAW_ALT, f), encoding="utf-8") as fh:
            for line in fh:
                r = line.rstrip("\n").split("\t")
                if r[2] == "hi" and r[6] != "1" and r[7] != "1" and all(0x900 <= ord(c) <= 0x97F or c in " -.'" for c in r[3]):
                    out.setdefault(int(r[1]), []).append((r[4] != "1", r[3]))
    return out


def pick_hindi(names, latin):
    """The Hindi name to show: preferred first, then one whose reading starts like the Latin name (मुम्बई, not the old
    बम्बई, for Mumbai), then file order."""
    if not names:
        return None
    k = norm(latin)[:1]
    return min(names, key=lambda x: (x[0], not deva_latin(x[1])[:1] or deva_latin(x[1])[0][:1] != k))[1]


# ---------------------------------------------------------------- search

_CONS = dict(zip("कखगघङचछजझञटठडढणतथदधनपफबभमयरलवशषसहळ",
                 "k kh g gh n ch chh j jh n t th d dh n t th d dh n p ph b bh m y r l v sh sh s h l".split()))
_NUKTA = {"क": "q", "ख": "kh", "ग": "g", "ज": "z", "ड": "r", "ढ": "rh", "फ": "f"}
_VOWEL = dict(zip("अआइईउऊऋएऐओऔऑ", "a a i i u u ri e ai o au o".split()))
_SIGN = dict(zip("ािीुूृेैोौॉॅ", "a i i u u ri e ai o au o e".split()))


def deva_latin(s):
    """Devanagari -> Latin search keys, so जयपुर finds Jaipur when the atlas has no Devanagari name for a place.
    Two readings: the inherent a dropped at word ends, and also between VC_CV (Hindi schwa deletion, right to left).
    shortcut: a rough Hunterian-style reading for search only (about 80% of GeoNames Hindi names find their place
    first); a real transliterator if users report misses."""
    syl = []  # [consonant, vowel, inherent a?]
    s = unicodedata.normalize("NFC", s)
    i = 0
    while i < len(s):
        c, n = s[i], s[i + 1:i + 2]
        if c in _CONS:
            base = _CONS[c]
            if n == "\u093c":
                base, i = _NUKTA.get(c, base), i + 1
                n = s[i + 1:i + 2]
            if n == "\u094d":
                syl.append([base, "", False]); i += 1
            elif n in _SIGN and n:
                syl.append([base, _SIGN[n], False]); i += 1
            else:
                syl.append([base, "a", True])
        elif c in _VOWEL:
            syl.append(["", _VOWEL[c], False])
        elif c in "\u0902\u0901":  # anusvara, candrabindu: m before a labial, else n
            syl.append(["\u0902", "", False])
        elif c not in "\u093c\u094d":
            syl.append([c, "", False])
        i += 1
    for j, x in enumerate(syl):
        if x[0] == "\u0902":
            x[0] = "m" if j + 1 < len(syl) and syl[j + 1][0][:1] in ("p", "b", "m") else "n"
    letter = lambda j: j < len(syl) and (syl[j][0].isalpha() or syl[j][1] != "")
    out = []
    for medial in (False, True):
        vs = [v for _, v, _ in syl]
        for j in range(len(syl) - 1, 0, -1):
            if not syl[j][2]:
                continue
            if not letter(j + 1):
                vs[j] = ""
            elif medial and vs[j - 1] and syl[j + 1][0] and vs[j + 1]:
                vs[j] = ""
        out.append(norm("".join(c + vs[j] for j, (c, _, _) in enumerate(syl))))
    return [k for k in dict.fromkeys(out) if k]


def search_keys(query):
    """norm(query), plus Latin readings when it has Devanagari."""
    keys = [norm(query)] + (deva_latin(query) if any(0x900 <= ord(c) <= 0x97F for c in query) else [])
    return [k for k in dict.fromkeys(keys) if k]


_db = None


def _conn():
    global _db
    if _db is None:
        path = DB_FULL if os.path.exists(DB_FULL) else DB_SHIP
        _db = sqlite3.connect(f"file:{path}?mode=ro", uri=True, check_same_thread=False)
        _db.row_factory = sqlite3.Row
    return _db


_COLS = "p.id, p.name, p.admin1, p.admin2, p.country, p.lat, p.lon, p.elevation, p.population, p.tz, p.name_hi, p.admin1_hi"


def search(query, country=None, limit=10):
    """Prefix search over names and alternate names, biggest places first.
    Each hit says which name matched (e.g. 'Bombay' for Mumbai)."""
    keys = search_keys(query)
    if not keys:
        return []
    sql = (f"SELECT {_COLS}, min(length(n.label)) AS _len, n.label AS matched FROM name n JOIN place p ON p.id = n.id "
           "WHERE (" + " OR ".join(["n.key >= ? AND n.key < ?"] * len(keys)) + ")" + (" AND p.country = ?" if country else "") +
           " GROUP BY p.id ORDER BY p.population DESC, length(p.name) LIMIT ?")
    args = [x for k in keys for x in (k, k + "\U0010ffff")] + ([country.upper()] if country else []) + [limit]
    return [{k: r[k] for k in r.keys() if k != "_len"} for r in _conn().execute(sql, args)]


def resolve(place_id):
    r = _conn().execute(f"SELECT {_COLS} FROM place p WHERE p.id = ?", (place_id,)).fetchone()
    if r is None:
        raise KeyError(f"no place {place_id}")
    return dict(r)


# ---------------------------------------------------------------- override rules

_rules = None


def rules():
    global _rules
    if _rules is None:
        with open(OVERRIDES, encoding="utf-8") as f:
            _rules = yaml.safe_load(f)["rules"]
    return _rules


def _km(lat1, lon1, lat2, lon2):
    p1, p2, dl = math.radians(lat1), math.radians(lat2), math.radians(lon2 - lon1)
    return 6371 * math.acos(min(1, math.sin(p1) * math.sin(p2) + math.cos(p1) * math.cos(p2) * math.cos(dl)))


def _in_region(place, reg):
    if "countries" in reg and place.get("country") not in reg["countries"]:
        return False
    if "admin1" in reg and place.get("admin1") not in reg["admin1"]:
        return False
    if place.get("admin1") in reg.get("exclude_admin1", ()):
        return False
    if "center" in reg and _km(place["lat"], place["lon"], *reg["center"]) > reg["radius_km"]:
        return False
    return True


def _as_dt(v):
    return datetime.combine(v, datetime.min.time()) if isinstance(v, date) and not isinstance(v, datetime) else v


def matching_rules(place, local_dt):
    """Override rules whose region holds the place and whose [from, to) holds the local clock time."""
    return [r for r in rules() if _in_region(place, r["region"])
            and (r.get("from") is None or local_dt >= _as_dt(r["from"]))
            and (r.get("to") is None or local_dt < _as_dt(r["to"]))]


def _near_boundary(place, local_dt, hours=3):
    """Rule boundaries (clock changes) within a few hours: the exact switch hour is rarely recorded."""
    return [(_as_dt(r[k]), r) for r in rules() if _in_region(place, r["region"])
            for k in ("from", "to") if r.get(k) and abs(_as_dt(r[k]) - local_dt) <= timedelta(hours=hours)]


# ---------------------------------------------------------------- local <-> UT

def lmt_offset(lon):
    """Local mean time of a longitude (east positive), to the second."""
    return timedelta(seconds=round(lon * 240))


def _parse_offset(v, place):
    if isinstance(v, timedelta):
        return v
    if isinstance(v, (int, float)):
        return timedelta(hours=v)
    if v == "LMT":
        return lmt_offset(place["lon"])
    m = re.fullmatch(r"([+-])(\d\d):(\d\d)(?::(\d\d))?", v)
    if not m:
        raise ValueError(f"bad offset {v!r}")
    td = timedelta(hours=int(m[2]), minutes=int(m[3]), seconds=int(m[4] or 0))
    return -td if m[1] == "-" else td


def fmt_offset(td):
    s = int(td.total_seconds())
    sign, s = ("-" if s < 0 else "+"), abs(s)
    h, m, sec = s // 3600, s % 3600 // 60, s % 60
    return f"{sign}{h:02d}:{m:02d}" + (f":{sec:02d}" if sec else "")


def jd_from_utc(u):
    return swe.julday(u.year, u.month, u.day, u.hour + u.minute / 60 + (u.second + u.microsecond / 1e6) / 3600)


def _cand(local_dt, offset, zone_name, source_rule):
    utc = local_dt - offset
    return {"jd_ut": jd_from_utc(utc), "utc_datetime": utc.replace(tzinfo=timezone.utc),
            "offset": offset, "zone_name": zone_name, "source_rule": source_rule}


def _place(place):
    return resolve(place) if isinstance(place, int) else place


def _iana_candidates(local_dt, place):
    """IANA reading(s) of a wall-clock time: one, or two at a DST fold/gap. Returns (cands, status)."""
    z = ZoneInfo(place["tz"])
    cands, status = [], "ok"
    seen = {}
    for fold in (0, 1):
        a = local_dt.replace(tzinfo=z, fold=fold)
        off, abbr = a.utcoffset(), a.tzname()
        if off in seen:
            continue
        seen[off] = True
        if abbr == "LMT":  # IANA's LMT is its reference city's; the birth place's own LMT is what clocks there showed
            cands.append(_cand(local_dt, lmt_offset(place["lon"]), "LMT (place longitude)", "iana:LMT->place"))
            cands.append(_cand(local_dt, off, f"{place['tz']} LMT of zone city", f"iana:{place['tz']}"))
            status = "lmt"
        else:
            cands.append(_cand(local_dt, off, f"{place['tz']} ({abbr})", f"iana:{place['tz']}"))
    if len(seen) == 2:
        # only the zone's own offsets: the place-LMT reading never round-trips and made LMT folds look like gaps
        back = [(local_dt - o).replace(tzinfo=timezone.utc).astimezone(z).replace(tzinfo=None) == local_dt for o in seen]
        status = "ambiguous" if all(back) else "nonexistent"
    return cands, status


def to_ut(local_datetime, place, override=None):
    """Wall-clock birth time at a place -> UT.

    place: id from search(), or a dict with lat, lon, tz (and country for override rules).
    override: hours (5.5), a timedelta, "+04:51", "LMT" (from the place's longitude),
              or an override rule id from the yaml (e.g. "bombay_time").
    Returns {jd_ut, utc_datetime, offset, zone_name, source_rule, warnings, alternatives, status}.
    status is 'ambiguous' or 'nonexistent' at a DST fold/gap: jd_ut is then None and the
    two readings are in alternatives; call again with override=<chosen offset>.
    """
    place = _place(place)
    local_dt = local_datetime.replace(tzinfo=None)
    if override is not None:
        rule = next((r for r in rules() if r["id"] == override), None) if isinstance(override, str) else None
        if rule:
            c = _cand(local_dt, _parse_offset(rule["offset"], place), rule["zone_name"], f"override:{rule['id']}")
        else:
            off = _parse_offset(override, place)
            c = _cand(local_dt, off, "LMT (place longitude)" if override == "LMT" else f"UTC{fmt_offset(off)}",
                      "manual:LMT" if override == "LMT" else "manual:offset")
        warnings = [] if not rule or rule in matching_rules(place, local_dt) else \
            [f"Rule {rule['id']} does not normally apply to this place/date; used because requested."]
        return {**c, "warnings": warnings, "alternatives": [], "status": "manual"}

    cands, status = _iana_candidates(local_dt, place)
    warnings = []
    matched = matching_rules(place, local_dt)
    defaults = [r for r in matched if r.get("default")]
    near = _near_boundary(place, local_dt)
    # readings from rules that start/end within hours of this time, e.g. Calcutta Time just before Bengal Time
    near_cands = [_cand(local_dt, _parse_offset(r["offset"], place), r["zone_name"], f"override:{r['id']}")
                  for _, r in near if r not in matched]
    if status in ("ambiguous", "nonexistent") and not defaults:
        what = ("occurs twice (clocks were set back)" if status == "ambiguous"
                else "never occurred on the clock (clocks were set forward)")
        warnings.append(f"{local_dt:%Y-%m-%d %H:%M} {what} in {place['tz']}; choose one of the alternatives.")
        return {"jd_ut": None, "utc_datetime": None, "offset": None, "zone_name": place["tz"],
                "source_rule": f"iana:{place['tz']}", "warnings": warnings + [r["warning"] for r in matched],
                "alternatives": cands + [c for c in near_cands if c["offset"] not in {x["offset"] for x in cands}],
                "status": status}
    if status == "lmt":
        warnings.append("Before standard time here: using local mean time of the place's longitude; "
                        "the alternative is the IANA zone city's LMT.")

    primary, alts = cands[0], cands[1:]
    for r in matched:
        c = _cand(local_dt, _parse_offset(r["offset"], place), r["zone_name"], f"override:{r['id']}")
        if r.get("default"):  # later (more specific) default rules win
            alts.insert(0, primary)
            primary = c
        else:
            alts.append(c)
        warnings.append(r["warning"])
    alts += near_cands
    for when, r in near:
        warnings.append(f"Within 3 h of a clock change at {when:%Y-%m-%d %H:%M} ({r['id']}); the exact hour of the "
                        "switch is not well recorded, so check the alternatives.")
    seen, uniq = {primary["offset"]}, []
    for a in alts:  # drop duplicates of the chosen reading and of each other
        if a["offset"] not in seen:
            seen.add(a["offset"])
            uniq.append(a)
    # a default rule settled an IANA gap/fold: there is a reading, so not "ambiguous"/"nonexistent" (those mean jd_ut None)
    if (uniq and status == "ok") or status in ("ambiguous", "nonexistent"):
        status = "uncertain"
    return {**primary, "warnings": warnings, "alternatives": uniq, "status": status}


def from_ut(ut, place, override=None):
    """UT (jd_ut float or aware datetime) -> local wall-clock time at the place, for display.
    Applies the same default rules as to_ut, so from_ut(to_ut(t)) gives t back."""
    place = _place(place)
    if isinstance(ut, (int, float)):
        y, m, d, h = swe.revjul(ut)
        utc = datetime(y, m, d) + timedelta(seconds=round(h * 3600))  # a double JD resolves ~40 us; birth times are whole seconds
    else:
        utc = ut.astimezone(timezone.utc).replace(tzinfo=None)
    if override is not None:
        rule = next((r for r in rules() if r["id"] == override), None) if isinstance(override, str) else None
        off = _parse_offset(rule["offset"] if rule else override, place)
        return {"local_datetime": utc + off, "offset": off, "zone_name": rule["zone_name"] if rule else
                f"UTC{fmt_offset(off)}", "source_rule": "manual", "warnings": [], "alternatives": []}
    a = utc.replace(tzinfo=timezone.utc).astimezone(ZoneInfo(place["tz"]))
    off, name, src = a.utcoffset(), f"{place['tz']} ({a.tzname()})", f"iana:{place['tz']}"
    if a.tzname() == "LMT":
        off, name, src = lmt_offset(place["lon"]), "LMT (place longitude)", "iana:LMT->place"
    warnings, alts = [], []
    for r in matching_rules(place, utc + off):
        roff = _parse_offset(r["offset"], place)
        if r.get("default"):
            alts.append({"local_datetime": utc + off, "offset": off, "zone_name": name, "source_rule": src})
            off, name, src = roff, r["zone_name"], f"override:{r['id']}"
        else:
            alts.append({"local_datetime": utc + roff, "offset": roff, "zone_name": r["zone_name"],
                         "source_rule": f"override:{r['id']}"})
        warnings.append(r["warning"])
    return {"local_datetime": utc + off, "offset": off, "zone_name": name, "source_rule": src,
            "warnings": warnings, "alternatives": [x for x in alts if x["offset"] != off]}


if __name__ == "__main__":
    if sys.argv[1:] == ["build"]:
        for ship in (False, True):
            p, n, k = build(ship)
            print(f"{os.path.relpath(p, ROOT)}: {n} places, {k} name keys, {os.path.getsize(p) / 1e6:.1f} MB")
    else:
        for h in search(" ".join(sys.argv[1:]) or "Bombay"):
            print(h)
