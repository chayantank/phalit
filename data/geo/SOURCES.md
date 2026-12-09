# data/geo sources

## Places: GeoNames

- Licence: **Creative Commons Attribution 4.0** (https://creativecommons.org/licenses/by/4.0/).
  The product must show an attribution such as: "Place data © GeoNames (geonames.org), CC BY 4.0".
  Put it in the About box and in any exported chart that prints coordinates from the atlas.
- Downloaded 2026-12-05 into `raw/geonames_20261205/` (raw files are not edited):

| file | URL | SHA-256 | size |
|---|---|---|---|
| cities500.zip | https://download.geonames.org/export/dump/cities500.zip | 0a17ee5b1871e115ea18b50e20eb7c75f0180947c5a80a8b1dcb1d9f142bd07a | 13.9 MB (41.9 MB unzipped, cities500.txt sha256 8aa68564...7e4bacc, dated 2026-12-04) |
| admin1CodesASCII.txt | https://download.geonames.org/export/dump/admin1CodesASCII.txt | 2e4867f5397acb056ea26377601b57af37cb4c81399770225018e9e439e91ad3 | 0.15 MB |
| admin2Codes.txt | https://download.geonames.org/export/dump/admin2Codes.txt | 7777f97cd30112d82330156b68a68fdf5dcc9be5ec4e410577776b7486e4a7da | 2.4 MB |

cities500 = every GeoNames populated place (feature class P) with population ≥ 500, or a seat
of an administrative division. 237,596 places, 7,825 of them in India. Villages under 500 people
are not in it; allCountries.zip (≈400 MB) would add them if ever needed.

Hindi names: the language-tagged per-country alternate names, downloaded 2026-12-07 into
`raw/geonames_alt_20261207/` from https://download.geonames.org/export/dump/alternatenames/<CC>.zip for the nine
South Asia countries (same licence, **CC BY 4.0**, per the files' readme.txt). Rows with isolanguage `hi`, not
historic or colloquial, Devanagari only, give `place.name_hi` and `place.admin1_hi` (admin1 by its geonameid) and
extra search keys. When a place has several, the preferred one wins, then one whose reading starts like the Latin
name (मुम्बई, not the old बम्बई), then file order. 1,200 shipped places have a Hindi name (748 in India) and 8,818 a
Hindi state name; the rest show their Latin name. GeoNames gaps show through (Prayagraj only has इलाहाबाद).

| file | SHA-256 | size |
|---|---|---|
| IN.zip | 1c7b766d9360d69b278b75a4d1e7c40eba57e649f186e64ee656cf542a4618b2 | 1.37 MB |
| PK.zip | 6430df5347679ee69892e57778eb72dde16e1f553f418529c6794538128f1887 | 1.98 MB |
| BD.zip | 1e68970fc30a44d2c36cf46e9b960b0d5899bc4cfca3a5a6aadad5ec9cba487d | 0.54 MB |
| LK.zip | 6c598e2663847127b5782ab9e2bffb8d3bfee05a093f9409a73a4d15978c5e7b | 0.33 MB |
| NP.zip | b72f517ebbfc694ae57aa62bbd35d921c50e7e26f6b012ac96d52fa28d203a10 | 0.43 MB |
| BT.zip | b3bdb512dbc70f34aa7aee2410792354dfeb3aa83958752a2079c352d5149cec | 0.03 MB |
| MM.zip | 42986f482b8af42a5b793450b8c17e7d6ba9fbe4a690c77a1fef82cb50ca5b4b | 0.85 MB |
| MV.zip | dee76920f098b3463e7d084806f232d28080503d3c85ae5045e2538cff43cddf | 0.06 MB |
| AF.zip | 1b9f19191942908b78e014f72304c28be8ae189a411bbefa70892237ca2b79e5 | 3.85 MB |

Devanagari search: a query in Devanagari matches the Devanagari names (Hindi-tagged ones above plus the Devanagari
entries of the cities500 `alternatenames` column, e.g. लंदन for London) and also two Latin readings of it
(`deva_latin` in tools/atlas.py: जयपुर -> jayapur, jaypur), so places without a Hindi name are still found.

Alternate names come from the `alternatenames` column of cities500 (all languages, no language
tags). That column already carries the old Indian names (Bombay, Calcutta, Madras, Benares,
Poona, Cawnpore, Trivandrum, Simla, Baroda, Allahabad ...), so alternateNamesV2 (≈170 MB) is not
downloaded.

## Built indexes (`.venv/bin/python tools/atlas.py build`)

| file | places | name keys | size | contents |
|---|---|---|---|---|
| places.sqlite | 237,596 | 1,136,576 | 90.7 MB | everything in cities500, names in every script, Hindi names |
| places_ship.sqlite | 38,938 | 210,539 | 14.9 MB | shipping profile, see below |

Shipping profile drops: (1) places under 15,000 people outside India, Pakistan, Bangladesh,
Sri Lanka, Nepal, Bhutan, Myanmar, Maldives and Afghanistan (South Asia is kept down to 500);
(2) alternate names in scripts other than Latin and Devanagari (Bengali, Tamil, Cyrillic ...); add them
back with each new UI language. `tools/atlas.py` uses places.sqlite if present, else
places_ship.sqlite. Upgrade path for unlisted villages: the user types lat/lon by hand.

IATA-style 3-letter codes (BOM, CCU, MAA) are dropped from the name keys so they do not
outrank real names.

## Time zones: IANA tz database

- Runtime data: PyPI package **tzdata 2026.6** (= IANA release **2026f**; first line of
  tzdata.zi says `# version 2026f`). Pin `tzdata==2026.6` in the app's requirements.
  `tools/atlas.py` calls `zoneinfo.reset_tzpath([])` so the OS copy is ignored and Mac and
  Windows read the same data. Licence: public domain (IANA), Apache-2.0 packaging (tzdata).
- Source text with the comments and citations used for the India research:
  https://data.iana.org/time-zones/tzdata-latest.tar.gz downloaded 2026-12-05 into
  `raw/iana_tzdb/`, SHA-256 01b4a91cec5167ed48c11e8ab78f2048cead78ce94b0cafcad0ae8c5a3044d3d,
  version file `2026f`. Extracted: `asia` (India comments at lines ~1249-1320) and `backzone`.
- Note: the `tzdata` package is built without `backzone`, so pre-1970 history of zones IANA
  merged (e.g. Asia/Kolkata standing in for all of India) comes from the main `asia` file.

## South Asia overrides

`tz_overrides_south_asia.yaml`: regional civil times IANA leaves out. Every rule carries its
sources and confidence.
