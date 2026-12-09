import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/strength.dart';
import '../../ui/ui.dart';
import '../time/time_common.dart' show cellWidth;
import 'common.dart';

/// Ashtakavarga view: BAV per contributor and SAV in one grid, the chart of the SAV or a
/// chosen BAV, shodhana and pindas.
class AshtakavargaView extends StatefulWidget {
  const AshtakavargaView({super.key, required this.input});
  final ChartInput input;
  @override
  State<AshtakavargaView> createState() => _AshtakavargaViewState();
}

class _AshtakavargaViewState extends State<AshtakavargaView> {
  String tableName = 'bphs';
  bool raman12 = false, after = false;
  String chosen = ''; // contributor shown on the chart and selected in the grid; '' = SAV

  @override
  Widget build(BuildContext context) {
    final w = widget.input;
    final l = L.of(context);
    final t = Terms.of(context);
    return guarded(() => ashtakavargaView(jdUt: w.jdUt, lat: w.lat, lon: w.lon, table: tableName, ramanRule12: raman12,
        ayanamsa: w.ayanamsa, trueNode: w.trueNode), (v) {
      final rows = after ? v.bav.where((b) => b.reduced.isNotEmpty).toList() : v.bav;
      final b = rows.where((r) => r.contributor == chosen).firstOrNull ?? (after ? rows.first : null);
      List<int> fig(BavRow r) => after ? r.reduced : r.bindus;
      String grade(String g) => switch (g) {
            'favourable' => l.strengthGradeFav, 'medium' => l.strengthGradeMed, 'adverse' => l.strengthGradeAdv, _ => g,
          };
      void pick(String c) => setState(() => chosen = c);
      final grid = PanelFrame(
        title: l.strengthBindus,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
              OptionChip(label: l.strengthTable, value: tableName, items: {'bphs': 'BPHS', 'bj': l.timeBrihatJataka},
                  onChanged: (x) => setState(() => tableName = x)),
              FilterChip(label: Text(l.strengthRamanRule12), selected: raman12, onSelected: (x) => setState(() => raman12 = x)),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l.strengthBeforeReduction)),
                  ButtonSegment(value: true, label: Text(l.strengthAfterReduction)),
                ],
                selected: {after},
                onSelectionChanged: (s) => setState(() => after = s.single),
              ),
              fixedCaption(context),
            ]),
          ),
          DenseTable(
            columns: [Col(l.strengthContributor, width: cellWidth(context, ['lagna', ...nineBodies].map(t.planetAbbr).toList(), l.strengthContributor)), for (var s = 0; s < 12; s++) Col(t.signAbbr(s), numeric: true),
                if (!after) Col(l.strengthTotal, numeric: true)],
            rows: [
              for (final r in rows)
                DenseRow([PlanetCell(r.contributor), ...fig(r).map((x) => '$x'), if (!after) '${r.total}'],
                    selected: r == b, onTap: () => pick(r.contributor),
                    semanticLabel: '${t.planet(r.contributor)}: ${fig(r).join(', ')}'),
              if (!after) ...[
                DenseRow([l.timeSav, ...v.sav.map((x) => '$x'), '${v.savTotal}'], strong: true, selected: b == null,
                    onTap: () => pick('')),
                DenseRow([l.strengthGrade, ...v.savGrades.map(grade), '']),
              ],
            ],
          ),
          if (!after) Padding(padding: const EdgeInsets.all(Space.m),
              child: Text(l.strengthSavNote, style: Theme.of(context).textTheme.labelSmall)),
        ]),
      );
      final shown = b == null ? v.sav : fig(b);
      final title = b == null ? l.strengthSavChart : l.strengthBavChart(t.planet(b.contributor));
      final chart = PanelFrame(
        title: title,
        actions: [
          OptionChip(label: l.strengthShow, value: b?.contributor ?? '',
              items: {if (!after) '': l.timeSav, for (final r in rows) r.contributor: t.planet(r.contributor)},
              onChanged: pick),
        ],
        child: AspectRatio(
          aspectRatio: 1,
          child: KundliChart(
            style: w.style,
            data: ChartData(
              ascendantSign: v.signs[7],
              ascendantDegree: v.lagnaDeg,
              title: title,
              bodies: [
                for (var s = 0; s < 12; s++)
                  ChartBody(abbr: '${shown[s]}', sign: s, name: l.strengthBindusIn(shown[s], t.sign(s))),
              ],
            ),
          ),
        ),
      );
      final pindas = PanelFrame(
        title: l.strengthPindas,
        padding: EdgeInsets.zero,
        child: DenseTable(
          columns: [Col(l.strengthPlanet, width: cellWidth(context, nineBodies.map(t.planet).toList(), l.strengthPlanet)), Col(l.strengthRasiPinda, numeric: true), Col(l.strengthGrahaPinda, numeric: true),
              Col(l.strengthYogaPinda, numeric: true)],
          rows: [
            for (final r in v.bav.where((r) => r.reduced.isNotEmpty))
              DenseRow([PlanetCell(r.contributor, full: true), '${r.rasiPinda}', '${r.grahaPinda}', '${r.yogaPinda}']),
          ],
        ),
      );
      const gap = SizedBox(width: Space.m, height: Space.m);
      return LayoutBuilder(
        builder: (context, box) => ListView(padding: const EdgeInsets.all(Space.m), children: [
          grid,
          gap,
          if (box.maxWidth >= 800)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 360, child: chart),
              gap,
              Expanded(child: pindas),
            ])
          else ...[chart, gap, pindas],
        ]),
      );
    });
  }
}
