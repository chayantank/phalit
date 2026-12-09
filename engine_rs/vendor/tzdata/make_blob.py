"""Pack the TZif files of the installed PyPI `tzdata` package (the bytes Python's zoneinfo reads) into tzdata.bin.
Run: .venv/bin/python engine_rs/vendor/tzdata/make_blob.py   Format per zone: name, NUL, u32 BE length, TZif bytes."""
import importlib.metadata, pathlib, struct, tzdata

src = pathlib.Path(tzdata.__file__).parent / "zoneinfo"
out = bytearray()
for p in sorted(src.rglob("*")):
    if p.is_file() and p.read_bytes()[:4] == b"TZif":
        b = p.read_bytes()
        out += p.relative_to(src).as_posix().encode() + b"\0" + struct.pack(">I", len(b)) + b
dst = pathlib.Path(__file__).with_name("tzdata.bin")
dst.write_bytes(out)
print(f"tzdata {importlib.metadata.version('tzdata')}: {len(out)} bytes -> {dst}")
