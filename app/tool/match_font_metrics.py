#!/usr/bin/env python3
"""Give the fallback fonts Noto Sans's vertical metrics (hhea and OS/2 typo ascender/descender/lineGap).

Why: every text style has a fixed line height with even leading, so a label's baseline sits at
(lineHeight - (asc + desc)) / 2 + asc of the font that drew it. Noto Sans Devanagari ships 896/-408 against
Noto Sans 1069/-293, so a Devanagari-only label sat ~2 px higher than a Latin/digit label in the next cell or
button (Hindi audit P0-3). Same metrics everywhere = one baseline. Glyph outlines are untouched; checked by
test/ui/tokens_test.dart. Rerun after replacing any font in assets/fonts:  python3 tool/match_font_metrics.py
"""
import pathlib
import struct

FONTS = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'fonts'
TARGETS = ['NotoSansDevanagari-Regular.ttf', 'NotoSansDevanagari-Bold.ttf', 'NotoSansMath-Regular.ttf',
           'NotoSansSymbols-Regular.ttf']


def tables(d):
    n = struct.unpack('>H', d[4:6])[0]
    return {struct.unpack('>4s', d[12 + 16 * i:16 + 16 * i])[0]: 12 + 16 * i for i in range(n)}


def checksum(b):
    b = b + b'\0' * (-len(b) % 4)
    return sum(struct.unpack(f'>{len(b) // 4}I', b)) & 0xFFFFFFFF


def metrics(d):
    t = tables(d)
    hhea = struct.unpack('>I', d[t[b'hhea'] + 8:t[b'hhea'] + 12])[0]
    return struct.unpack('>hhh', d[hhea + 4:hhea + 10])


def patch(path, asc, desc, gap):
    d = bytearray(path.read_bytes())
    t = tables(d)
    for tag, at in ((b'hhea', 4), (b'OS/2', 68)):
        off, length = struct.unpack('>II', d[t[tag] + 8:t[tag] + 16])
        struct.pack_into('>hhh', d, off + at, asc, desc, gap)
        struct.pack_into('>I', d, t[tag] + 4, checksum(bytes(d[off:off + length])))
    head = struct.unpack('>I', d[t[b'head'] + 8:t[b'head'] + 12])[0]
    struct.pack_into('>I', d, head + 8, 0)
    struct.pack_into('>I', d, t[b'head'] + 4, checksum(bytes(d[head:head + 54])))
    struct.pack_into('>I', d, head + 8, (0xB1B0AFBA - checksum(bytes(d))) & 0xFFFFFFFF)
    path.write_bytes(bytes(d))


if __name__ == '__main__':
    ref = metrics((FONTS / 'NotoSans-Regular.ttf').read_bytes())
    for f in TARGETS:
        patch(FONTS / f, *ref)
        print(f, metrics((FONTS / f).read_bytes()))
