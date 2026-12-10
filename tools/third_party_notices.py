"""Write app/assets/licenses/third_party_notices.txt: the licence texts of every Rust crate linked into the app
(app/rust's Cargo.lock, which pulls in engine_rs and report_rs), plus the bundled data and fonts. Pub packages are
not listed: Flutter's LicenseRegistry already shows them. The app reads this file into LicenseRegistry
(app/lib/settings/licences.dart), so showLicensePage lists everything.

Format: a line "%% <package>, <package> ..." starts an entry; the licence text follows until the next "%% " line.
Identical texts are written once, with all their packages on the "%%" line.
Run after any dependency change: python3 tools/third_party_notices.py  (uses the local cargo registry, offline).
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "app/assets/licenses/third_party_notices.txt"
LICENCE_FILE = re.compile(r"^(licen[cs]e|copying|notice|copyright|unlicense)([-._].*)?$", re.I)
MIT = """Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."""
# Crates with no licence file and no authors in the package: the copyright line of their repository's LICENSE.
COPYRIGHT = {"flutter_rust_bridge": "Copyright (c) 2021 fzyzcjy", "flutter_rust_bridge_macros": "Copyright (c) 2021 fzyzcjy"}
APACHE = next(Path.home().glob(".cargo/registry/src/*/serde-1.0.2*/LICENSE-APACHE"))  # the plain Apache-2.0 text

# Bundled data and code that are not crates: (package line, header, files whose text follows).
DATA = [
    ("Swiss Ephemeris 2.10.03 and DE441 ephemeris files (Astrodienst AG)",
     "Swiss Ephemeris (c) Astrodienst AG, used under the GNU Affero General Public License v3 (the licence of this "
     "app, see LICENSE). Data files: DE441 (JPL), as distributed by Astrodienst (engine_rs/vendor/README.md).\n",
     ["engine_rs/vendor/swisseph/LICENSE"]),
    ("GeoNames place data",
     "Place data (c) GeoNames (geonames.org), licensed under Creative Commons Attribution 4.0 International "
     "(https://creativecommons.org/licenses/by/4.0/). The app's atlas is derived from cities500, admin1/admin2 codes "
     "and alternate names (data/geo/SOURCES.md).\n", []),
    ("tzdata (IANA time zone database)",
     "The IANA time zone database (https://www.iana.org/time-zones) is in the public domain.\n", []),
    ("Apache License 2.0", "", [APACHE]),
    ("Noto fonts (app)", "",["app/assets/fonts/OFL.txt"]),
    ("Noto fonts (PDF reports)", "", ["report_rs/fonts/OFL.txt"]),
    ("Cargokit (build tooling, app/rust_builder/cargokit)", "", ["app/rust_builder/cargokit/LICENSE"]),
]


def crate_texts():
    meta = json.loads(subprocess.run(
        ["cargo", "metadata", "--format-version", "1", "--locked", "--offline",
         "--manifest-path", str(ROOT / "app/rust/Cargo.toml")],
        check=True, capture_output=True, text=True).stdout)
    for p in sorted(meta["packages"], key=lambda p: (p["name"], p["version"])):
        if p["source"] is None:  # our own crates: AGPL-3.0-or-later, LICENSE
            continue
        d = Path(p["manifest_path"]).parent
        files = sorted(f for f in d.iterdir() if f.is_file() and LICENCE_FILE.match(f.name))
        if p.get("license_file"):
            files.append(d / p["license_file"])
        texts = [f.read_text(errors="replace").strip() for f in dict.fromkeys(files)]
        if not texts:  # no file in the package: the SPDX text, the authors as copyright holders
            holders = COPYRIGHT.get(p["name"]) or "Copyright (c) " + ", ".join(p["authors"])
            texts = [f"Licence: {p['license']}. {holders}.\n" + (
                "Used under the Apache License 2.0; its text is the 'Apache License 2.0' entry."
                if "Apache-2.0" in p["license"] else MIT if "MIT" in p["license"] else "")]
        yield f"{p['name']} {p['version']}", "\n\n".join(texts), bool(files)


def main():
    groups, missing = {}, []
    for name, text, has_file in crate_texts():
        groups.setdefault(text, []).append(name)
        if not has_file:
            missing.append(name)
    out = []
    for name, header, files in DATA:
        out.append(f"%% {name}\n{header}" + "\n\n".join((ROOT / f).read_text().strip() for f in files))
    for text, names in groups.items():
        out.append(f"%% {', '.join(names)}\n{text}")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n\n".join(out) + "\n")
    n = sum(len(v) for v in groups.values())
    print(f"{OUT.relative_to(ROOT)}: {n} crates, {len(groups)} distinct texts; no licence file: {missing or 'none'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
