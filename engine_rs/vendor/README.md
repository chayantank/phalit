swisseph/: Swiss Ephemeris C source, version 2.10.03 (the version pyswisseph 2.10.03 bundles).
- URL: https://github.com/aloistr/swisseph/archive/refs/tags/v2.10.03.tar.gz
- Tag v2.10.03 = commit 175e1fcb3108bcd5c0d146c803f51dcf23508012
- Archive SHA-256: 8c166796767a560691581575b6eb4b4383d849e542b16647dca2e0b127fb70b0
- Licence: AGPL-3.0 (agpl-3.0.txt), or Astrodienst's professional licence (LICENSE).
- Trimmed: doc/, vb/, swewin/, setest/ deleted (not needed to build).

tzdata/tzdata.bin: the TZif files of PyPI tzdata 2026.6 (IANA 2026f, first line of tzdata.zi `# version 2026f`),
the exact bytes tools/atlas.py reads through zoneinfo, packed by tzdata/make_blob.py. 598 zones, 358 KB.
- Licence: public domain (IANA tz database), Apache-2.0 packaging (tzdata).
- Update: pin the new tzdata in the venv, rerun make_blob.py, bump TZDATA_VERSION in src/atlas.rs.

ephe/: Swiss Ephemeris data files sepl_18/semo_18/seas_18 (1800-2399, DE441, 2.0 MB), embedded by src/lib.rs and read by
tools/ephe.py (the atlas builder). Provenance, SHA-256 and licence: ephe/README.md.
