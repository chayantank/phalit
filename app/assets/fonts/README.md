# Bundled fonts

All fonts are from the official Noto project releases (notofonts on GitHub), the hinted TTF builds.
License: SIL Open Font License 1.1, full text in `OFL.txt` (one copy; the four releases ship the same licence text,
only the copyright line differs, and all four lines are kept).

**Modified:** in NotoSansDevanagari-Regular/-Bold, NotoSansMath-Regular and NotoSansSymbols-Regular,
`tool/match_font_metrics.py` rewrites the vertical metrics (hhea and OS/2 typo ascender, descender and line gap)
to Noto Sans's values, so every script sits on one baseline, and updates the table checksums. Glyph outlines and
all other tables are unchanged. The Noto Sans files themselves are unmodified. The archive hashes below are those of
the downloads, before this change.

| File | Release | Archive SHA-256 |
|---|---|---|
| NotoSans-Regular.ttf, NotoSans-Bold.ttf | https://github.com/notofonts/latin-greek-cyrillic/releases/tag/NotoSans-v2.015 (`NotoSans-v2.015.zip`, `NotoSans/hinted/ttf/`) | `0c34df072a3fa7efbb7cbf34950e1f971a4447cffe365d3a359e2d4089b958f5` |
| NotoSansDevanagari-Regular.ttf, NotoSansDevanagari-Bold.ttf | https://github.com/notofonts/devanagari/releases/tag/NotoSansDevanagari-v2.007 (`NotoSansDevanagari-v2.007.zip`, `NotoSansDevanagari/hinted/ttf/`) | `820c7da45b1e63562cb41c0a8cac5d9a4202312043a3a040ed1325857ef469b1` |
| NotoSansSymbols-Regular.ttf | https://github.com/notofonts/symbols/releases/tag/NotoSansSymbols-v2.003 (`NotoSansSymbols-v2.003.zip`, `NotoSansSymbols/hinted/ttf/`) | `0c113cdcf6c31d050b80dac39fba2d804a6985281012e76e9220c0a00da007f3` |
| NotoSansMath-Regular.ttf | Noto Sans Math Version 3.000 (hinted), https://github.com/notofonts/math (original file SHA-256 `d51afd5739c7ba6c44fcab35a88160e25dfb69a2d4ad0bd99533f8d894af1f96`) | |

Downloaded 7 Dec 2026. In the app: family `NotoSans` is the default, with `NotoSansDevanagari`, `NotoSansMath` (arrows ↑ ↓ → and shapes ▸ ▾ ▲ ✓ ● for
markers) and `NotoSansSymbols` (☊ ☋) as fallbacks (`lib/theme/theme.dart`). Numbers in tables use Noto Sans tabular figures, so no monospace font is
bundled.
