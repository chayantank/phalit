"""Swiss Ephemeris with the bundled .se1 files (engine_rs/vendor/ephe, 1800-2399): `from ephe import swe`.
KUNDLI_EPHE=moshier leaves the path unset, i.e. the library's silent Moshier fallback (for comparison only).
Dates outside 1800-2399 still fall back to Moshier silently in pyswisseph; the Rust core errors there instead."""
import os
from pathlib import Path
import swisseph as swe

DIR = Path(__file__).resolve().parents[1] / "engine_rs" / "vendor" / "ephe"
MOSHIER = os.environ.get("KUNDLI_EPHE") == "moshier"
if not MOSHIER:
    swe.set_ephe_path(str(DIR))
    if not swe.calc_ut(2451545.0, swe.MOON, 0)[1] & swe.FLG_SWIEPH:
        raise RuntimeError(f"Swiss Ephemeris files not found in {DIR}")
