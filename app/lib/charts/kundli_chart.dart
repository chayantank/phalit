import '../l10n/glossary.g.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'chart_data.dart';
import 'chart_geometry.dart';

export 'chart_data.dart';
export 'chart_legend.dart';

/// What was tapped or activated: a house/sign, and the body under the pointer if any.
class ChartHit {
  const ChartHit({required this.house, required this.sign, this.body, this.isOverlay = false, this.varga = 1});
  final int house;

  /// The chart tapped: D[varga] (1 the birth chart; 0 the Bhava Chalit), set by the panel that draws it.
  final int varga;
  final int sign;
  final ChartBody? body;
  final bool isOverlay;

  @override
  String toString() => 'ChartHit(house $house, ${signNames[sign]}, ${body?.abbr})';
}

/// Graha drishti: the houses each planet aspects, counted from its own (BPHS 26.2-5, as content/reference/core.yaml
/// `aspects` and the rules engine have it). Rahu and Ketu are left out: no source for their drishti is in the repo.
const drishti = {
  'sun': [7], 'moon': [7], 'mercury': [7], 'venus': [7], 'mars': [4, 7, 8], 'jupiter': [5, 7, 9], 'saturn': [3, 7, 10],
};

/// Signs a planet in [sign] aspects by [drishti] (none for the nodes and the lagna).
List<int> aspectedSigns(String id, int sign) => [for (final h in drishti[id] ?? const <int>[]) (sign + h - 1) % 12];

/// North, South or East Indian chart. Square; takes the largest square that fits its constraints.
class KundliChart extends StatefulWidget {
  const KundliChart({
    super.key,
    required this.data,
    this.style = ChartStyle.north,
    this.script,
    this.showDegrees = false,
    this.onTap,
    this.selectedHouse,
    this.markerStyle = MarkerStyle.glyphs,
    this.hover,
    this.tooltip,
    this.aspects = false,
  });

  final ChartData data;
  final ChartStyle style;

  /// Label script; null follows the UI language (Devanagari short forms in Hindi).
  final ChartScript? script;
  final bool showDegrees;
  final ValueChanged<ChartHit>? onTap;

  /// House 1..12 to highlight (e.g. the house the Inspector or a side panel shows).
  final int? selectedHouse;

  /// How retrograde is written: the ℞ glyph, a minus prefix (-Sa) or an R suffix (SaR).
  final MarkerStyle markerStyle;

  /// The hovered planet (glossary id), shared with every chart and table: a body under the mouse sets it,
  /// and its label is outlined wherever it is drawn.
  final ValueNotifier<String?>? hover;

  /// The hover text of a body, or null for none.
  final String? Function(ChartBody)? tooltip;

  /// Draw the hovered planet's graha [drishti] lines (D1).
  final bool aspects;

  @override
  State<KundliChart> createState() => _KundliChartState();
}

class _KundliChartState extends State<KundliChart> {
  int? _focusedCell;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    // The theme's text style carries the bundled fallbacks (Devanagari, the ↑ ↓ markers): lib/theme/theme.dart.
    final base = (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(color: tokens.text);
    // the chart's own zoom sizes it: large system text would drop degrees and overflow the houses (W12)
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);
    final hindi = Localizations.maybeLocaleOf(context)?.languageCode == 'hi';
    final script = widget.script ?? chartLabelScript ?? (hindi ? ChartScript.devanagari : ChartScript.latin);
    final l = Localizations.of<L>(context, L); // null in a bare test host: English
    return LayoutBuilder(builder: (context, c) {
      final side = math.min(c.maxWidth.isFinite ? c.maxWidth : 400.0, c.maxHeight.isFinite ? c.maxHeight : 400.0);
      final layout = ChartLayout.compute(
        data: widget.data,
        style: widget.style,
        script: script,
        showDegrees: widget.showDegrees,
        side: side,
        baseStyle: base,
        tokens: tokens,
        markerStyle: widget.markerStyle,
        textScaler: scaler,
        spokenHindi: hindi, // the screen reader speaks the UI language, whatever script the labels use
      );
      final style = switch (widget.style) {
        ChartStyle.north => l?.styleNorth,
        ChartStyle.south => l?.styleSouth,
        ChartStyle.east => l?.styleEast,
      };
      return Semantics(
        container: true,
        label: '${l == null ? '${_styleNames[widget.style]} chart' : l.chartvChartLabel(style!)}'
            '${widget.data.title == null ? '' : ', ${widget.data.title}'}',
        child: SizedBox.square(
          dimension: side,
          child: MouseRegion(
            cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.onTap == null
                  ? null
                  : (d) {
                      final hit = layout.hitTest(d.localPosition);
                      if (hit != null) widget.onTap!(hit);
                    },
              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: Stack(children: [
                  Positioned.fill(
                    child: widget.hover == null
                        ? CustomPaint(painter: _ChartPainter(layout, tokens, _focusedCell, widget.selectedHouse))
                        : ValueListenableBuilder(
                            valueListenable: widget.hover!,
                            builder: (_, id, _) => CustomPaint(
                              painter: _ChartPainter(layout, tokens, _focusedCell, widget.selectedHouse,
                                  hovered: id, aspects: widget.aspects),
                            ),
                          ),
                  ),
                  for (final cell in layout.cells) _focusable(cell),
                  for (final cell in layout.cells)
                    for (final (r, b, overlay) in cell.bodyRects)
                      if (!overlay && planetIds[b.abbr] != null) _hoverable(r, b),
                  for (final cell in layout.cells)
                    if (cell.moreRect != null) _more(cell, script),
                ]),
              ),
            ),
          ),
        ),
      );
    });
  }

  /// The "+N" (or "°") chip of a crowded house: hover or tap lists the bodies it hides (or draws without their
  /// degrees) with their degrees; they stay in the house's Semantics.
  Widget _more(LaidCell cell, ChartScript script) => Positioned.fromRect(
        rect: cell.moreRect!.inflate(2),
        child: Tooltip(
          triggerMode: TooltipTriggerMode.tap,
          message: [
            for (final (b, overlay) in [...cell.hidden, ...cell.undegreed])
              '${overlay ? (script == ChartScript.devanagari ? 'गोचर ' : 'transit ') : ''}'
                      '${b.label(script: script, degrees: true, style: widget.markerStyle)}'
                  .replaceAll('\u2060', ''),
          ].join('\n'),
          child: const SizedBox.expand(),
        ),
      );

  /// A body's label: hovering it sets [KundliChart.hover] and shows its [KundliChart.tooltip].
  Widget _hoverable(Rect r, ChartBody b) {
    final id = planetIds[b.abbr]!, tip = widget.tooltip?.call(b), h = widget.hover;
    return Positioned.fromRect(
      rect: r,
      child: MouseRegion(
        onEnter: h == null ? null : (_) => h.value = id,
        onExit: h == null ? null : (_) => h.value == id ? h.value = null : null,
        child: tip == null ? const SizedBox.expand() : Tooltip(message: tip, child: const SizedBox.expand()),
      ),
    );
  }

  Widget _focusable(LaidCell cell) {
    void activate() => widget.onTap?.call(ChartHit(house: cell.house, sign: cell.sign));
    return Positioned.fromRect(
      // focus stays on the same house when the style changes; with the sign, as a KP house can span two signs
      key: ValueKey((cell.house, cell.sign)),
      rect: cell.bounds,
      child: FocusTraversalOrder(
        order: NumericFocusOrder(cell.house.toDouble()),
        child: FocusableActionDetector(
          onFocusChange: (f) => setState(() {
            if (f) {
              _focusedCell = cell.index;
            } else if (_focusedCell == cell.index) {
              _focusedCell = null;
            }
          }),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => activate())},
          child: Semantics(
            container: true,
            button: widget.onTap != null,
            label: cell.semanticLabel,
            onTap: widget.onTap == null ? null : activate,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

const _styleNames = {ChartStyle.north: 'North Indian', ChartStyle.south: 'South Indian', ChartStyle.east: 'East Indian'};

class LaidCell {
  LaidCell(this.index, this.house, this.sign, this.polygon, this.bounds);
  final int index, house, sign;
  final List<Offset> polygon;
  final Rect bounds;
  late final String semanticLabel;

  /// Label paragraphs (one per column; the outer ring's after them) and where they are painted.
  final List<(TextPainter, Offset)> texts = [];
  TextPainter? number;
  Offset numberAt = Offset.zero;
  Rect? ringBox;
  bool isLagna = false;
  final List<(Rect, ChartBody, bool overlay)> bodyRects = [];

  /// A house too crowded for every label at the minimum size: the "+N" chip and the labels it stands for; or, when
  /// every label fits but not with its degree, the "°" chip (when it fits) and the labels drawn without one.
  Rect? moreRect;
  final List<(ChartBody, bool overlay)> hidden = [], undegreed = [];

  /// The abbreviation size its labels were fitted at.
  double? size;

  /// Moves the labels by [d].
  void shift(Offset d) {
    for (var i = 0; i < texts.length; i++) {
      texts[i] = (texts[i].$1, texts[i].$2 + d);
    }
    for (var i = 0; i < bodyRects.length; i++) {
      bodyRects[i] = (bodyRects[i].$1.shift(d), bodyRects[i].$2, bodyRects[i].$3);
    }
    moreRect = moreRect?.shift(d);
  }
}

/// Pixel layout of a chart: polygons, fitted labels and body hit boxes. Public for tests.
class ChartLayout {
  ChartLayout._(this.style, this.side, this.inner, this.cells);

  final ChartStyle style;
  final double side;

  /// The chart proper; smaller than the square when an outer ring is drawn.
  final Rect inner;
  final List<LaidCell> cells;
  TextPainter? title;
  Offset titleAt = Offset.zero;

  /// Crowding floors: abbreviations never below 11 px (Devanagari 1.08×), degrees never below 11 px either, both
  /// times the text scale. Past them a crowded house's degrees go down to [crowdedDegreeFont]; then it shows "+N"
  /// (its tap lists the rest with their degrees); only a chart too small even for that drops degrees.
  static const minFont = 11.0, minDegreeFont = 11.0, crowdedDegreeFont = 9.0;

  /// Degrees are drawn only on charts at least this wide; they stay in Semantics and the tap result.
  static const degreeMinSide = 260.0;

  /// With u = chart side / 100: abbreviation 4.2u clamped to 12–24 px (Devanagari 1.08×), times the
  /// text scale.
  static double labelSize(double side, TextScaler scaler, ChartScript script) =>
      scaler.scale((side * .042).clamp(12.0, 24.0)) * (script == ChartScript.devanagari ? 1.08 : 1);

  factory ChartLayout.compute({
    required ChartData data,
    required ChartStyle style,
    required double side,
    required TextStyle baseStyle,
    required Tokens tokens,
    ChartScript script = ChartScript.latin,
    bool showDegrees = false,
    MarkerStyle markerStyle = MarkerStyle.glyphs,
    TextScaler textScaler = TextScaler.noScaling,
    bool? spokenHindi,
  }) {
    final hi = spokenHindi ?? script == ChartScript.devanagari; // the houses' Semantics language
    final ringed = style != ChartStyle.north && data.overlay.isNotEmpty;
    final pad = side * .01;
    final innerSide = ringed ? (side - 2 * pad) / (1 + 2 * ringThickness) : side - 2 * pad;
    final inset = (side - innerSide) / 2;
    final inner = Rect.fromLTWH(inset, inset, innerSide, innerSide);
    Offset px(Offset u) => inner.topLeft + u * innerSide;
    Rect pxRect(Rect u) => Rect.fromPoints(px(u.topLeft), px(u.bottomRight));

    final a0 = labelSize(innerSide, textScaler, script);
    final deva = script == ChartScript.devanagari ? 1.08 : 1;
    final labels = _Labels(baseStyle, tokens, script, showDegrees && side >= degreeMinSide, markerStyle,
        floor: textScaler.scale(minFont) * deva, degreeFloor: textScaler.scale(minDegreeFont),
        crowdedDegreeFloor: textScaler.scale(crowdedDegreeFont));
    // One label size per chart: a crowded house keeps its degrees and shrinks; the chart then takes the size the most
    // crowded house needs, but at least 12 px, and a house that needs less still goes down to the floor.
    labels.keep = a0;
    var cells = _cells(data, style, script, labels, a0, px, pxRect, innerSide, baseStyle, tokens, textScaler, ringed, hi);
    final need = cells.map((c) => c.size ?? a0).fold(a0, math.min);
    // at most 20 % smaller than the chart's own size: one crowded house shrinks below that by itself
    final uniform = math.max(need, math.max(textScaler.scale(12) * deva, a0 * .8));
    if (uniform < a0 - .01) {
      labels.keep = uniform;
      cells = _cells(data, style, script, labels, uniform, px, pxRect, innerSide, baseStyle, tokens, textScaler, ringed, hi);
    }
    // labels drawn at the floor in a small chart may run past its edge: kept inside the square, 2 px in
    final square = Rect.fromLTWH(0, 0, side, side).deflate(2);
    for (final c in cells) {
      if (c.texts.isEmpty) continue;
      final r = c.texts.map((x) => x.$2 & x.$1.size).reduce((p, q) => p.expandToInclude(q));
      c.shift(Offset(
        r.left < square.left ? square.left - r.left : math.min(0, square.right - r.right),
        r.top < square.top ? square.top - r.top : math.min(0, square.bottom - r.bottom),
      ));
    }

    final layout = ChartLayout._(style, side, inner, cells);
    final centre = centreRect(style);
    if (data.title != null && centre != null) {
      final box = pxRect(centre).deflate(innerSide * .02);
      final tp = TextPainter(
        text: TextSpan(text: data.title, style: baseStyle.copyWith(fontSize: a0 * .8, color: tokens.muted)),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: box.width);
      layout.title = tp;
      layout.titleAt = box.center - Offset(tp.width / 2, tp.height / 2);
    }
    return layout;
  }

  static List<LaidCell> _cells(ChartData data, ChartStyle style, ChartScript script, _Labels labels, double a0,
      Offset Function(Offset) px, Rect Function(Rect) pxRect, double innerSide, TextStyle baseStyle, Tokens tokens,
      TextScaler textScaler, bool ringed, bool hi) {
    final cells = <LaidCell>[];
    for (final g in chartCells(style)) {
      final north = style == ChartStyle.north;
      final house = north ? g.index : data.houseOfSign(g.index);
      final sign = north ? data.signOfHouse(g.index) : g.index;
      bool here(ChartBody b) => north ? data.houseOf(b) == house : b.sign == sign;

      final poly = [for (final p in g.polygon) px(p)];
      final cell = LaidCell(g.index, house, sign, poly, pxRect(g.bounds));
      cell.isLagna = north ? house == 1 : sign == data.ascendantSign;
      final natal = [if (cell.isLagna) data.ascendant, ...data.bodies.where(here)];
      final overlay = data.overlay.where(here).toList();

      labels.fit(cell, [for (final b in natal) (b, false), if (!ringed) for (final b in overlay) (b, true)],
          [for (final r in g.textBoxes) pxRect(r)], a0, stack: true);
      if (ringed && g.ringBox != null) {
        cell.ringBox = pxRect(g.ringBox!);
        labels.fit(cell, [for (final b in overlay) (b, true)], [cell.ringBox!], a0, stack: false);
      }
      if (g.numberAt != null) {
        // 11 px or 2.6u, whichever is larger, muted
        final tp = TextPainter(
          text: TextSpan(
            text: '${sign + 1}',
            style: baseStyle.copyWith(
                fontSize: textScaler.scale(math.max(11, innerSide * .026)), height: 1, color: tokens.muted),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        cell.number = tp;
        cell.numberAt = px(g.numberAt!) - Offset(tp.width / 2, tp.height / 2);
      }
      cell.semanticLabel = [
        hi ? 'भाव $house' : 'House $house',
        hi ? glossary['rashis']!.values.elementAt(sign).$3 : signNames[sign],
        for (final b in natal) b.spoken(hindi: hi),
        for (final b in overlay) hi ? 'गोचर ${b.spoken(hindi: hi)}' : 'transit ${b.spoken()}',
      ].join(', ');
      cells.add(cell);
    }
    return cells;
  }

  ChartHit? hitTest(Offset p) {
    for (final c in cells) {
      for (final (r, b, overlay) in c.bodyRects) {
        if (r.contains(p)) {
          return ChartHit(house: c.house, sign: c.sign, body: b.abbr == 'As' && !overlay ? null : b, isOverlay: overlay);
        }
      }
    }
    for (final c in cells) {
      if (polygonContains(c.polygon, p) || (c.ringBox?.contains(p) ?? false)) {
        return ChartHit(house: c.house, sign: c.sign);
      }
    }
    return null;
  }
}

/// Builds and fits the body labels of one chart.
class _Labels {
  _Labels(this.base, this.t, this.script, this.degrees, this.markerStyle,
      {required this.floor, required this.degreeFloor, required this.crowdedDegreeFloor});
  final TextStyle base;
  final Tokens t;
  final ChartScript script;
  bool degrees;
  final MarkerStyle markerStyle;
  double floor, degreeFloor;
  final double crowdedDegreeFloor;

  /// The chart's one label size: a house tries it without degrees before shrinking below it; 0 for none.
  double keep = 0;

  /// A lone label too wide for a narrow box (a North side triangle): 1 puts degree and markers under the
  /// abbreviation, 2 each on its own line.
  int split = 0;

  /// "Ju 0°08′ ↑c": abbreviation semibold in the planet colour (lagna 700 in the text colour), degree 0.62× muted,
  /// markers 0.85× bold in the planet colour. Transits: the same sizes in the `transit` colour, the name underlined
  /// (not colour alone; no Latin "t" in a Devanagari chart), degrees at least 11 px. Degrees and markers at least
  /// [degreeFloor]. The "+N" chip: accent, semibold.
  TextSpan label(ChartBody b, bool overlay, double a) {
    if (identical(b.name, _more)) {
      return TextSpan(text: b.abbr, style: TextStyle(fontSize: a, fontWeight: FontWeight.w600, color: t.accent));
    }
    var [name, degree, markers] = b.labelParts(script: script, degrees: degrees, style: markerStyle);
    if (split > 0 && degree.isNotEmpty) degree = '\n${degree.substring(1)}'; // the line break replaces the thin space
    if (split > 1 && markers.isNotEmpty) markers = '\n${markers.substring(1)}';
    if (overlay) {
      return TextSpan(style: TextStyle(color: t.transit), children: [
        TextSpan(
          text: name,
          style: TextStyle(
            fontSize: a,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: t.transit,
          ),
        ),
        if (degree.isNotEmpty)
          TextSpan(text: degree, style: TextStyle(fontSize: math.max(a * .62, math.max(degreeFloor, 11)))),
        if (markers.isNotEmpty) TextSpan(text: markers, style: TextStyle(fontSize: math.max(a * .85, degreeFloor))),
      ]);
    }
    final lagna = b.abbr == 'As';
    final c = lagna ? t.text : t.planet(planetIds[b.abbr] ?? '');
    return TextSpan(children: [
      TextSpan(text: name, style: TextStyle(fontSize: a, fontWeight: lagna ? FontWeight.w700 : FontWeight.w600, color: c)),
      if (degree.isNotEmpty)
        TextSpan(text: degree, style: TextStyle(fontSize: math.max(a * .62, degreeFloor), color: t.muted)),
      if (markers.isNotEmpty)
        TextSpan(text: markers, style: TextStyle(fontSize: math.max(a * .85, degreeFloor), fontWeight: FontWeight.w700, color: c)),
    ]);
  }

  /// Marks the "+N" chip's body (its name is this very string).
  static const _more = '+N chip';

  /// Crowding, never below [floor]: [stack] puts one body per line, up to 4 in one column, 5+ in two, text
  /// shrinking to 0.8×; then more columns down to the floor; then smaller degrees; then the first labels and a "+N"
  /// chip for the rest; only then without degrees. Degrees are never dropped while "+N" can keep them. Otherwise (the
  /// outer ring) the labels flow and wrap between bodies, with the same fallbacks.
  void fit(LaidCell cell, List<(ChartBody, bool)> labels, List<Rect> boxes, double a0, {required bool stack}) {
    if (labels.isEmpty) return;
    final withDegrees = degrees, f = floor, df = degreeFloor;
    try {
      if (keep > 0) {
        floor = math.max(f, keep);
        if (_fit(cell, labels, boxes, a0, stack)) return;
        floor = f;
      }
      if (_fit(cell, labels, boxes, a0, stack)) return;
      // one body alone keeps its degree on a second (third) line before any degree shrinks or goes to a chip
      if (stack && labels.length == 1) {
        for (split = 1; split <= 2; split++) {
          if (_fit(cell, labels, boxes, a0, stack)) return;
        }
        split = 0;
      }
      if (degrees) {
        degreeFloor = crowdedDegreeFloor;
        if (_fit(cell, labels, boxes, a0, stack)) return;
        // every body still shown, without its degree, and a "°" chip that lists them with their degrees
        degrees = false;
        if (_fit(cell, [...labels, (const ChartBody(abbr: '°', sign: 0, name: _more), false)], boxes, a0, stack)) {
          cell.undegreed.addAll(labels);
          return;
        }
        // no room for the chip either: every body still beats its degree (the house's tap lists them with degrees)
        if (_fit(cell, labels, boxes, a0, stack)) {
          cell.undegreed.addAll(labels);
          return;
        }
      }
      // "+N" stands for two or more (a "+1" would take the room of the label it hides); one label at least is shown
      for (var k = labels.length - 2; k >= 1; k--) {
        final more = (ChartBody(abbr: '+${labels.length - k}', sign: 0, name: _more), false);
        if (_fit(cell, [...labels.sublist(0, k), more], boxes, a0, stack)) {
          cell.hidden.addAll(labels.sublist(k));
          return;
        }
      }
      // a chart too small for its labels at the floor: drawn at the floor anyway, in the largest box; one column in a
      // tall box (the side triangles of a small North chart)
      final box = _largest(boxes);
      cell.size = math.min(cell.size ?? floor, floor);
      _put(cell, labels, _columns(labels, floor, box.height > box.width ? 1 : math.min(2, labels.length), double.infinity)!,
          box, floor * .5);
    } finally {
      degrees = withDegrees;
      floor = f;
      degreeFloor = df;
      split = 0;
    }
  }

  static Rect _largest(List<Rect> boxes) => boxes.reduce((x, y) => x.width * x.height >= y.width * y.height ? x : y);

  /// Fits [labels] in one of [boxes] from [a0] down to the floor; false if they do not fit at the floor.
  bool _fit(LaidCell cell, List<(ChartBody, bool)> labels, List<Rect> boxes, double a0, bool stack) {
    final baseCols = stack && labels.length > 4 ? 2 : 1;
    for (var a = math.max(a0, floor);; a = math.max(a * .92, floor)) {
      final colsOptions = !stack || (a >= a0 * .8 - 1e-6 && a > floor)
          ? [baseCols]
          : {baseCols, for (var c = 1; c <= math.min(4, labels.length); c++) c}; // a tall box may take one column
      for (final cols in colsOptions) {
        // flow (the ring) has one box and wraps at its width
        final cs = _columns(labels, a, cols, stack ? double.infinity : boxes.first.width);
        if (cs == null) continue;
        final gap = a * .5;
        final w = cs.fold(-gap, (s, c) => s + c.$1.width + gap);
        final h = cs.fold(0.0, (s, c) => math.max(s, c.$1.height));
        for (final box in boxes) {
          if (w <= box.width - 1 && h <= box.height) {
            cell.size = math.min(cell.size ?? a, a);
            return _put(cell, labels, cs, box, gap);
          }
        }
      }
      if (a <= floor) return false;
    }
  }

  /// Column paragraphs with each label's text range; null when a flowing label is wider than [width].
  List<(TextPainter, List<(int, int)>, int)>? _columns(List<(ChartBody, bool)> labels, double a, int cols, double width) {
    final per = (labels.length / cols).ceil();
    final out = <(TextPainter, List<(int, int)>, int)>[];
    for (var i = 0; i < labels.length; i += per) {
      final part = labels.sublist(i, math.min(i + per, labels.length));
      final spans = <InlineSpan>[];
      final ranges = <(int, int)>[];
      var pos = 0;
      for (final (b, overlay) in part) {
        if (spans.isNotEmpty) {
          spans.add(TextSpan(text: width.isFinite ? ' ' : '\n'));
          pos++;
        }
        final s = label(b, overlay, a);
        final n = s.toPlainText().length;
        if (width.isFinite) {
          // flow wraps only between bodies, so each label alone must fit the width
          final one = TextPainter(text: TextSpan(style: base, children: [s]), textDirection: TextDirection.ltr)..layout();
          if (one.width > width - 1) return null;
        }
        spans.add(s);
        ranges.add((pos, pos + n));
        pos += n;
      }
      out.add((
        TextPainter(
          text: TextSpan(style: base.copyWith(fontSize: a, height: 1.2), children: spans),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout(maxWidth: width),
        ranges,
        i,
      ));
    }
    return out;
  }

  bool _put(LaidCell cell, List<(ChartBody, bool)> labels, List<(TextPainter, List<(int, int)>, int)> columns, Rect box,
      double gap) {
    final w = columns.fold(-gap, (s, c) => s + c.$1.width + gap);
    var x = box.center.dx - w / 2;
    for (final (tp, ranges, first) in columns) {
      final at = Offset(x, box.center.dy - tp.height / 2);
      cell.texts.add((tp, at));
      for (final (k, (s, e)) in ranges.indexed) {
        final rects = tp.getBoxesForSelection(TextSelection(baseOffset: s, extentOffset: e));
        if (rects.isEmpty) continue;
        final r = rects.map((b) => b.toRect()).reduce((p, q) => p.expandToInclude(q));
        final (b, overlay) = labels[first + k];
        if (identical(b.name, _more)) {
          cell.moreRect = r.shift(at);
        } else {
          cell.bodyRects.add((r.shift(at), b, overlay));
        }
      }
      x += tp.width + gap;
    }
    return true;
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.layout, this.t, this.focused, this.selectedHouse, {this.hovered, this.aspects = false});
  final ChartLayout layout;
  final Tokens t;
  final int? focused, selectedHouse;
  final String? hovered;
  final bool aspects;

  /// The hovered planet's label outlined in its colour; with [aspects], its drishti lines from the label's
  /// centre to the aspected houses' centres, 1.5 px in the planet colour at 70 %, with 4 px arrowheads.
  void _hover(Canvas canvas) {
    for (final c in layout.cells) {
      for (final (r, b, overlay) in c.bodyRects) {
        if (overlay || planetIds[b.abbr] != hovered) continue;
        final colour = t.planet(hovered!);
        canvas.drawRRect(RRect.fromRectAndRadius(r.inflate(2), const Radius.circular(3)), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colour);
        if (!aspects) continue;
        final line = Paint()
          ..strokeWidth = 1.5
          ..color = colour.withValues(alpha: .7);
        for (final s in aspectedSigns(hovered!, c.sign)) {
          final to = layout.cells.where((x) => x.sign == s).firstOrNull;
          if (to == null) continue;
          final end = to.polygon.reduce((a, b) => a + b) / to.polygon.length.toDouble();
          final d = end - r.center;
          if (d.distance < 1) continue;
          canvas.drawLine(r.center, end, line);
          final u = d / d.distance, n = Offset(-u.dy, u.dx);
          canvas.drawPath(
              Path()
                ..moveTo(end.dx, end.dy)
                ..lineTo(end.dx - u.dx * 4 + n.dx * 4, end.dy - u.dy * 4 + n.dy * 4)
                ..lineTo(end.dx - u.dx * 4 - n.dx * 4, end.dy - u.dy * 4 - n.dy * 4)
                ..close(),
              Paint()..color = line.color);
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // the chartField, 1 px lineStrong house lines (>= 3:1), a 1.5 px frame
    canvas.drawRect(layout.inner, Paint()..color = t.chartField);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = t.lineStrong;
    for (final c in layout.cells) {
      final path = Path()..addPolygon(c.polygon, true);
      // The lagna house: an 8 % accent tint (and the "As" label); the selected house: selection fill and outline.
      if (c.house == selectedHouse) {
        canvas.drawPath(path, Paint()..color = t.selection);
      } else if (c.isLagna) {
        canvas.drawPath(path, Paint()..color = t.accent.withValues(alpha: .08));
      }
      if (c.index == focused) canvas.drawPath(path, Paint()..color = t.accent.withValues(alpha: .10));
      canvas.drawPath(path, line);
      if (c.ringBox != null) {
        canvas.drawRect(c.ringBox!, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .75
          ..color = t.line);
      }
      // South/East: a double diagonal across the lagna cell's corner (shape, not colour alone).
      if (c.isLagna && layout.style != ChartStyle.north && c.polygon.length == 4) {
        final tl = c.polygon.first, k = layout.inner.width * .06;
        final mark = Paint()
          ..strokeWidth = 1.5
          ..color = t.accent;
        for (final d in [k, k * 1.3]) {
          canvas.drawLine(tl + Offset(0, d), tl + Offset(d, 0), mark);
        }
      }
    }
    canvas.drawRect(layout.inner, line..strokeWidth = 1.5);
    // Selection and focus outlines drawn last so neighbours don't cover them.
    for (final c in layout.cells) {
      if (c.house != selectedHouse && c.index != focused) continue;
      canvas.drawPath(Path()..addPolygon(c.polygon, true), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = c.index == focused ? 2.5 : 2
        ..color = t.accent);
    }
    for (final c in layout.cells) {
      c.number?.paint(canvas, c.numberAt);
      for (final (tp, at) in c.texts) {
        tp.paint(canvas, at);
      }
      if (c.moreRect != null) {
        canvas.drawRRect(RRect.fromRectAndRadius(c.moreRect!.inflate(1.5), const Radius.circular(3)), Paint()
          ..style = PaintingStyle.stroke
          ..color = t.accent);
      }
    }
    layout.title?.paint(canvas, layout.titleAt);
    if (hovered != null) _hover(canvas);
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.layout != layout ||
      old.focused != focused ||
      old.t != t ||
      old.selectedHouse != selectedHouse ||
      old.hovered != hovered ||
      old.aspects != aspects;
}
