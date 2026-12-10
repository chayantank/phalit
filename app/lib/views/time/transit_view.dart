/// Transits: transit planets against the natal chart at the time cursor, with the gochara verdicts,
/// Saturn's place from the Moon, next ingresses, and the chart with a transit overlay.
library;

import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';
import '../slow.dart';
import 'time_common.dart';

class TransitView extends StatefulWidget {
  const TransitView({
    super.key,
    required this.chart,
    required this.cursor,
    this.table = 'bphs',
    this.vedha = 'pd',
    this.style = ChartStyle.north,
  });

  final rs.TimeChart chart;
  final DateTime cursor;

  /// Ashtakavarga table (bphs | bj) and vedha reading (pd | raman); the options strip overrides them here.
  final String table, vedha;
  final ChartStyle style;

  @override
  State<TransitView> createState() => _TransitViewState();
}

class _TransitViewState extends State<TransitView> {
  late String _table = widget.table, _vedha = widget.vedha;

  ChartBody _body(Terms t, String id, double lon, bool retro) => ChartBody(abbr: en.planetAbbr(id), name: t.planet(id),
      sign: lon ~/ 30, degree: lon % 30, states: {if (_retro(id, retro)) BodyState.retrograde});

  /// The view's nodes are mean, always retrograde by definition: marked nowhere, as in the rest of the app.
  static bool _retro(String id, bool r) => r && id != 'rahu' && id != 'ketu';

  @override
  Widget build(BuildContext context) {
    final at = jdOf(widget.cursor);
    return Slow<rs.TransitView>(
      args: ('transits', widget.chart, at, _table, _vedha),
      call: () => rs.transits(chart: widget.chart, atJd: at, table: _table, vedha: _vedha),
      builder: (v) => _view(context, v),
    );
  }

  Widget _view(BuildContext context, rs.TransitView v) {
    final l = L.of(context);
    final t = Terms.of(context);
    final options = Padding(
      padding: const EdgeInsets.all(Space.m),
      child: Wrap(spacing: Space.m, runSpacing: Space.s, children: [
        OptionChip(label: l.timeAvTable, value: _table, items: {'bphs': 'BPHS', 'bj': l.timeBrihatJataka},
            onChanged: (x) => setState(() => _table = x)),
        OptionChip(label: l.timeVedha, value: _vedha, items: {'pd': l.timePhaladeepika, 'raman': 'Raman'},
            onChanged: (x) => setState(() => _vedha = x)),
      ]),
    );
    final data = ChartData(
      ascendantSign: v.ascLon ~/ 30,
      ascendantDegree: v.ascLon % 30,
      bodies: [for (final b in v.natal) _body(t, b.id, b.lon, b.retro)],
      overlay: [for (final r in v.rows) _body(t, r.id, r.lon, r.retro)],
      title: l.timeNatalTransit,
    );
    final chart = PanelFrame(
      title: l.timeNatalTransit,
      actions: [ChartLegend(data: data)], // says which names are the transits
      child: AspectRatio(aspectRatio: 1, child: KundliChart(style: widget.style, showDegrees: true, data: data)),
    );
    String status(String s) => switch (s) {
          'favourable' => l.timeFavourable, 'unfavourable' => l.timeUnfavourable,
          'obstructed' => l.timeObstructed, 'relieved' => l.timeRelieved, _ => s,
        };
    Tone tone(String s) => switch (s) { 'favourable' => Tone.good, 'unfavourable' => Tone.bad, _ => Tone.warn };
    String vedha(rs.TransitRow r) => r.vedhaHouse == null
        ? '–'
        : r.vedhaBy.isEmpty
            ? l.timeVedhaClear(r.vedhaHouse!)
            : l.timeVedhaBy(r.vedhaHouse!, r.vedhaBy.map(t.planetAbbr).join(', '));
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    // a phone: one row a planet, every column shown (the table hid five behind "+5"): the planet, its place and the
    // verdict, the rest in a muted second line
    Widget phoneRow(rs.TransitRow r) => Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tok.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 44, child: PlanetCell(r.id, retro: _retro(r.id, r.retro))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${t.sign(r.lon ~/ 30)} ${dms(r.lon % 30, seconds: false)} · ${l.timeFromMoon} ${r.houseFromMoon}',
                  style: tt.bodyMedium!.merge(tabular)),
              Text(
                [
                  '${l.timeVedha}: ${vedha(r)}',
                  '${l.timeFromLagna} ${r.houseFromLagna}',
                  '${nakshatraOf(t, r.lon).$1} ${r.pada}',
                  '${l.timeBav} ${r.bindus ?? '–'}',
                  '${l.timeSav} ${r.sav}',
                ].join(' · '),
                style: tt.labelSmall!.copyWith(color: tok.muted),
              ),
            ]),
          ),
          const SizedBox(width: Space.s),
          StatusTag(status(r.status), tone: tone(r.status)),
        ]),
      ),
    );
    final phoneTable = PanelFrame(
      title: l.timeGochara,
      padding: EdgeInsets.zero,
      child: Column(key: const ValueKey('gocharRows'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        options,
        for (final r in v.rows) phoneRow(r),
      ]),
    );
    final table = PanelFrame(
      title: l.timeGochara,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        options,
        // the body in its colour with ℞ in the cell, the verdict a coloured word (Text
        // cells are measured: no fixed width), Vedha and From lagna before the rarer columns go
        DenseTable(
          columns: [
            Col(l.body, width: cellWidth(context, [for (final r in v.rows) '${t.planetAbbr(r.id)} ℞'], l.body)),
            Col(l.sign), Col(l.degree, numeric: true), Col(l.timeFromMoon, numeric: true),
            Col(l.timeVerdict), Col(l.timeVedha, priority: 2), Col(l.timeBav, numeric: true, priority: 6),
            Col(l.timeSav, numeric: true, priority: 5), Col(l.timeFromLagna, numeric: true, priority: 3), Col(l.nakshatra, priority: 4),
          ],
          rows: [
            for (final r in v.rows)
              DenseRow(
                [
                  PlanetCell(r.id, retro: _retro(r.id, r.retro)),
                  signText(t, r.lon ~/ 30),
                  dms(r.lon % 30, seconds: false),
                  '${r.houseFromMoon}',
                  Text(status(r.status), style: TextStyle(color: context.tokens.fg(tone(r.status)))),
                  vedha(r),
                  r.bindus?.toString() ?? '–',
                  '${r.sav}',
                  '${r.houseFromLagna}',
                  '${nakshatraOf(t, r.lon).$1} ${r.pada}',
                ],
                semanticLabel: '${t.planet(r.id)}${_retro(r.id, r.retro) ? ' ${t.term('retrograde')}' : ''}, ${t.sign(r.lon ~/ 30)} '
                    '${dms(r.lon % 30, seconds: false)}, ${l.timeFromMoon} ${r.houseFromMoon}, ${status(r.status)}',
              ),
          ],
        ),
      ]),
    );
    final change = v.sadeSatiChange;
    final phase = [l.timeSadeSatiNo, l.timeSadeSati1, l.timeSadeSati2, l.timeSadeSati3][v.sadeSatiPhase];
    final saturn = PanelFrame(
      title: l.timeSaturnFromMoon,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KeyValueList([
          (l.timeSadeSati, StatusTag(phase, tone: v.sadeSatiPhase == 0 ? Tone.neutral : Tone.warn)),
          if (change != null) (v.sadeSatiPhase == 0 ? l.timeNextBegins : l.timeEnds, ymd(change)),
          (l.timeAshtamaShani, StatusTag(v.ashtama ? l.timeYes : l.timeNo, tone: v.ashtama ? Tone.warn : Tone.neutral)),
          (l.timeKantakaShani, StatusTag(v.kantaka ? l.timeYes : l.timeNo, tone: v.kantaka ? Tone.warn : Tone.neutral)),
        ]),
        const SizedBox(height: Space.m),
        Notice(l.timeSaturnConvention, tone: Tone.neutral),
      ]),
    );
    final ingresses = PanelFrame(
      title: l.timeNextSignChanges,
      padding: EdgeInsets.zero,
      child: DenseTable(
        columns: [
          Col(l.body, width: cellWidth(context, [for (final i in v.ingresses) t.planet(i.id)], l.body)),
          Col(l.timeEnters), Col('${l.timeAt} (${zoneAbbr(v.zone)})', numeric: true),
        ],
        rows: [
          for (final i in v.ingresses)
            DenseRow([PlanetCell(i.id, full: true), t.sign(i.sign), ymdhm(i.at)],
                semanticLabel: l.timeEntersAt(t.planet(i.id), t.sign(i.sign), '${ymdhm(i.at)} ${zoneAbbr(v.zone)}')),
        ],
      ),
    );
    const gap = SizedBox(width: Space.m, height: Space.m);
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 900;
      final lower = box.maxWidth >= 600
          ? Row(crossAxisAlignment: CrossAxisAlignment.start,
              children: [Expanded(child: saturn), gap, Expanded(child: ingresses)])
          : Column(children: [saturn, gap, ingresses]);
      return ListView(padding: scrollPad(context), children: [
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 360, child: chart),
            gap,
            Expanded(child: Column(children: [table, gap, lower])),
          ])
        else if (box.maxWidth >= 600)
          ...[table, gap, lower, gap, chart]
        // a phone: the chart first, then what changes next, the verdicts and Saturn
        else
          ...[chart, gap, ingresses, gap, phoneTable, gap, saturn],
      ]);
    });
  }
}
