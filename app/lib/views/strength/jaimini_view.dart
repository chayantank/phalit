import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/strength.dart';
import '../../ui/ui.dart';
import '../time/time_common.dart' show cellWidth;
import 'common.dart';

/// Jaimini view.
class JaiminiView extends StatefulWidget {
  const JaiminiView({super.key, required this.input});
  final ChartInput input;
  @override
  State<JaiminiView> createState() => _JaiminiViewState();
}

class _JaiminiViewState extends State<JaiminiView> {
  String scheme = '8', upapada = 'a12', count = 'minus_one', cycles = '1';
  bool showKarakas = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.input;
    final l = L.of(context);
    final t = Terms.of(context);
    return guarded(
        () => jaiminiView(
            jdUt: w.jdUt, lat: w.lat, lon: w.lon, scheme: scheme, upapadaRule: upapada, countRule: count,
            cycles: int.parse(cycles), sunrise: w.sunrise, ayanamsa: w.ayanamsa, trueNode: w.trueNode), (v) {
      String pos(String p) {
        final i = nineBodies.indexOf(p);
        return signDms(t, v.planetSigns[i] * 30 + v.planetDegs[i]);
      }

      String lagna(String n) => switch (n) {
            'bhava_lagna' => l.strengthBhavaLagna, 'hora_lagna' => l.strengthHoraLagna,
            'ghatika_lagna' => l.strengthGhatikaLagna, _ => n,
          };
      String pada(String n) => n == 'UL' ? l.strengthUpapada : n == 'A1' ? l.strengthArudhaLagna : l.strengthArudha(n.substring(1));
      final padas = v.points.where((p) => p.name != 'KK').toList();
      final kk = v.points.firstWhere((p) => p.name == 'KK');
      final options = Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OptionChip(label: l.strengthKarakas, value: scheme,
              items: {'8': '8', '7': '7', '7_rahu_on_tie': l.strengthSevenRahuOnTie}, onChanged: (x) => setState(() => scheme = x)),
          OptionChip(label: l.strengthUpapada, value: upapada,
              items: {'a12': l.strengthUpapadaA12, 'odd_even': l.strengthUpapadaOddEven}, onChanged: (x) => setState(() => upapada = x)),
          OptionChip(label: l.strengthCharaCount, value: count,
              items: {'minus_one': l.strengthMinusOne, 'inclusive': l.strengthInclusive}, onChanged: (x) => setState(() => count = x)),
          OptionChip(label: l.strengthCharaCycles, value: cycles, items: const {'1': '1', '2': '2'},
              onChanged: (x) => setState(() => cycles = x)),
          fixedCaption(context),
        ]),
      );
      final karakas = PanelFrame(
        title: l.strengthCharaKarakas,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          options,
          // the karaka's name in the tooltip, the planet in its colour
          DenseTable(
            columns: [
              Col(l.strengthKaraka),
              Col(l.strengthPlanet, width: cellWidth(context, [...nineBodies.map(t.planet), l.strengthUnfilled], l.strengthPlanet)),
              Col(l.strengthLongitude, numeric: true),
            ],
            rows: [
              for (final k in v.karakas)
                DenseRow([
                  Tooltip(message: t.karaka(k.role), child: Text(t.karakaAbbr(k.role))),
                  switch (k.planets) {
                    [] => l.strengthUnfilled,
                    [final p] => PlanetCell(p, full: true),
                    final ps => ps.map(t.planet).join(', '),
                  },
                  k.planets.map(pos).join(', '),
                ], semanticLabel: [t.karakaAbbr(k.role), t.karaka(k.role),
                    k.planets.isEmpty ? l.strengthUnfilled : k.planets.map(t.planet).join(', '), k.planets.map(pos).join(', ')]
                    .join(', ')),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: KeyValueList([
              (l.strengthKarakamsa, t.sign(kk.sign)),
              (l.strengthCoLords, [for (final c in v.coLords) '${t.sign(c.sign)}: ${t.planet(c.name)}'].join(', ')),
            ]),
          ),
        ]),
      );
      // arudhas or karakas on the D1 signs, never wider than 360 px
      final padaChart = PanelFrame(
        title: showKarakas ? l.strengthCharaKarakas : l.strengthPadas,
        actions: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l.uxCArudhas)),
              ButtonSegment(value: true, label: Text(l.uxCKarakas)),
            ],
            selected: {showKarakas},
            onSelectionChanged: (s) => setState(() => showKarakas = s.single),
          ),
        ],
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AspectRatio(
              aspectRatio: 1,
              child: KundliChart(
                style: w.style,
                data: ChartData(
                  ascendantSign: v.lagnaSign,
                  ascendantDegree: v.lagnaDeg,
                  bodies: showKarakas
                      ? [
                          for (final k in v.karakas)
                            for (final p in k.planets)
                              ChartBody(abbr: t.karakaAbbr(k.role), sign: v.planetSigns[nineBodies.indexOf(p)],
                                  name: '${t.karaka(k.role)} (${t.planet(p)})'),
                        ]
                      : [for (final p in padas) ChartBody(abbr: p.name, sign: p.sign, name: pada(p.name))],
                ),
              ),
            ),
          ),
        ),
      );
      final padaTable = PanelFrame(
        title: l.strengthPadaSigns,
        padding: EdgeInsets.zero,
        child: DenseTable(
          columns: [Col(l.pada), Col(l.name), Col(l.sign)],
          rows: [for (final p in padas) DenseRow([p.name == 'A1' ? 'A1 (AL)' : p.name, pada(p.name), t.sign(p.sign)])],
        ),
      );
      final lagnas = PanelFrame(
        title: l.strengthSpecialLagnas,
        padding: EdgeInsets.zero,
        child: DenseTable(
          columns: [Col(l.lagna), Col(l.strengthLongitude, numeric: true)],
          rows: [for (final s in v.specialLagnas) DenseRow([lagna(s.name), signDms(t, s.lon)])],
        ),
      );
      final drishti = PanelFrame(
        title: l.strengthRasiDrishti,
        padding: EdgeInsets.zero,
        child: DenseTable(
          columns: [Col(l.sign), Col(l.strengthAspects)],
          rows: [
            for (var s = 0; s < 12; s++)
              DenseRow([t.sign(s), v.rasiDrishti[s].map(t.signAbbr).join(' ')],
                  semanticLabel: '${t.sign(s)}: ${v.rasiDrishti[s].map(t.sign).join(', ')}'),
          ],
        ),
      );
      final chara = PanelFrame(
        title: l.strengthCharaDasha,
        padding: EdgeInsets.zero,
        child: DenseTable(
          columns: [Col(l.sign), Col(l.strengthYears, numeric: true), Col(l.timeStart, numeric: true), Col(l.timeEnd, numeric: true)],
          rows: [for (final p in v.charaDasha) DenseRow([t.sign(p.sign), '${p.years}', dmy(DateTime.parse(p.start)), dmy(DateTime.parse(p.end))])],
        ),
      );
      const gap = SizedBox(width: Space.m, height: Space.m);
      return LayoutBuilder(builder: (context, box) {
        Widget pair(Widget a, Widget b, [double left = 0]) => box.maxWidth >= 800
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                left > 0 ? SizedBox(width: left, child: a) : Expanded(child: a), gap, Expanded(child: b)])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, gap, b]);
        return ListView(padding: const EdgeInsets.all(Space.m), children: [
          karakas,
          gap,
          pair(padaChart, Column(children: [padaTable, gap, lagnas]), 360),
          gap,
          pair(drishti, chara),
        ]);
      });
    });
  }
}
