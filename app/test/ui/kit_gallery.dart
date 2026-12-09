// Every kit widget on one page, with realistic content: the kit goldens (kit_golden_test.dart) and the review pack.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import '../charts/sample_charts.dart' show natal;

const _planets = [
  ('lagna', 64.07, false), ('sun', 271.02, false), ('moon', 33.2, false), ('mars', 117.4, false),
  ('mercury', 271.9, true), ('jupiter', 25.05, true), ('venus', 308.8, false), ('saturn', 322.6, false),
  ('rahu', 71.27, true), ('ketu', 251.27, true),
];

Widget kitGallery(Brightness b, {bool hindi = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(b, hindi: hindi),
      locale: Locale(hindi ? 'hi' : 'en'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: const Scaffold(body: _Gallery()),
    );

class _Gallery extends StatelessWidget {
  const _Gallery();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final positions = PanelFrame(
      title: l.positions,
      padding: EdgeInsets.zero,
      actions: [OptionChip(label: l.varga, value: 9, items: {for (final n in [1, 9, 10]) n: 'D$n ${t.varga(n)}'}, onChanged: (_) {})],
      child: DenseTable(
        columns: [Col(l.body), Col(l.sign), Col(l.degree, numeric: true), Col(l.nakshatra), Col(l.pada, numeric: true), Col(l.houseWholeSign, numeric: true)],
        rows: [
          for (final (i, (id, lon, r)) in _planets.indexed)
            DenseRow(
              [
                '${t.planetAbbr(id)}${r && i < 8 ? ' (${t.termAbbr('retrograde')})' : ''}',
                t.sign(lon ~/ 30),
                dms(lon % 30),
                t.nakshatra(['mrigasiras', 'uttara_ashadha', 'krittika', 'aslesha', 'uttara_ashadha', 'bharani', 'satabhishaj', 'purva_bhadrapada', 'ardra', 'mula'][i]),
                '${i % 4 + 1}',
                '${((lon ~/ 30) - 2) % 12 + 1}',
              ],
              selected: i == 3,
            ),
        ],
      ),
    );
    final facts = PanelFrame(
      title: l.birthFacts,
      child: KeyValueList([
        (l.localTime, '1984-03-12 06:40:00  Asia/Kolkata  UTC+05:30'),
        (l.place, 'Pune, Maharashtra, IN  18.5204, 73.8567'),
        (l.ayanamsa, 'Lahiri ${dms(23.6)}'),
        (l.panchang, '${t.vara('soma')} · ${t.tithi(10)} · ${t.nakshatra('rohini')} · ${l.yoga} ${t.yoga('siddhi')}'),
        (l.accuracy, const StatusTag('B', tone: Tone.warn)),
      ]),
    );
    final chart = PanelFrame(
      title: 'D1 ${t.varga(1)}',
      actions: [
        SegmentedButton<ChartStyle>(
          showSelectedIcon: false,
          segments: [for (final s in ChartStyle.values) ButtonSegment(value: s, label: Text(s.name[0].toUpperCase()))],
          selected: const {ChartStyle.north},
          onSelectionChanged: (_) {},
        ),
      ],
      child: Column(children: [
        SizedBox(height: 300, child: KundliChart(data: natal, showDegrees: true, selectedHouse: 7)),
        const SizedBox(height: Space.m),
        SettingsStrip([
          StripItem(l.ayanamsa, 'Lahiri ${dms(23.6)}', onTap: () {}),
          StripItem(l.node, 'mean', onTap: () {}),
          StripItem(l.houses, 'whole sign', onTap: () {}, modified: true),
          StripItem(l.dashaYear, 'Saura 365.2422', onTap: () {}),
        ]),
      ]),
    );
    final states = PanelFrame(
      title: l.dasha,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OptionChip(label: l.dashaYear, value: 'saura', items: const {'saura': 'Saura 365.2422', 'savana': 'Savana 360'}, onChanged: (_) {}, modified: true),
          FilterChip(label: const Text('D9'), selected: true, onSelected: (_) {}),
          FilterChip(label: const Text('D10'), selected: false, onSelected: (_) {}),
          const StatusTag('favourable', tone: Tone.good),
          const StatusTag('unfavourable', tone: Tone.bad),
          const ToneText('↑ exalted', Tone.good),
          const ToneText('↓ debilitated', Tone.bad),
        ]),
        const SectionHeader('Vimshottari'),
        const Notice('Uses Lahiri, mean node, whole-sign houses (fixed for this view)'),
        const SizedBox(height: Space.s),
        const Notice('Raman ayanamsa is not in the engine yet', tone: Tone.neutral),
        const SizedBox(height: Space.s),
        const ErrorState('date out of the ephemeris range'),
        EmptyState(l.noChartOpen, action: FilledButton(onPressed: () {}, child: Text(l.newChart))),
      ]),
    );
    return ColoredBox(
      color: context.tokens.canvas,
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(children: [SizedBox(height: 330, child: positions), const SizedBox(height: Space.m), facts])),
          const SizedBox(width: Space.m),
          SizedBox(width: 380, child: chart),
          const SizedBox(width: Space.m),
          Expanded(child: states),
        ]),
      ),
    );
  }
}
