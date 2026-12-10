# UI kit

One import: `import 'package:app/ui/ui.dart';` (also exports the theme tokens and `Terms`).
This file shows each widget once.

| Widget | Use it for |
|---|---|
| `PanelFrame` | Every panel: one title bar (title + actions) over the content, hairline frame |
| `SectionHeader` | A sub-heading inside a panel |
| `DenseTable`, `Col`, `DenseRow` | Every table of numbers or names |
| `KeyValueList` | Label / value facts (birth data, panchang, details) |
| `OptionChip` | A single-choice option in an options strip ("Year Saura 365.2422 ▾") |
| `StatusTag`, `ToneText` | A state word with a tone (favourable, R, pass); the word carries the meaning |
| `SettingsStrip`, `StripItem` | The settings that change results: ayanamsa, node, houses, dasha year, always visible on a chart |
| `EmptyState`, `LoadingState`, `ErrorState`, `Notice` | No data, computing, engine refused, an assumption or warning |
| `DegreeText`, `DateTimeText`, `dms`, `signDms`, `dmy`, `hhmm`, `dateTime`, `zoned`, `atPlace`, `atChart`, `atHome`, `birthText`, `zoneAbbr`, `yearsSpan`, `grouped`, `placeText` | The one degree, date (DD-MM-YYYY), zone, span and number format (format.dart) |
| `ErrorDetails`, `errorSnack`, `friendlyError` | A failed computation or file action in words, the raw error behind Details (errors.dart) |
| `LanguageToggle` | EN / हि and Jupiter / Guru (wired in the shell) |
| `KundliChart` (lib/charts) | Every chart drawing |

Themed Material widgets need no wrapper: `SegmentedButton` (2-4 short choices), `FilterChip` (on/off),
`TabBar`, `FilledButton` / `OutlinedButton` / `TextButton`, `IconButton`, `TextField`, `Tooltip`. Do not use `Card`,
`DataTable`, `Table` for data, `DropdownButton` (underlined), `ListTile` for data rows.

```dart
final l = L.of(context);
final t = Terms.of(context);

PanelFrame(
  title: l.positions,                       // the only title: the host pane adds none
  padding: EdgeInsets.zero,                 // tables run edge to edge
  actions: [OptionChip(label: l.varga, value: n, items: {9: 'D9 ${t.varga(9)}'}, onChanged: setVarga)],
  child: DenseTable(
    columns: [Col(l.body), Col(l.sign), Col(l.degree, numeric: true), Col(l.nakshatra), Col(l.pada, numeric: true)],
    rows: [
      for (final p in planets)
        DenseRow(
          [
            '${t.planetAbbr(p.id)}${p.retro ? ' (${t.termAbbr('retrograde')})' : ''}', // text, never colour alone
            t.sign(p.sign),
            dms(p.lon % 30),
            t.nakshatra(p.nakshatra),
            '${p.pada}',
          ],
          selected: p.id == selected,
          onTap: () => select(p.id),
        ),
    ],
  ),
);

KeyValueList([(l.sunrise, '06:42'), (l.yoga, t.yoga(p.yoga)), (l.accuracy, const StatusTag('B', tone: Tone.warn))]);

SettingsStrip([
  StripItem(l.ayanamsa, 'Lahiri ${dms(aya)}', onTap: pickAyanamsa, shortcut: 'Ctrl+Shift+A'),
  StripItem(l.node, 'mean', onTap: toggleNode),
  StripItem(l.houses, 'whole sign', onTap: pickHouses, modified: overridden),
  StripItem(l.dashaYear, 'Saura 365.2422', onTap: pickYear),
]);

const Notice('Uses Lahiri, mean node, whole-sign houses (fixed for this view)');   // tone: warn
ErrorState(error);                                     // "Couldn't compute this for the chart." + Details
EmptyState(l.noChartOpen, action: FilledButton(onPressed: newChart, child: Text(l.newChart)));
Stack(children: [previousResult, const LoadingState()]);                           // keep the old result visible

KundliChart(data: data, style: style, showDegrees: true, selectedHouse: house, onTap: onHit);
```

Chart panel extras (lib/charts/chart_legend.dart, exported by `kundli_chart.dart`):

```dart
PanelFrame(
  title: l.lagnaChart,
  actions: [ChartLegend(data: data)],               // "℞ retro · c combust · ↑ exalt": only markers present
  child: Column(children: [
    Expanded(child: KundliChart(data: data, showDegrees: true)),
    ChartCaption([('Li 29°42′', openLagna), ('Lahiri 23°43′', pickAyanamsa), ('Mean ☊', toggleNode),
        ('Whole sign', pickHouses), ('North', pickStyle)]),   // 11 px muted, centred; null onTap = plain text
  ]),
);
```

Planet colours: `context.tokens.planet('jupiter')` (glossary ids `sun` … `ketu`; abbreviation → id with
`planetIds['Ju']`). It returns the text colour for the lagna, unknown ids and when the Display setting "planet
colours" is off, so use it for every graha name in tables, dasha lords and charts, always next to the name
(never colour alone). The running row: `tokens.now` background plus ▸ and the word "now".

Tokens: `context.tokens` (`panel`, `sunken`, `line`, `lineStrong`, `text`, `muted`, `accent`, `selection`,
`hover`, `now`, `chartField`, `planet(id)`, `fg(tone)`, `bg(tone)`, `transit`, `row`, `control`, `header`), spacing `Space.xs..xxl`, radii
`Radii.control/panel`, text `Theme.of(context).textTheme.*` (see the guide's table).

The gallery of all of these is `test/ui/kit_gallery.dart` (goldens in `test/ui/goldens/`).
