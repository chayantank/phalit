import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/glossary.g.dart';
import '../l10n/terms.dart';
import '../theme/theme.dart';
import 'controls.dart';

/// A table column. [numeric]: right-aligned (degrees, dates, scores). [width]: fixed width; needed only for
/// columns whose cells are widgets other than [Text] and [StatusTag] (those are measured like strings).
/// [priority]: when the table is too narrow the highest priority goes first, rightmost first among equals; 0 (the
/// default) is always shown. Give the optional columns 1, 2,.... A fixed-width column's header wraps.
/// [rule]: a hairline on the column's left, full row height (groups such as the KP levels). [fill]: this column takes
/// all the spare width, up to its own again (the others stay at their content width), e.g. the planet table's nakshatra.
class Col {
  const Col(this.label, {this.numeric = false, this.width, this.priority = 0, this.rule = false, this.fill = false});
  final String label;
  final bool numeric, rule, fill;
  final double? width;
  final int priority;
}

/// A table row. Cells are Strings (measured, never wrapped), [Text] (its style over the cell style), a [PlanetCell]
/// or other widgets (e.g. a [StatusTag]); every cell gets the cell style.
/// [strong]: bold (e.g. the running dasha; also say "now" in a cell: never weight or colour alone).
/// [now]: the running row, on the `now` background.
/// [hovered]: drawn as hovered (a highlight shared with other panels); [onHover]: the pointer entered (true) or left.
class DenseRow {
  const DenseRow(this.cells,
      {this.selected = false, this.strong = false, this.now = false, this.hovered = false, this.onTap, this.onHover,
      this.semanticLabel, this.actions, this.onLongPress});
  final List<Object> cells;
  final bool selected, strong, now, hovered;
  final VoidCallback? onTap;

  /// The row's menu on touch (a long-press), e.g. a dasha period's "set the time to its start".
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onHover;

  /// What a screen reader says for the row; defaults to the text cells joined.
  final String? semanticLabel;

  /// The row's buttons other than its tap, for a screen reader (the row speaks as one node, its cells unread).
  final Map<CustomSemanticsAction, VoidCallback>? actions;
}

/// The one data table: sticky header, hairline rows, tabular digits, numeric columns right-aligned, hover and
/// selection, 24 px rows on desktop and 40 on touch. Too narrow, it drops columns by [Col.priority] and says how
/// many in the header ("+2", a tap shows them all); still wider than its box, it scrolls sideways with the first
/// column frozen, a thin scrollbar in its own lane under the rows and a fading › at the right while more is there.
/// Spare width goes to the [Col.fill] columns, or else a little to each. In a bounded height (a pane, a
/// [PanelFrame]) the body scrolls under the header, opened with row [reveal] (the running one) third from the top;
/// in a scrolling list it takes its full height.
///
///   DenseTable(
///     columns: const [Col('Body'), Col('Sign'), Col('Degree', numeric: true)],
///     rows: [for (final p in planets) DenseRow([t.planetAbbr(p.id), t.signAbbr(p.sign), dms(p.lon % 30)])],
///   )
class DenseTable extends StatefulWidget {
  const DenseTable({super.key, required this.columns, required this.rows, this.reveal, this.moreLabel});
  final List<Col> columns;
  final List<DenseRow> rows;
  final int? reveal;

  /// The dropped-columns cue in words ("All columns ›") instead of "+2 ›", for tables read by non-experts.
  final String? moreLabel;

  @override
  State<DenseTable> createState() => _DenseTableState();
}

class _DenseTableState extends State<DenseTable> {
  final _scroll = ScrollController(), _rows = ScrollController();
  bool _all = false; // the user asked for every column

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(DenseTable old) {
    super.didUpdateWidget(old);
    if (old.reveal != widget.reveal) _reveal();
  }

  /// Scrolls the body so row [DenseTable.reveal] is the third one shown.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final i = widget.reveal;
        if (i == null || !mounted || !_rows.hasClients) return;
        final tok = context.tokens;
        final h = tok.touch && widget.rows[i].onTap != null ? tok.control : tok.row;
        _rows.jumpTo(((i - 2) * h).clamp(0, _rows.position.maxScrollExtent));
      });

  @override
  void dispose() {
    _scroll.dispose();
    _rows.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns, rows = widget.rows;
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final cellStyle = tt.bodySmall!, headStyle = tt.labelMedium!, tagStyle = tt.labelSmall!.copyWith(fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    final terms = Terms.of(context);
    final pad = tok.touch ? Space.l : Space.m;
    double measure(String s, TextStyle st) =>
        (TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr, textScaler: scaler)..layout())
            .width;
    double cellWidth(Object c, TextStyle st) => switch (c) {
          String s => measure(s, st),
          Text(:final data?, :final style) => measure(data, st.merge(style)),
          StatusTag(:final text) => measure(text, tagStyle) + 2 * Space.s,
          PlanetCell p => measure(p.text(terms), st.copyWith(fontWeight: FontWeight.w600)),
          NowMark() => measure(L.of(context).now.toLowerCase(), st.copyWith(fontWeight: FontWeight.w600)),
          _ => 0,
        };
    final widths = [
      for (var i = 0; i < columns.length; i++)
        columns[i].width ??
            rows.fold(measure(columns[i].label, headStyle), (w, r) {
              final c = i < r.cells.length ? r.cells[i] : '';
              return math.max(w, cellWidth(c, r.strong ? cellStyle.copyWith(fontWeight: FontWeight.w600) : cellStyle));
            }).ceilToDouble() + 2 * pad,
    ];
    int prio(int i) => columns[i].priority;
    String more(int hidden) => widget.moreLabel == null ? '+$hidden ›' : '${widget.moreLabel} ›';
    // drop order: highest priority first, rightmost first among equals; priority 0 never drops
    final dropOrder = [for (var i = 0; i < columns.length; i++) if (prio(i) > 0) i]
      ..sort((a, b) => prio(a) != prio(b) ? prio(b) - prio(a) : b - a);

    Widget text(Object c, TextStyle st) => switch (c) {
          String s => Text(s, style: st, maxLines: 1, softWrap: false),
          Text(:final data?, :final style) => Text(data, style: st.merge(style), maxLines: 1, softWrap: false),
          Widget w => DefaultTextStyle.merge(style: st, child: w),
          _ => Text('$c', style: st, maxLines: 1, softWrap: false),
        };

    return LayoutBuilder(builder: (context, c) {
      final avail = c.maxWidth.isFinite ? c.maxWidth : double.infinity;
      final shown = List<bool>.filled(columns.length, true);
      var natural = widths.fold(0.0, (a, b) => a + b);
      if (!_all) {
        final cueRoom = measure(more(9), headStyle) + 2 * pad + 1; // the cue needs room too once a column goes
        for (final (k, i) in dropOrder.indexed) {
          if (natural + (k == 0 ? 0 : cueRoom) <= avail) break;
          shown[i] = false;
          natural -= widths[i];
        }
      }
      final hidden = shown.where((s) => !s).length;
      final idx = [for (var i = 0; i < columns.length; i++) if (shown[i]) i];
      final cueWidth = hidden == 0 && !_all ? 0.0 : measure(_all ? '‹' : more(hidden), headStyle) + 2 * pad + 1;
      // spare width: to the fill columns (at most doubling them: a 600 px gap at 1920 loses the row), or else up to
      // 4 * pad more per column; the rest stays empty on the right
      final spare = avail - natural - cueWidth;
      final fills = idx.where((i) => columns[i].fill).length;
      final each = !avail.isFinite || spare <= 0 ? 0.0 : fills > 0 ? spare / fills : math.min(spare / idx.length, 4 * pad);
      double extraOf(int i) => fills == 0 ? each : columns[i].fill ? math.min(each, widths[i]) : 0;

      final width = math.max(natural + idx.fold(0.0, (a, i) => a + extraOf(i)) + cueWidth, avail.isFinite ? avail : 0.0);
      // wider than its box: the first column stays put while the rest scrolls under it
      final scrolls = avail.isFinite && width > avail; // any excess scrolls; a 0.5 px slack overflowed (Dasha preset at 1280)
      final rules = idx.any((i) => columns[i].rule);
      Widget cell(int i, Widget w) {
        final box = SizedBox(
          width: widths[i] + extraOf(i),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Align(alignment: columns[i].numeric ? Alignment.centerRight : Alignment.centerLeft, child: w),
          ),
        );
        return columns[i].rule
            ? DecoratedBox(decoration: BoxDecoration(border: Border(left: BorderSide(color: tok.line))), child: box)
            : box;
      }
      Widget line(List<Widget> cells, Color bg, {Widget? trailing}) {
        // scrolling, the first cell is drawn once: frozen, over an empty slot of its width
        // with rules, every cell takes the row's full height so the rules run unbroken
        Widget row(bool slot) {
          final r = Row(crossAxisAlignment: rules ? CrossAxisAlignment.stretch : CrossAxisAlignment.center, children: [
            for (final (k, i) in idx.indexed) cell(i, slot && k == 0 ? const SizedBox.shrink() : cells[k]),
            ?trailing,
          ]);
          return rules ? IntrinsicHeight(child: r) : r;
        }
        if (!scrolls) return row(false);
        // centred like the frozen cell: a 48 dp touch row is taller than its cells (they sat at its top); the row is as
        // tall as the taller of the two (a phone's first cell can take two lines), the frozen cell's band fills it
        return IntrinsicHeight(
          child: Stack(alignment: AlignmentDirectional.centerStart, children: [
            row(true),
            AnimatedBuilder(
              animation: _scroll,
              builder: (_, child) => Transform.translate(
                  offset: Offset(_scroll.hasClients ? _scroll.offset : 0, 0), child: child),
              child: SizedBox(
                height: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: bg, border: Border(right: BorderSide(color: tok.line))),
                  child: cell(idx.first, cells.first),
                ),
              ),
            ),
          ]),
        );
      }

      // the dropped columns, as a cue in the header: tap to show them all (then the table scrolls)
      final cue = hidden == 0 && !_all
          ? null
          : Tooltip(
              message: [for (var i = 0; i < columns.length; i++) if (!shown[i]) columns[i].label].join(', '),
              child: InkWell(
                onTap: () => setState(() => _all = !_all),
                child: Container(
                  constraints: BoxConstraints(minHeight: tok.control), // a 48 dp target on touch
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  child: Text(_all ? '‹' : more(hidden), style: headStyle.copyWith(color: tok.accent)),
                ),
              ),
            );
      final header = Container(
        constraints: BoxConstraints(minHeight: tok.row + 4),
        decoration: BoxDecoration(color: tok.sunken, border: Border(bottom: BorderSide(color: tok.lineStrong))),
        child: line([
          for (final i in idx)
            Semantics(
              header: true,
              child: columns[i].width == null
                  ? text(columns[i].label, headStyle)
                  : Text(columns[i].label, style: headStyle), // fixed width: wraps rather than overflow
            ),
        ], tok.sunken,
            trailing: cue),
      );
      Widget row(int i) {
        final r = rows[i];
        final st = r.strong ? cellStyle.copyWith(fontWeight: FontWeight.w600) : cellStyle;
        return _Row(
          row: r,
          label: r.semanticLabel ?? r.cells.whereType<String>().join(', '),
          build: (bg) => line([for (final c in idx) text(c < r.cells.length ? r.cells[c] : '', st)], bg),
        );
      }

      final body = c.maxHeight.isFinite
          ? Column(children: [
              header,
              Expanded(child: ListView.builder(controller: _rows, itemCount: rows.length, itemBuilder: (_, i) => row(i))),
            ])
          : Column(mainAxisSize: MainAxisSize.min, children: [header, for (var i = 0; i < rows.length; i++) row(i)]);
      if (!scrolls) return SizedBox(width: width, child: body);
      var acc = 0.0;
      // it scrolls sideways: a thin bar in its own lane under the rows, and a fade with › while more is to the right
      return Stack(children: [
        // the bar ignores the page's insets (the phone's time-pill band): it stays in its lane under the rows, never
        // drawn across one
        MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          child: RawScrollbar(
            controller: _scroll,
            thumbVisibility: true,
            thickness: 3,
            radius: const Radius.circular(2),
            thumbColor: tok.lineStrong,
            child: MediaQuery(
              data: MediaQuery.of(context), // the rows keep the page's insets
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                // touch: it comes to rest with a whole column at the frozen one's edge
                physics: tok.touch ? _SnapPhysics([0, for (final i in idx.skip(1)) acc += widths[i] + extraOf(i)]) : null,
                child: Padding(padding: const EdgeInsets.only(bottom: 6), child: SizedBox(width: width, child: body)),
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 6,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (_, _) {
                final more = !_scroll.hasClients || !_scroll.position.hasContentDimensions
                    ? true
                    : _scroll.position.extentAfter > 1;
                return more
                    ? Container(
                        width: 28,
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [tok.panel.withValues(alpha: 0), tok.panel]),
                        ),
                        child: Icon(Icons.chevron_right, size: 18, color: tok.accent),
                      )
                    : const SizedBox.shrink();
              },
            ),
          ),
        ),
      ]);
    });
  }
}

class _Row extends StatefulWidget {
  const _Row({required this.row, required this.label, required this.build});
  final DenseRow row;
  final String label;

  /// The row's cells on its background (the frozen first cell paints the same one).
  final Widget Function(Color bg) build;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = widget.row;
    final hover = _hover || r.hovered;
    final bg = r.selected ? t.selection : hover ? t.hover : r.now ? t.now : t.panel;
    return Semantics(
      label: widget.label,
      selected: r.selected,
      button: r.onTap != null,
      excludeSemantics: true,
      onTap: r.onTap,
      onLongPress: r.onLongPress,
      customSemanticsActions: r.actions,
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _hover = true);
          r.onHover?.call(true);
        },
        onExit: (_) {
          setState(() => _hover = false);
          r.onHover?.call(false);
        },
        cursor: r.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: r.onTap,
          onLongPress: r.onLongPress,
          child: Container(
            constraints: BoxConstraints(minHeight: t.touch && r.onTap != null ? t.control : t.row), // 48 dp to tap
            decoration: BoxDecoration(
              color: r.selected || hover || r.now ? bg : null,
              border: Border(bottom: BorderSide(color: t.line)),
            ),
            child: widget.build(bg),
          ),
        ),
      ),
    );
  }
}

/// Ends every drag and fling at the stop nearest to where it would have come to rest (column edges).
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics(this.stops, {super.parent});
  final List<double> stops;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(stops, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics p, double velocity) {
    if (p.outOfRange) return super.createBallisticSimulation(p, velocity);
    final aim = p.pixels + velocity * 0.3; // about where a free fling would stop
    final to = stops
        .map((s) => s.clamp(p.minScrollExtent, p.maxScrollExtent))
        .reduce((a, b) => (a - aim).abs() <= (b - aim).abs() ? a : b);
    final tol = toleranceFor(p);
    if ((to - p.pixels).abs() < tol.distance && velocity.abs() < tol.velocity) return null;
    return ScrollSpringSimulation(spring, p.pixels, to, velocity, tolerance: tol);
  }
}

/// The planet under the mouse in any chart or table: every chart outlines it (the Lagna chart draws its
/// drishti) and every [PlanetCell] highlights its name.
final hoveredPlanet = ValueNotifier<String?>(null);

/// One planet in a table cell: the abbreviation, or the [full] name, in the
/// planet colour at [weight] (600; 400 for a lord column), then ℞ / c (Hindi व / अ, as on the charts) at 400 inside
/// the cell, never in their own columns. The nodes are always retrograde, so they get no ℞. Hovering it sets
/// [hoveredPlanet]; while that planet is hovered anywhere, its name is on the hover background. [DenseTable]
/// measures it like text.
class PlanetCell extends StatelessWidget {
  const PlanetCell(this.id,
      {super.key, this.retro = false, this.combust = false, this.full = false, this.weight = FontWeight.w600});
  final String id;
  final bool retro, combust, full;
  final FontWeight weight;

  bool get _retro => retro && id != 'rahu' && id != 'ketu';

  String _marks(Terms t) => [
        if (_retro) t.hindi ? glossary['chart_terms']!['retrograde']!.$5! : '℞',
        if (combust) t.hindi ? glossary['chart_terms']!['combust']!.$5! : 'c',
      ].join(' ');

  /// "Sa ℞", "Mo c", "Ju".
  String text(Terms t) => [full ? t.planet(id) : t.planetAbbr(id), _marks(t)].where((s) => s.isNotEmpty).join(' ');

  @override
  Widget build(BuildContext context) {
    final t = Terms.of(context);
    final tok = context.tokens;
    final marks = _marks(t);
    return MouseRegion(
      onEnter: (_) => hoveredPlanet.value = id,
      onExit: (_) => hoveredPlanet.value == id ? hoveredPlanet.value = null : null,
      child: ValueListenableBuilder(
        valueListenable: hoveredPlanet,
        builder: (context, hovered, _) => Text.rich(
          TextSpan(
            text: full ? t.planet(id) : t.planetAbbr(id),
            children: [if (marks.isNotEmpty) TextSpan(text: ' $marks', style: const TextStyle(fontWeight: FontWeight.w400))],
          ),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          semanticsLabel:
              [t.planet(id), if (_retro) t.term('retrograde'), if (combust) t.term('combust')].join(', '),
          style: DefaultTextStyle.of(context).style.copyWith(
                color: tok.planet(id),
                fontWeight: weight,
                backgroundColor: hovered == id ? tok.hover : null,
              ),
        ),
      ),
    );
  }
}
