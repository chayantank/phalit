/// Layout presets: rows of columns of panes, each column a share of its row's width with its views
/// stacked. The user edits them (add, remove, move, resize, pick a pane's view); each preset is saved in the
/// database's settings table and can be reset.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../l10n/app_localizations.dart';
import '../ui/ui.dart';

/// Named layouts, in the order of their Ctrl+1..9 keys (Act.presetNatal ...).
enum Preset { natal, vargas, dasha, kp, jaimini, transit, match, classic, compare }

String presetLabel(L l, Preset p) => switch (p) {
      Preset.natal => l.presetNatal,
      Preset.classic => l.presetClassic,
      Preset.vargas => l.vargas,
      Preset.dasha => l.dasha,
      Preset.kp => l.kp,
      Preset.jaimini => l.jaimini,
      Preset.transit => l.transit,
      Preset.match => l.matchmaking,
      Preset.compare => l.shellCompare,
    };

/// The views. The first 13 are the Classic tabs, in the order of the Alt+letter keys (shortcuts.dart); the rest are
/// panes for the layouts.
enum ViewId {
  chart, positions, dasha, transit, facts, vargas, strength, ashtakavarga, kp, jaimini, yogas, match, panchang,
  varga, running, transitPositions, compare, transitChart,
  explain, // कुंडली समझें (P2): a pane on the desktop, a bottom tab on the phone
}

const classicViews = 13;

/// A column of a layout: its views top to bottom, its share of its row's width, and its row (0 = the top row,
/// which takes the height the rows below leave; a lower row is as high as a 10-row table).
class PaneCol {
  PaneCol(this.views, [this.flex = 1, this.row = 0, this.max]);
  final List<ViewId> views;
  double flex;
  final int row;

  /// The widest it gets (px); the other columns of its row take the rest (सामान्य's कुंडली समझें column).
  final double? max;

  Map<String, Object> toJson() => {'v': [for (final v in views) v.name], 'f': flex, if (row > 0) 'r': row};
}

/// The Indian first screen: Lagna | D9 | running dasha at 40 : 24 : 36 over the planet table (A + B) and
/// the Avakhada / Panchang / Birth tabs (C).
List<PaneCol> defaultLayout(Preset p) => switch (p) {
      Preset.natal => [
          PaneCol([ViewId.chart], 40),
          PaneCol([ViewId.varga], 24),
          PaneCol([ViewId.running], 36),
          PaneCol([ViewId.positions], 64, 1),
          PaneCol([ViewId.facts], 36, 1),
        ],
      Preset.vargas => [PaneCol([ViewId.vargas])], // the view has its own focus chart and table
      Preset.dasha => [PaneCol([ViewId.dasha], 2), PaneCol([ViewId.transit], 1)], // dasha gets the width for its tree + timeline split
      Preset.kp => [PaneCol([ViewId.kp])],
      Preset.jaimini => [PaneCol([ViewId.jaimini])], // its chart has the arudha / karaka toggle
      // the natal + transit chart first, above the fold, the panchang in the row below
      Preset.transit => [
          PaneCol([ViewId.transitChart], 50),
          PaneCol([ViewId.transit], 50), // under 900 px up to 1920: the view then leaves its own chart for last
          PaneCol([ViewId.panchang], 100, 1),
        ],
      Preset.match => [PaneCol([ViewId.match])],
      // Classic's first tab (the rest are one view each)
      Preset.classic => [PaneCol([ViewId.chart]), PaneCol([ViewId.varga]), PaneCol([ViewId.positions, ViewId.running])],
      Preset.compare => [PaneCol([ViewId.compare])],
    };

// v2 has rows: layouts saved before are not loaded, so every chart opens on the new first screen
String _key(Preset p) => 'layout2_${p.name}';

/// The saved layout of [p], or its default (also when the saved one no longer parses).
List<PaneCol> loadLayout(ChartDb db, Preset p) {
  try {
    final j = jsonDecode(db.setting(_key(p)) ?? '') as List;
    final cols = [
      for (final c in j.cast<Map<String, dynamic>>())
        PaneCol([for (final v in (c['v'] as List).cast<String>()) ViewId.values.byName(v)], (c['f'] as num).toDouble(),
            (c['r'] as int?) ?? 0),
    ];
    if (cols.isNotEmpty && cols.every((c) => c.views.isNotEmpty)) return cols;
  } catch (_) {
    // nothing saved, or saved by another version: the default
  }
  return defaultLayout(p);
}

void saveLayout(ChartDb db, Preset p, List<PaneCol>? cols) =>
    db.setSetting(_key(p), cols == null ? '' : jsonEncode([for (final c in cols) c.toJson()]));

/// Views whose content is one [PanelFrame] (its title takes the picker); the grid frames the others.
const _framed = {
  ViewId.chart, ViewId.positions, ViewId.facts, ViewId.varga, ViewId.running, ViewId.transitPositions,
  ViewId.transitChart,
};

/// Search aliases of the views, besides their title in the UI language.
const _aliases = {
  ViewId.chart: 'D1 rasi lagna', ViewId.positions: 'graha spasht planets', ViewId.dasha: 'VIM vimshottari',
  ViewId.transit: 'gochar', ViewId.facts: 'avakhada panchang birth', ViewId.vargas: 'D1-D60 divisional',
  ViewId.strength: 'SB shadbala', ViewId.ashtakavarga: 'AV SAV BAV', ViewId.kp: 'krishnamurti',
  ViewId.jaimini: 'chara karaka arudha', ViewId.match: 'milan koota guna', ViewId.panchang: 'tithi',
  ViewId.varga: 'D9 navamsa', ViewId.running: 'MD AD PD vimshottari', ViewId.transitPositions: 'gochar',
  ViewId.transitChart: 'gochar bi-wheel', ViewId.explain: 'samjhen explain understand dosha manglik',
};

/// What ‹ › cycles through in a pane; any other view cycles through all of them.
const _siblings = [
  [ViewId.chart, ViewId.varga, ViewId.transitChart], [ViewId.positions, ViewId.transitPositions], [ViewId.running, ViewId.dasha],
  [ViewId.facts, ViewId.panchang], [ViewId.vargas, ViewId.strength, ViewId.ashtakavarga],
  [ViewId.kp, ViewId.jaimini, ViewId.yogas],
];

/// Panes on the canvas: rows of columns, each column its views stacked. Every pane's title is a ▾ picker with ‹ ›
/// and a ⋮ menu (add below, remove), in and out of [editing]; drag the gap between two columns to resize them. In
/// [editing] each pane also gets a bar to move, resize or remove it (the same without a mouse, C7). Too narrow for
/// its columns (under 220 px each), it shows one column per tab. [changed] is called after every edit;
/// save is false while a drag is in progress.
class PaneGrid extends StatelessWidget {
  const PaneGrid({super.key, required this.cols, required this.pane, required this.title, required this.changed,
      this.editing = false, this.fixed = false});
  final List<PaneCol> cols;
  final Widget Function(ViewId) pane;
  final String Function(ViewId) title;
  final void Function({bool save}) changed;
  final bool editing;

  /// No ▾ pickers or ‹ ›: each pane as its view alone (सामान्य).
  final bool fixed;

  /// Height of a lower row: a panel title, a table header and 10 rows.
  static double fitHeight(Tokens t) => t.header + t.row + 4 + 10 * t.row + 2;

  /// Index of the column next to [i] in its row ([dir] -1 left, 1 right), or null.
  int? neighbour(int i, int dir) {
    for (var k = i + dir; k >= 0 && k < cols.length; k += dir) {
      if (cols[k].row == cols[i].row) return k;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    final rows = <int, List<int>>{};
    for (final (i, c) in cols.indexed) {
      (rows[c.row] ??= []).add(i);
    }
    final keys = rows.keys.toList()..sort();
    final widest = rows.values.fold(0, (a, r) => r.length > a ? r.length : a);
    return ColoredBox(
      color: tok.canvas,
      child: LayoutBuilder(builder: (context, c) {
        if (!editing && widest > 1 && c.maxWidth / widest < 220) return _tabs(context);
        final width = c.maxWidth - 2 * Space.m;
        Widget row(List<int> idx) {
          final total = idx.fold(0.0, (a, i) => a + cols[i].flex);
          Widget cell(int k, int i) => Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (k > 0) _divider(idx[k - 1], i, total / width),
                Expanded(child: _column(context, i, cols[i])),
              ]);
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (k, i) in idx.indexed)
              if (cols[i].max case final m? when width * cols[i].flex / total > m)
                SizedBox(width: m + (k > 0 ? Space.m : 0), child: cell(k, i))
              else
                // the gap sits inside the column on its right, so rows with the same shares line up exactly
                Expanded(flex: (cols[i].flex * 1000).round(), child: cell(k, i)),
          ]);
        }

        // lower rows fit a 10-row table, taking it from the charts above: Rahu and Ketu must show at 1280x800;
        // only in a very short window do they give way, so the top row keeps 40 % of the height
        final lower = (c.maxHeight - 2 * Space.m) * 0.6 / (keys.length - 1).clamp(1, 9);
        return Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final r in keys)
              if (r == keys.first)
                Expanded(child: row(rows[r]!))
              else ...[
                const SizedBox(height: Space.m),
                SizedBox(height: fitHeight(tok).clamp(0, lower), child: row(rows[r]!)),
              ],
          ]),
        );
      }),
    );
  }

  Widget _column(BuildContext context, int i, PaneCol col) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (j, v) in col.views.indexed) ...[
          if (j > 0) const SizedBox(height: Space.m),
          Expanded(
            child: editing
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _EditBar(grid: this, col: i, row: j),
                    Expanded(child: _hosted(i, j, v)),
                  ])
                : _hosted(i, j, v),
          ),
        ],
      ]);

  /// Pane [j] of column [i] under its picker: pick, cycle, add below, remove; every change is saved.
  Widget _hosted(int i, int j, ViewId v) {
    final framed = _framed.contains(v) ? pane(v) : PanelFrame(title: title(v), padding: EdgeInsets.zero, child: pane(v));
    if (fixed) return framed;
    final views = cols[i].views;
    void edit(void Function() f) {
      f();
      cols.removeWhere((c) => c.views.isEmpty);
      changed(save: true);
    }

    final group = _siblings.firstWhere((g) => g.contains(v), orElse: () => ViewId.values);
    return PanelHost(
      choices: [for (final x in ViewId.values) PanelChoice(title(x), hint: _aliases[x] ?? '')],
      onPick: (k) => edit(() => views[j] = ViewId.values[k]),
      onCycle: (d) => edit(() => views[j] = group[(group.indexOf(v) + d) % group.length]),
      onAdd: (k) => edit(() => views.insert(j + 1, ViewId.values[k])),
      onRemove: cols.length == 1 && views.length == 1 ? null : () => edit(() => views.removeAt(j)),
      child: framed,
    );
  }

  /// The gap between columns [a] and [b] of a row; [perPx]: flex per pixel.
  Widget _divider(int a, int b, double perPx) => MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => resize(a, d.delta.dx * perPx, save: false),
          onHorizontalDragEnd: (_) => changed(save: true),
          child: const SizedBox(width: Space.m),
        ),
      );

  /// Moves [by] flex from the next column in its row to column [i]; no column gets narrower than a tenth of its row.
  void resize(int i, double by, {bool save = true}) {
    final j = neighbour(i, 1);
    if (j == null) return;
    final min = cols.where((c) => c.row == cols[i].row).fold(0.0, (a, x) => a + x.flex) / 10;
    final d = by.clamp(min - cols[i].flex, cols[j].flex - min);
    cols[i].flex += d;
    cols[j].flex -= d;
    changed(save: save);
  }

  Widget _tabs(BuildContext context) => DefaultTabController(
        length: cols.length,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            for (final c in cols) Tab(text: c.views.map(title).join(' · ')),
          ]),
          Expanded(
            child: TabBarView(children: [
              for (final (i, c) in cols.indexed)
                Padding(padding: const EdgeInsets.all(Space.m), child: _column(context, i, c)),
            ]),
          ),
        ]),
      );
}

/// Edit controls of one pane: which view, move left/right in its row, narrower/wider, add a view below, remove.
class _EditBar extends StatelessWidget {
  const _EditBar({required this.grid, required this.col, required this.row});
  final PaneGrid grid;
  final int col, row;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final cols = grid.cols;
    final views = cols[col].views;
    final left = grid.neighbour(col, -1), right = grid.neighbour(col, 1);
    // narrower/wider trade a twentieth of the row with the neighbour on the right (the left one for the last)
    final step = cols.where((c) => c.row == cols[col].row).fold(0.0, (a, x) => a + x.flex) / 20;
    void edit(void Function() f) {
      f();
      cols.removeWhere((c) => c.views.isEmpty);
      grid.changed(save: true);
    }

    void widen(double by) => right != null ? grid.resize(col, by) : grid.resize(left!, -by);
    Widget btn(IconData i, String tip, VoidCallback? on) =>
        IconButton(icon: Icon(i, size: 16), tooltip: tip, onPressed: on, visualDensity: VisualDensity.compact);
    final menu = {for (final v in ViewId.values) v: grid.title(v)};
    final alone = left == null && right == null;
    return Container(
      color: tok.selection,
      padding: const EdgeInsets.symmetric(horizontal: Space.s),
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.xs, children: [
        OptionChip<ViewId>(label: '', value: views[row], items: menu, onChanged: (v) => edit(() => views[row] = v)),
        btn(Icons.chevron_left, l.shellMoveLeft, left == null ? null : () => edit(() => cols.insert(left, cols.removeAt(col)))),
        btn(Icons.chevron_right, l.shellMoveRight, right == null ? null : () => edit(() => cols.insert(right, cols.removeAt(col)))),
        btn(Icons.remove, l.shellNarrower, alone ? null : () => widen(-step)),
        btn(Icons.add, l.shellWider, alone ? null : () => widen(step)),
        PopupMenuButton<ViewId>(
          tooltip: l.shellAddBelow,
          icon: const Icon(Icons.add_box_outlined, size: 16),
          onSelected: (v) => edit(() => views.insert(row + 1, v)),
          itemBuilder: (_) => [for (final e in menu.entries) PopupMenuItem(value: e.key, height: tok.control, child: Text(e.value))],
        ),
        btn(Icons.close, l.shellRemovePane, cols.length == 1 && views.length == 1 ? null : () => edit(() => views.removeAt(row))),
      ]),
    );
  }
}
