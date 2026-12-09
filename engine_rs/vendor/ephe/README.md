Swiss Ephemeris data files, 1800-01-01 to 2399-12-31 (planets, Moon, main asteroids), compressed JPL DE441.
- Source: https://github.com/aloistr/swisseph/tree/cae9ecd4b201544d85e411aced17660932514d43/ephe
  (commit cae9ecd4 of 2026-05-29, "latest DE441 se1 and se3 files with small fixes at file transitions"; the
  official download location named by https://www.astro.com/ftp/swisseph/ephe/). Read by the vendored C library
  2.10.03 and by pyswisseph 2.10.03. Later upstream commits (2026-11 "compressed ephemeris update") were not taken.
- Licence: as the library, AGPL-3.0 (../swisseph/agpl-3.0.txt) or Astrodienst's professional licence.

| file | bytes | SHA-256 |
|---|---|---|
| sepl_18.se1 | 484061 | ca1393ceab3a44fbc895887cf789c68819ae6a1cbc9b22225872dbe4ccd99a66 |
| semo_18.se1 | 1304771 | 1ca07bd67c24374d77226180c20a4f9996cba013697894810518e7eb582ca4f7 |
| seas_18.se1 | 223004 | a2cd8fc33807c78ca9a700c91c2e042258b12fc4796519e00781440b5ad8b2e2 |

Used by tools/ephe.py (Python; `KUNDLI_EPHE=moshier` for the old Moshier fallback) and embedded in the Rust core by
include_bytes (src/lib.rs `init_ephemeris`). Dates outside 1800-2399 are an error in Rust; for 1200-1799 add
sepl_12/semo_12 (another 1.8 MB) to both.
