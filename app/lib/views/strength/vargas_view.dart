import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/strength.dart';
import '../../ui/ui.dart';
import '../time/time_common.dart' show cellWidth, tagWidth;
import 'common.dart';

const vargaNumbers = [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60];

/// Our own short labels for what each varga is read for.
Map<int, String> _purposes(L l) => {
      1: l.strengthPurposeD1, 2: l.strengthPurposeD2, 3: l.strengthPurposeD3, 4: l.strengthPurposeD4,
      7: l.strengthPurposeD7, 9: l.strengthPurposeD9, 10: l.strengthPurposeD10, 12: l.strengthPurposeD12,
      16: l.strengthPurposeD16, 20: l.strengthPurposeD20, 24: l.strengthPurposeD24, 27: l.strengthPurposeD27,
      30: l.strengthPurposeD30, 40: l.strengthPurposeD40, 45: l.strengthPurposeD45, 60: l.strengthPurposeD60,
    };

/// "D9 Navamsa: spouse".
String vargaTitle(L l, Terms t, int n) => 'D$n ${t.varga(n)}: ${_purposes(l)[n]}';

/// A thumbnail's title, short enough never to be cut: "D3 · Drekkana"; the purpose goes under it.
String vargaShortTitle(Terms t, int n) => 'D$n · ${t.varga(n)}';

/// [VargaMode.grid]: the 16 charts with the focus varga and its table beside them.
enum VargaMode { grid, table, vimshopaka }

const _good = {'exalted', 'moolatrikona', 'own', 'great_friend', 'friend'};
const _bad = {'debilitated', 'enemy', 'great_enemy'};

/// Vargas view: a 4×4 grid of small charts with purpose captions, and the focus
/// varga (click a chart, type its number 9, 1 6, 6 0, or use the arrows) enlarged over its table.
class VargasView extends StatefulWidget {
  const VargasView({super.key, required this.input});
  final ChartInput input;
  @override
  State<VargasView> createState() => _VargasViewState();
}

class _VargasViewState extends State<VargasView> {
  String d2 = 'bphs', d3 = 'bphs', d60 = 'bphs';
  VargaMode mode = VargaMode.grid;
  int selected = 9;
  String typed = '';
  DateTime lastKey = DateTime(0);

  final _focusKey = GlobalKey();

  /// Shows varga [n] in the focus panel, scrolled into view (below the grid in a narrow pane).
  void select(int n) {
    setState(() {
      selected = n;
      mode = VargaMode.grid;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _focusKey.currentContext;
      if (c != null && c.mounted) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 200));
    });
  }

  void step(int by) => select(vargaNumbers[(vargaNumbers.indexOf(selected) + by).clamp(0, vargaNumbers.length - 1)]);

  KeyEventResult onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || mode != VargaMode.grid) return KeyEventResult.ignored;
    final by = {LogicalKeyboardKey.arrowRight: 1, LogicalKeyboardKey.arrowLeft: -1}[e.logicalKey];
    if (by != null) {
      step(by);
      return KeyEventResult.handled;
    }
    final ch = e.character;
    if (ch == null || !RegExp(r'^\d$').hasMatch(ch)) return KeyEventResult.ignored;
    final now = DateTime.now();
    var t = now.difference(lastKey).inMilliseconds < 1200 ? typed + ch : ch;
    // keep the typed prefix only while some varga number still starts with it
    if (!vargaNumbers.any((n) => '$n'.startsWith(t))) t = ch;
    typed = t;
    lastKey = now;
    final n = int.tryParse(t);
    if (n != null && vargaNumbers.contains(n)) select(n);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.input;
    final l = L.of(context);
    final t = Terms.of(context);
    return guarded(() => vargasView(jdUt: w.jdUt, lat: w.lat, lon: w.lon, d2: d2, d3: d3, d60: d60, ayanamsa: w.ayanamsa,
        trueNode: w.trueNode), (v) {
      VargaChart chartOf(int n) => v.charts.firstWhere((c) => c.n == n);
      // one row, scrolling sideways when narrow: the options never push the charts down
      final options = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          SegmentedButton<VargaMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: VargaMode.grid, label: Text(l.strengthModeGrid)),
              ButtonSegment(value: VargaMode.table, label: Text(l.strengthModeTable)),
              ButtonSegment(value: VargaMode.vimshopaka, label: Text(l.strengthVimshopaka)),
            ],
            selected: {mode},
            onSelectionChanged: (s) => setState(() => mode = s.single),
          ),
          for (final (label, value, items, set) in [
            ('D2', d2, {'bphs': 'BPHS', 'count_from_aries': l.strengthFromAries}, (String x) => d2 = x),
            ('D3', d3, {'bphs': 'BPHS', 'parivritti': l.strengthParivritti}, (String x) => d3 = x),
            ('D60', d60, {'bphs': 'BPHS', 'from_aries': l.strengthFromAries}, (String x) => d60 = x),
          ]) ...[
            const SizedBox(width: Space.m),
            OptionChip(label: label, value: value, items: items, onChanged: (x) => setState(() => set(x))),
          ],
          const SizedBox(width: Space.m),
          fixedCaption(context),
        ]),
      );
      final legend = ChartLegend(data: ChartData(ascendantSign: 0, bodies: [
        for (final c in v.charts)
          if (c.rows.every((r) => r.sign != null)) ...vargaData(c, t).bodies,
      ]));
      // narrow (a phone, large text): the legend wraps under the options instead of overflowing the title bar
      final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 600;
      return PanelFrame(
        title: l.vargas,
        actions: [if (!narrow) legend],
        padding: EdgeInsets.zero,
        child: Focus(
          autofocus: true,
          onKeyEvent: onKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.all(Space.m), child: options),
            if (narrow) Padding(padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.s), child: legend),
            Expanded(
              child: switch (mode) {
                VargaMode.grid => _overview(context, l, t, chartOf, w.style),
                VargaMode.table => DenseTable(
                    columns: [
                      Col(l.body, width: cellWidth(context, abbr.keys.map(t.planetAbbr).toList(), l.body)),
                      for (final c in v.charts) Col('D${c.n}'),
                    ],
                    rows: [
                      for (final (i, b) in abbr.keys.indexed)
                        DenseRow([
                          PlanetCell(b),
                          for (final c in v.charts)
                            c.rows[i].sign == null ? t.planetAbbr(c.rows[i].lord) : t.signAbbr(c.rows[i].sign!),
                        ]),
                    ],
                  ),
                VargaMode.vimshopaka => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(
                      child: DenseTable(
                        columns: [Col(l.strengthPlanet, width: cellWidth(context, nineBodies.map(t.planet).toList(), l.strengthPlanet)), Col(l.strengthShadvarga, numeric: true),
                            Col(l.strengthDasavarga, numeric: true), Col(l.strengthShodasavarga, numeric: true)],
                        rows: [
                          for (final r in v.vimshopaka)
                            DenseRow([PlanetCell(r.planet, full: true), f2(r.shadvarga), f2(r.dasavarga), f2(r.shodasavarga)]),
                        ],
                      ),
                    ),
                    Padding(padding: const EdgeInsets.all(Space.m),
                        child: Text(l.strengthVimshopakaNote, style: Theme.of(context).textTheme.labelSmall)),
                  ]),
              },
            ),
          ]),
        ),
      );
    });
  }

  /// Wide: the grid (4 or 3 to a row, tiles at least [minTile], up to 64 %, fitted to the height when it can be) beside
  /// the focus varga and its table, which takes the rest of the width (no dead gutter).
  /// Narrow: the grid two (or more) to a row, then the focus varga (a tap scrolls to it).
  static const minTile = 180.0;

  Widget _overview(BuildContext context, L l, Terms t, VargaChart Function(int) chartOf, ChartStyle style) =>
      LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 1000;
        final gridW = wide ? (box.maxWidth - Space.m) * 0.64 : box.maxWidth;
        final tt = Theme.of(context).textTheme;
        final scaler = MediaQuery.textScalerOf(context);
        // title bar and the two-line purpose caption under the chart
        final head = context.tokens.header + scaler.scale(2 * tt.labelSmall!.fontSize! * 1.6) + Space.s;
        final cols = wide
            ? (gridW - Space.m * 5) / 4 >= minTile ? 4 : 3
            : math.max(2, (gridW - Space.m) ~/ (220 + Space.m));
        var side = (gridW - Space.m * (cols + 1)) / cols;
        // all rows in the pane's height when the tiles stay at least minTile; else the grid scrolls
        final rows = (vargaNumbers.length / cols).ceil();
        if (wide && box.maxHeight.isFinite) {
          side = math.min(side, math.max(minTile, (box.maxHeight - Space.m * rows) / rows - head + 2 * Space.m));
        }
        final tiles = Wrap(spacing: Space.m, runSpacing: Space.m, children: [
          for (final n in vargaNumbers)
            SizedBox(
              width: side,
              child: Semantics(
                selected: n == selected,
                button: true,
                child: InkWell(
                  onTap: () => select(n),
                  child: Tooltip(
                    message: vargaTitle(l, t, n),
                    child: PanelFrame(
                      title: vargaShortTitle(t, n),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        SizedBox.square(
                          dimension: side - 2 * Space.m,
                          child: _VargaCard(c: chartOf(n), style: style, onOpen: () => select(n)),
                        ),
                        const SizedBox(height: Space.s),
                        Text(_purposes(l)[n]!, maxLines: 2, textAlign: TextAlign.center,
                            style: tt.labelSmall!.copyWith(color: context.tokens.muted)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]);
        final grid = Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: cols * side + (cols - 1) * Space.m, child: tiles),
        );
        final focus = _focus(context, l, t, chartOf(selected), style);
        if (!wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              grid,
              const SizedBox(height: Space.m),
              focus,
            ]),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, 0),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: cols * side + (cols - 1) * Space.m, child: SingleChildScrollView(child: grid)),
            const SizedBox(width: Space.m),
            Expanded(child: ListView(padding: scrollPad(context, 0) + const EdgeInsets.only(bottom: Space.m), children: [focus])),
          ]),
        );
      });

  /// The focus varga: the chart enlarged (at most 360 px) over its table (Pl, sign, part, lord, dignity, vargottama).
  Widget _focus(BuildContext context, L l, Terms t, VargaChart c, ChartStyle style) {
    String dignity(String d) => t.term(d);
    final dignities = ['exalted', 'debilitated', 'moolatrikona', 'own', 'great_friend', 'friend', 'neutral', 'enemy', 'great_enemy'];
    final table = DenseTable(
      columns: [
        Col(l.body, width: cellWidth(context, abbr.keys.map(t.planet).toList(), l.body)), Col(l.sign),
        Col(l.strengthPart, numeric: true), Col(l.strengthLord),
        Col(l.strengthDignity, width: tagWidth(context, dignities.map(dignity).toList())), Col(t.term('vargottama')),
      ],
      rows: [
        for (final r in c.rows)
          DenseRow([
            PlanetCell(r.body, full: true),
            r.sign == null ? '–' : t.sign(r.sign!),
            '${r.part_ + 1}',
            t.planet(r.lord),
            if (r.dignity == null) ''
            else StatusTag(dignity(r.dignity!),
                tone: _good.contains(r.dignity) ? Tone.good : _bad.contains(r.dignity) ? Tone.bad : Tone.neutral),
            r.vargottama ? l.timeYes : '',
          ], semanticLabel: t.planet(r.body)),
      ],
    );
    return PanelFrame(
      key: _focusKey,
      title: vargaTitle(l, t, c.n),
      padding: EdgeInsets.zero,
      actions: [
        IconButton(tooltip: l.strengthPrevVarga, icon: const Icon(Icons.chevron_left), onPressed: () => step(-1),
            visualDensity: VisualDensity.compact),
        IconButton(tooltip: l.strengthNextVarga, icon: const Icon(Icons.chevron_right), onPressed: () => step(1),
            visualDensity: VisualDensity.compact),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AspectRatio(aspectRatio: 1, child: _VargaCard(c: c, style: style)),
            ),
          ),
        ),
        table,
        Padding(padding: const EdgeInsets.all(Space.m),
            child: Text(l.strengthVargaKeys, style: Theme.of(context).textTheme.labelSmall)),
      ]),
    );
  }
}

const _states = {'exalted': BodyState.exalted, 'debilitated': BodyState.debilitated, 'own': BodyState.ownSign};

ChartData vargaData(VargaChart c, Terms t) => ChartData(
      ascendantSign: c.rows[0].sign!,
      ascendantDegree: c.n == 1 ? c.rows[0].deg : null,
      title: 'D${c.n}',
      bodies: [
        for (final r in c.rows.skip(1))
          ChartBody(
            abbr: abbr[r.body]!,
            name: t.planet(r.body),
            sign: r.sign!,
            degree: c.n == 1 ? r.deg : null,
            states: {if (r.vargottama) BodyState.vargottama, ?_states[r.dignity]},
          ),
      ],
    );

/// One varga: a chart; where the scheme gives lords, not signs (BPHS D2 hora, D30), one cell per lord holding the
/// bodies in that lord's part. Degrees only from 200 px up.
class _VargaCard extends StatelessWidget {
  const _VargaCard({required this.c, required this.style, this.onOpen});
  final VargaChart c;
  final ChartStyle style;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = Terms.of(context);
    final tok = context.tokens;
    if (c.rows.every((r) => r.sign != null)) {
      return LayoutBuilder(builder: (context, box) => KundliChart(data: vargaData(c, t), style: style,
          showDegrees: c.n == 1 && box.maxWidth >= 200, onTap: onOpen == null ? null : (_) => onOpen!()));
    }
    // the lords that hold a body (a part with none has nothing to show), at most three to a row
    final lords = nineBodies.where(c.rows.map((r) => r.lord).toSet().contains).toList();
    final per = lords.length <= 3 ? lords.length : (lords.length / 2).ceil();
    final tt = Theme.of(context).textTheme;
    Widget cell(String lord) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(Space.xs),
            padding: const EdgeInsets.all(Space.s),
            decoration: BoxDecoration(color: tok.chartField, border: Border.all(color: tok.lineStrong)),
            // a small tile shrinks the labels rather than hide a body
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(t.planet(lord), style: tt.labelSmall!.copyWith(color: tok.planet(lord), fontWeight: FontWeight.w600)),
                const SizedBox(height: Space.xs),
                for (final row in _chunks([for (final r in c.rows.where((r) => r.lord == lord)) r.body], 4))
                  Text.rich(TextSpan(children: [
                    for (final (i, b) in row.indexed)
                      TextSpan(text: '${i > 0 ? ' ' : ''}${t.planetAbbr(b)}', style: TextStyle(color: tok.planet(b))),
                  ]), style: tt.bodySmall!.copyWith(fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        );
    return Tooltip(
      message: L.of(context).strengthLordCells,
      child: GestureDetector(
        onTap: onOpen,
        child: Column(children: [
          for (var i = 0; i < lords.length; i += per)
            Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final lord in lords.skip(i).take(per)) cell(lord),
            ])),
        ]),
      ),
    );
  }
}

List<List<T>> _chunks<T>(List<T> xs, int n) => [for (var i = 0; i < xs.length; i += n) xs.sublist(i, i + n > xs.length ? xs.length : i + n)];
