# Chart widgets

`KundliChart` (in `kundli_chart.dart`) draws one chart in North, South or East Indian style with a
CustomPainter. It takes plain data (`ChartData`, `ChartBody` in `chart_data.dart`), so the same widget
draws the rasi chart, any varga, a transit overlay or a KP bhava chart.

```dart
KundliChart(
  data: ChartData(
    ascendantSign: 2,                       // 0 = Aries
    ascendantDegree: 4.5,
    title: 'D9 Navamsa',                    // centre of South/East charts
    bodies: [ChartBody(abbr: 'Ra', sign: 2, degree: 11.27, states: {BodyState.retrograde})],
    overlay: [...],                         // transits: outer ring (South/East), "t"-prefixed labels (North)
    cuspSigns: [...],                       // KP/bhava: sign on each cusp; set ChartBody.house too
  ),
  style: ChartStyle.north,                  // .south, .east
  script: ChartScript.latin,                // default: follows the UI language (Hindi: .devanagari)
  selectedHouse: 7,                         // highlighted house (selection fill + outline)
  showDegrees: true,                        // drawn from 260 px up
  markerStyle: MarkerStyle.glyphs,          // or .minusPrefix (-Sa), .rSuffix (SaR)
  onTap: (ChartHit hit) {},                 // house, sign, body (null for the cell itself)
)
```

- **Labels**: one body per line, two-letter English abbreviations or Devanagari short forms
  (`devanagariAbbr`, from `content/i18n/glossary.yaml`) in the planet's colour (`Tokens.planet`), semibold;
  then the degree `dd°mm′` at 0.62×, muted; then the state markers at 0.85×, bold, in the planet colour:
  `℞` retrograde, `c` combust, `↑` exalted, `↓` debilitated, `◦` vargottama, `□` own sign (Hindi `व`, `अ`
  from the glossary's chart_terms, the glyphs as they are). `markerStyle` switches retrograde to a minus
  prefix (`-Sa`) or an R suffix (`SaR`). The lagna is `As`/`ल` at 700 in the text colour; its house has an 8 % accent tint, and
  South/East draw a double diagonal in the lagna cell's corner. Transit labels are italic, `transit` colour,
  at the natal sizes, prefixed `t`, never told apart by colour alone. `ChartLegend` (chart_legend.dart) lists the markers a
  chart uses, for the panel title; `ChartCaption` is the settings line under the chart.
- **Size**: u = side / 100. Abbreviation 4.2u clamped to 12–24 px (Devanagari 1.08×) times the `MediaQuery`
  text scale; sign numbers max(11 px, 2.6u), muted; degrees only on charts ≥ 260 px.
- **One size per chart** (UX review r2 F-20): a crowded house first drops its degrees at the chart's size; the
  chart then takes the size the most crowded house needs, at least 12 px, and only a house that cannot fit even
  that shrinks further. Labels are kept inside the chart square, 2 px in (small varga thumbnails, F-4).
- **Crowding**: up to 4 bodies in one column, 5+ in two. Each cell has a family of candidate boxes inside its
  polygon; the block shrinks to 0.8× in the base column count, then may use up to 4 columns while shrinking
  further. A cell that would go below 8.5 px with degrees drops its degrees (they stay in Semantics and the
  tap result); text never goes below 6 px.
- **Theme**: colours come from `context.tokens` (lib/theme/theme.dart): `chartField` background, 1 px
  `lineStrong` lines and a 1.5 px frame, `muted` for degrees and numbers, `accent` for the lagna tint, focus
  and the selected house, `selection` for the selected house fill, `transit` for the overlay.
- **Accessibility**: Tab or Shift+Tab steps through houses 1 to 12 in every style, and Enter or Space
  activates the focused house. Each house has a Semantics node such as "House 1, Gemini, Ascendant
  4°30′, Rahu 11°16′ retrograde".
- **KP cusp charts**: North places bodies by `ChartBody.house` and numbers each house with
  `cuspSigns`. To mark cusps in South or East style, add them as bodies (`abbr: 'C1'`, with sign and
  degree).

## Fonts

The chart uses the theme's `bodyMedium`, whose fallbacks (lib/theme/theme.dart) are the bundled
NotoSansDevanagari, NotoSansMath (`↑ ↓`, which Noto Sans lacks) and NotoSansSymbols. Tests load the bundled
fonts through `test/flutter_test_config.dart`.

## Layout conventions and sources

| Style | Fixed | Layout |
|---|---|---|
| North | houses | Square with both diagonals and the inner diamond. House 1 is the top diamond. Houses run counter-clockwise: 2 is the top-left triangle and 4 the left diamond. Each house shows its sign number (1 = Aries) near its inner corner. |
| South | signs | 4×4 ring. Pisces top-left, Aries next to it, signs clockwise. Same table as the spike in `lib/main.dart` (`southCells`). The lagna cell is marked. |
| East | signs | 3×3 frame. Aries top-centre, signs anti-clockwise. Each corner square is split by a diagonal from the outer corner into two signs: Taurus is the top-left upper triangle, Gemini the top-left lower, Cancer the left-centre cell, and so on to Pisces in the top-right upper triangle. The centre holds the title. |

Sources:
- Wikipedia, "Kundali (astrology)": https://en.wikipedia.org/wiki/Kundali_(astrology). North: "the first
  bhāva is always in the topmost middle diamond", counter-clockwise. South: "Meṣa … second cell from the
  left in the top row", clockwise, lagna marked by a diagonal line or the word "Lagna". East: "Meṣa
  occupies the central cell in the top row", anti-clockwise.
- onlinejyotish.com chart style guide: https://www.onlinejyotish.com/horo/kundali-chart-styles-help.php.
  East is a "square 3×3 frame with divided corner cells … sign-fixed with Aries in the top-centre cell".
  The same page gives an **Odia variant with Aries bottom-centre**, which is not implemented.
- (Secondary, seen only in search excerpts) Sri Deva Sthanam, "Hindu astrology, a summary": https://sanskrit.org/hindu-astrology-a-summary/. The
  Bengali chart is read counter-clockwise and the South Indian chart clockwise.
- (Secondary, seen only in search excerpts) Banglapedia, "Horoscope": https://en.banglapedia.org/index.php/Horoscope. In Bengal, Aries is always
  on top and the lagna moves.

`test/charts/chart_geometry_test.dart` checks these placements. The sign order around each chart is
checked by angle.
