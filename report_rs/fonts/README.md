# Report fonts

All fonts are from the official Noto releases on GitHub (`notofonts/*`), the `unhinted/ttf` files from each
release zip. Licence: SIL Open Font License 1.1, see `OFL.txt` (identical in all releases apart from the first line, which names each repository). OFL allows
bundling and embedding (subset) in PDFs; the fonts may not be sold on their own.

| Files | Release | Zip SHA-256 |
|---|---|---|
| NotoSans-Regular.ttf, NotoSans-Bold.ttf | https://github.com/notofonts/latin-greek-cyrillic/releases/tag/NotoSans-v2.015 | `0c34df072a3fa7efbb7cbf34950e1f971a4447cffe365d3a359e2d4089b958f5` |
| NotoSerif-Regular.ttf, NotoSerif-Bold.ttf | https://github.com/notofonts/latin-greek-cyrillic/releases/tag/NotoSerif-v2.015 | `0e9a43c8a4b94ac76f55069ed1d7385bbcaf6b99527a94deb5619e032b7e76c1` |
| NotoSansDevanagari-Regular.ttf, NotoSansDevanagari-Bold.ttf | https://github.com/notofonts/devanagari/releases/tag/NotoSansDevanagari-v2.007 | `820c7da45b1e63562cb41c0a8cac5d9a4202312043a3a040ed1325857ef469b1` (matches the GitHub asset digest) |
| NotoSerifDevanagari-Regular.ttf, NotoSerifDevanagari-Bold.ttf | https://github.com/notofonts/devanagari/releases/tag/NotoSerifDevanagari-v2.006 | `b823456dfaf6ef8b438eeb906da42effe01927add1e3416ecc86c99c5f1cf098` |
| NotoSerifTamil-Regular.ttf, NotoSerifTamil-Bold.ttf | https://github.com/notofonts/tamil/releases/tag/NotoSerifTamil-v2.004 | `96b61d2f72b8fd69adc7ef644918cdaab9dd6c83f6440587fe93e6461a0aa82c` |
| NotoSansTamil-Regular.ttf, NotoSansTamil-Bold.ttf | https://github.com/notofonts/tamil/releases/tag/NotoSansTamil-v2.004 | `f8284e0f200a7f29a439b4ec88280d864b2b31f8479111c5b658ba6da38b3005` |

Font file SHA-256:

```
87cb2d84472a7d66da659ee47b6cdb9552326e8c128245231f191b6ac72529d9  NotoSans-Bold.ttf
f3961a9cde016d41a4879aecda1474d3a36d6bf54fa0e4643de029cc2248b0e8  NotoSans-Regular.ttf
ff2f76a23aad41e0608c2d7dbc4bacd247ff3bec78f0ec2a8fb106b561636e58  NotoSansDevanagari-Bold.ttf
9c7d935139ea6a1e6ad9dbac4f6d27ece1e04bca8123c8888d00a0f9df4724cd  NotoSansDevanagari-Regular.ttf
04a472e49fa83b387976756554fe179de631a950d79f652ebba14a39a44f5d71  NotoSansTamil-Bold.ttf
6634d9cc97a726e670df41281dd32b167a6b9b71f2036e19671ff08fdde0c292  NotoSansTamil-Regular.ttf
24ad531e6b05ddad8c3d89572d2c93eb86a6b74e652ce7ee3c3e171de68e84c3  NotoSerif-Bold.ttf
a15cfbbc1539d707115111d672d590a3d70d4f74b4c0a315956da20ae19a14e1  NotoSerif-Regular.ttf
0220d0e616fe2a1c77a7980a8c0ad5f44fdf5c6fed575436fda348b96dc3b916  NotoSerifDevanagari-Bold.ttf
565948535503fba5ec4989d9fad14e8c3056b998b1133e2e05d664a73b517007  NotoSerifDevanagari-Regular.ttf
036fd499f8f27655983571457c0787ea4e76dc8c47a028508310e2ff2656d23f  NotoSerifTamil-Bold.ttf
3b166155947b5f620bf0aa5ad102a398408a9a31cbe2e8b58ad0f947276adf26  NotoSerifTamil-Regular.ttf
```

Total 2,807,644 bytes (12 files). They are compiled into the library (`include_bytes!` in `src/lib.rs`), so the app
needs no font files on disk.
Not bundled yet: italics (Typst then falls back to upright) and other Indic scripts. The serif option uses Noto
Serif + Noto Serif Devanagari/Tamil; the default uses the Sans faces.
