"""Make a Rust dylib linked by Xcode 27's ld loadable on macOS 27 (ld 27106 + new dyld).

The linker leaves the LINKEDIT string pool 4-byte aligned when the indirect symbol count is odd, and dyld then
refuses the file ("mis-aligned LINKEDIT string pool"). This moves the pool to the next 8-byte offset (the linker
leaves padding before the code signature) and re-signs ad hoc. Thin or universal (fat) Mach-O.
Usage: python3 align_strtab.py <dylib>. Used for the host test library (app/rust/target) and, from an Xcode run-script
phase in app/macos/Runner.xcodeproj, for the app's embedded rust_lib_app.framework.
shortcut: drop it when Apple's ld pads the pool again.
"""
import struct, subprocess, sys


def fix(b, base, end):
    """Aligns the string pool of the Mach-O slice at b[base:end]; True if it moved."""
    ncmds = struct.unpack_from('<I', b, base + 16)[0]
    off, symtab, sig_off = base + 32, None, end - base
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<II', b, off)
        if cmd == 0x2:  # LC_SYMTAB
            symtab = off
        if cmd == 0x1d:  # LC_CODE_SIGNATURE
            sig_off = struct.unpack_from('<I', b, off + 8)[0]
        off += size
    stroff, strsize = struct.unpack_from('<II', b, symtab + 16)
    new = (stroff + 7) // 8 * 8
    if new == stroff:
        return False
    assert new + strsize <= sig_off, 'no padding to move the string pool into'
    b[base + new:base + new + strsize] = b[base + stroff:base + stroff + strsize]
    struct.pack_into('<I', b, symtab + 16, new)
    return True


path = sys.argv[1]
b = bytearray(open(path, 'rb').read())
if struct.unpack_from('>I', b, 0)[0] == 0xcafebabe:  # universal: fat_arch entries (big-endian) give each slice
    n = struct.unpack_from('>I', b, 4)[0]
    slices = [struct.unpack_from('>II', b, 8 + 20 * i + 8) for i in range(n)]  # (offset, size)
    moved = [fix(b, o, o + s) for o, s in slices]
else:
    moved = [fix(b, 0, len(b))]
if any(moved):
    open(path, 'wb').write(b)
    subprocess.run(['codesign', '-f', '-s', '-', path], check=True, capture_output=True)
