import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart'
    show BodyState, ChartBody, ChartCaption, ChartData, ChartHit, ChartLegend, ChartStyle;
import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../l10n/glossary.g.dart';
import '../settings/profiles.dart';
import '../src/rust/api/strength.dart' show vargasView;
import '../ui/ui.dart';
import 'avakhada_panel.dart';
import 'chart_slot.dart';
import 'format.dart' show planetKeys, offset;

export '../ui/dense_table.dart' show hoveredPlanet;
export 'avakhada_panel.dart';
export 'dasha_hero.dart';

/// An open chart in the workspace. Derived charts (transit) have a parent and follow the time cursor.
class OpenChart {
  OpenChart(this.rec, {this.parent});
  ChartRecord rec;
  final OpenChart? parent;
  int varga = 9; // the second chart
  int focusVarga = 1; // the focus chart: number keys
  ChartStyle style = ChartStyle.north; // F2 / N / S / E keys
}

/// What the Inspector shows: a body ('lagna', 'sun' ...), a house 1-12, or a running dasha level (0 maha ...).
/// [varga]: the chart a house was tapped in (null or 1 the birth chart; [bhavaChalit] the Chalit chart).
typedef Selection = ({String? planet, int? house, int? dasha, int? varga});

/// Everything a panel needs about the focused chart, computed once per build.
class Focused {
  Focused(
    this.chart,
    this.engine,
    this.cursor, {
    this.onCursor,
    this.onHit,
    this.selected,
    this.onSelect,
    this.onChanged,
  }) : profile = _profile(chart) {
    final r = chart.rec;
    final jd = chart.parent != null ? jdFromUtc(cursor) : r.jdUt;
    // every rebuild makes a Focused per open chart (rail, header, panels): the same inputs compute once
    final key = (engine, jd, r.lat, r.lon, profile.ayanamsa, profile.trueNode, jdFromUtc(cursor), profile.year);
    try {
      view = _views[key] ??= engine.compute(
        jd,
        r.lat,
        r.lon,
        ayanamsa: profile.ayanamsa,
        trueNode: profile.trueNode,
        nowJd: jdFromUtc(cursor),
        year: profile.year,
      );
      if (_views.length > 32) _views.remove(_views.keys.first);
    } catch (e) {
      error = '$e';
    }
  }

  static final _views = <Object, ChartView>{};

  static Profile _profile(OpenChart c) => chartProfile((c.parent ?? c).rec);

  final OpenChart chart;
  final Engine engine;
  final DateTime cursor;
  final Profile profile;

  /// Moves the shell's time cursor (views that jump to a period start, KP timing).
  final ValueChanged<DateTime>? onCursor;

  /// A chart was tapped: the shell selects it for the Inspector.
  final void Function(Focused, ChartHit)? onHit;
  final Selection? selected;
  final ValueChanged<Selection>? onSelect;

  /// The panel changed [chart] (style, varga): the shell redraws.
  final VoidCallback? onChanged;
  ChartView? view;
  String? error;

  ChartRecord get rec => chart.rec;
  List<PlanetRow> get rows => [view!.asc, ...view!.planets];

  /// The natal chart behind a derived one (itself for a natal chart): dasha and birth facts come from it.
  late final Focused natal = chart.parent == null
      ? this
      : Focused(
          chart.parent!,
          engine,
          cursor,
          onCursor: onCursor,
          onHit: onHit,
          selected: selected,
          onSelect: onSelect,
        );

  /// The same moment as a transit over this chart (itself for a derived chart).
  late final Focused transit = chart.parent != null ? this : Focused(OpenChart(rec, parent: chart), engine, cursor);
}

/// A glossary name for an engine word given in English ('Navami', 'Monday'); title-cased when not found.
String byEnglish(Terms t, G g, String word) {
  final w = word.toLowerCase().replaceAll('_', ' ').replaceFirst(RegExp(r'^(shukla|sukla|krishna) '), '');
  final key = glossary[g.key]?.entries.where((e) => e.value.$1.toLowerCase() == w || e.key == w).firstOrNull?.key;
  return t.name(g, key ?? word);
}

/// The nakshatra of a sidereal longitude in the UI language (by number: the engine's spellings differ from the
/// glossary's keys, e.g. Ashvini / asvini).
String nakshatraOf(Terms t, double lon) =>
    t.nakshatra(glossary[G.nakshatra.key]!.keys.elementAt((lon % 360 / (360 / 27)).floor()));

/// Sign lords, 0 = Aries (BPHS 3).
const signLords = [
  'mars',
  'venus',
  'mercury',
  'moon',
  'sun',
  'mercury',
  'venus',
  'mars',
  'jupiter',
  'saturn',
  'saturn',
  'jupiter',
];

/// Per-planet colour.
Color planetColor(BuildContext context, String id) => context.tokens.planet(id);

/// The hover text of planet [id] in [f]: sign and degree, sign lord, nakshatra with its lord and sub lord,
/// dignity, and (for a natal chart) where it transits at the time cursor.
String planetTip(BuildContext context, Focused f, String id) {
  final l = L.of(context);
  final t = Terms.of(context);
  final r = f.rows.firstWhere((r) => r.name == id);
  final dig = dignities(f)[id];
  final tr = f.chart.parent != null || f.transit.view == null ? null : f.transit.rows.firstWhere((r) => r.name == id);
  return [
    '${t.planet(id)} · ${t.sign(r.sign)} ${dms(r.lon % 30, seconds: false)}',
    '${l.shellLord}: ${t.planet(signLords[r.sign])}',
    '${l.nakshatra}: ${nakshatraOf(t, r.lon)} ${r.pada} · ${l.starLord}: ${t.planet(r.starLord)} · '
        '${l.subLord}: ${t.planet(r.subLord)}',
    if (dig != null) '${l.strengthDignity}: ${t.term(dig)}',
    if (tr != null) '${l.transit}: ${t.sign(tr.sign)} ${dms(tr.lon % 30, seconds: false)}',
  ].join('\n');
}

/// Varga purposes (BPHS 6), as the Vargas view captions them.
Map<int, String> vargaPurposes(L l) => {
  1: l.strengthPurposeD1,
  2: l.strengthPurposeD2,
  3: l.strengthPurposeD3,
  4: l.strengthPurposeD4,
  7: l.strengthPurposeD7,
  9: l.strengthPurposeD9,
  10: l.strengthPurposeD10,
  12: l.strengthPurposeD12,
  16: l.strengthPurposeD16,
  20: l.strengthPurposeD20,
  24: l.strengthPurposeD24,
  27: l.strengthPurposeD27,
  30: l.strengthPurposeD30,
  40: l.strengthPurposeD40,
  45: l.strengthPurposeD45,
  60: l.strengthPurposeD60,
};

/// A dasha year length as a chip or a value shows it ("Saura"); the picker keeps the day counts.
String yearLabel(L l, Object id) => switch ('$id') {
  'saura' => l.shellYearSauraShort,
  'sidereal' => l.shellYearSiderealShort,
  'sidereal_year' => l.shellYearSiderealYearShort,
  'savana' => l.shellYearSavanaShort,
  final s => optionLabel(l, s),
};

/// "Navamsa (D9)"; "Bhava Chalit" for [bhavaChalit].
String vargaName(Terms t, int n) => n == bhavaChalit ? t.term('bhava_chalit') : '${t.varga(n)} (D$n)';

/// The vargas as ▾ picker entries, found by number and by name in both languages (D9, Navamsa, नवांश).
List<(PanelChoice, VoidCallback)> vargaPicks(BuildContext context, Focused f, ValueChanged<int> set) {
  final t = Terms.of(context);
  final group = L.of(context).vargas;
  return [
    for (final d in vargaChoices)
      (
        PanelChoice(
          vargaName(t, d),
          group: group,
          chip: d == bhavaChalit ? t.term('bhava_chalit') : const {1, 9, 10}.contains(d) ? 'D$d' : null,
          hint: (d == bhavaChalit
                  ? [glossary[G.term.key]!['bhava_chalit']!.$1, glossary[G.term.key]!['bhava_chalit']!.$3]
                  : [glossary[G.varga.key]?['D$d']?.$1, glossary[G.varga.key]?['D$d']?.$3])
              .nonNulls
              .toSet()
              .join(' · '),
        ),
        () {
          set(d);
          f.onChanged?.call();
        },
      ),
  ];
}

/// ‹ › on a chart panel: the previous / next varga.
ValueChanged<int> vargaCycle(Focused f, int n, ValueChanged<int> set) => (d) {
  set(vargaChoices[(vargaChoices.indexOf(n) + d) % vargaChoices.length]);
  f.onChanged?.call();
};

/// The focus chart: D1 or the varga the number keys chose, in the chart's style, as large as its panel allows
///, with the lagna and the settings in a caption under it; a tap selects for the Inspector.
class ChartPanel extends StatelessWidget {
  const ChartPanel(this.f, {super.key, this.d1Only = false});
  final Focused f;

  /// D1 alone, no varga picker, no degrees (सामान्य mode).
  final bool d1Only;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final c = f.chart;
    void set(int n) => c.focusVarga = n;
    final n = d1Only ? 1 : c.focusVarga;
    final legend = _legend(f, n);
    // the legend in the title bar when the pane has room, giving its line to the chart; under the chart in
    // a narrow pane or at large text, where it wraps
    return LayoutBuilder(
      builder: (context, box) {
        final inTitle = legend != null && box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 420;
        return PanelFrame(
          title: c.parent != null ? '${l.transit} · ${vargaName(t, n)}' : vargaName(t, n),
          picks: d1Only ? const [] : vargaPicks(context, f, set),
          onCycle: d1Only ? null : vargaCycle(f, n, set),
          actions: [?(inTitle ? legend : null)],
          child: _chartPage(context, f, n, legend: !inTitle, plain: d1Only),
        );
      },
    );
  }
}

/// The legend of chart [n]: only the markers it shows (D1 and Chalit carry them), or none.
Widget? _legend(Focused f, int n) => f.view == null || (n != 1 && n != bhavaChalit)
    ? null
    : ChartLegend(
        data: ChartData(
          ascendantSign: 0,
          bodies: [for (final m in chartMarks(f)) ChartBody(abbr: '', sign: 0, states: m)],
        ),
      );

/// Chart [n] of [f] with its legend (unless in the title) and caption under it; [zoom]: pinch-zoomable (the pager's
/// page, whose title bar shows only "D9": the caption names the chart). [plain] (सामान्य): no degrees, and the caption
/// only the lagna's sign.
Widget _chartPage(BuildContext context, Focused f, int n,
    {bool legend = true, ValueChanged<bool>? zoom, bool plain = false}) {
  final l = L.of(context);
  final t = Terms.of(context);
  final c = f.chart;
  final p = f.natal.profile;
  final v = f.view;
  final lg = legend ? _legend(f, n) : null;
  // the phone's pager (zoom): its tabs name the chart and the header carries lagna and settings, so only the Chalit
  // note stays under it
  final caption = v == null
      ? const <String>[]
      : zoom != null
      ? [if (n == bhavaChalit) l.shellChalitCaption]
      : plain
      ? ['${t.planet('lagna')} ${t.sign(v.asc.sign)}']
      : [
          if (n == bhavaChalit) l.shellChalitCaption,
          signDms(t, v.asc.lon, seconds: false),
          '${optionLabel(l, p.ayanamsa)} ${dms(v.ayanamsa, seconds: false)}',
          '${optionLabel(l, p.options['node']!)} ☊',
          optionLabel(l, p.options['houses']!),
          switch (c.style) {
            ChartStyle.north => l.styleNorth,
            ChartStyle.south => l.styleSouth,
            _ => l.styleEast,
          },
        ];
  final chart = _chart(context, f, n, degrees: !plain, onTap: f.onHit == null ? null : (h) => f.onHit!(f,
      ChartHit(house: h.house, sign: h.sign, body: h.body, isOverlay: h.isOverlay, varga: n)));
  return _chartOver(zoom == null ? chart : _Zoom(onZoom: zoom, child: chart), [
    if (lg != null)
      Padding(
        padding: const EdgeInsets.only(top: Space.xs),
        child: Center(child: lg),
      ),
    if (caption.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: Space.xs),
        child: ChartCaption([for (final part in caption) (part, null)]),
      ),
  ]);
}

/// Pinch-zoom (1-2.5×) on a chart; a double tap, offered only while zoomed (so a plain tap is not delayed), resets it.
class _Zoom extends StatefulWidget {
  const _Zoom({required this.onZoom, required this.child});
  final ValueChanged<bool> onZoom;
  final Widget child;

  @override
  State<_Zoom> createState() => _ZoomState();
}

class _ZoomState extends State<_Zoom> {
  final _c = TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      final z = _c.value.getMaxScaleOnAxis() > 1.01;
      if (z == _zoomed) return;
      setState(() => _zoomed = z);
      widget.onZoom(z);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTap: _zoomed ? () => _c.value = Matrix4.identity() : null,
    child: InteractiveViewer(
      key: const ValueKey('chartZoom'),
      transformationController: _c,
      minScale: 1,
      maxScale: 2.5,
      // at 1× a one-finger drag belongs to the pager and the page; zoomed, it pans the chart
      panEnabled: _zoomed,
      child: widget.child,
    ),
  );
}

/// The phone's chart card: D1, D9, Chalit and the [pinned] vargas as pages to swipe, named by tabs in the title bar
/// (the page indicator); + pins or unpins vargas ([onPin]). Pages build as they come into view; the card takes the
/// shown page's height. A pinch zooms the chart (the swipe waits while zoomed).
class ChartPager extends StatefulWidget {
  const ChartPager(this.f, {super.key, this.pinned = const [], this.onPin, this.d1Only = false});
  final Focused f;

  /// D1 alone, no pages or tabs, no degrees (सामान्य mode).
  final bool d1Only;
  final List<int> pinned;
  final ValueChanged<List<int>>? onPin;

  static const base = [1, 9, bhavaChalit];

  @override
  State<ChartPager> createState() => _ChartPagerState();
}

class _ChartPagerState extends State<ChartPager> {
  late final PageController _pc = PageController(initialPage: math.max(0, _pages.indexOf(widget.f.chart.focusVarga)));
  late int _page = _pc.initialPage;
  final _heights = <int, double>{};
  bool _zoomed = false;

  List<int> get _pages => widget.d1Only ? const [1] : [...ChartPager.base, for (final d in widget.pinned) if (!ChartPager.base.contains(d)) d];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _shown(int i) {
    setState(() => _page = i);
    // the number keys, the Inspector and the landscape chart follow the page
    widget.f.chart.focusVarga = _pages[i];
    widget.f.onChanged?.call();
  }

  Future<void> _pin() async {
    final t = Terms.of(context);
    final on = {...widget.pinned};
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, again) => AlertDialog(
          title: Text(L.of(ctx).chart11PinVargas),
          contentPadding: const EdgeInsets.symmetric(vertical: Space.m),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final d in vargaChoices)
                  if (!ChartPager.base.contains(d))
                    CheckboxListTile(
                      value: on.contains(d),
                      title: Text(vargaName(t, d)),
                      onChanged: (v) => again(() => v! ? on.add(d) : on.remove(d)),
                    ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).okButtonLabel)),
          ],
        ),
      ),
    );
    if (!mounted) return;
    final next = [for (final d in vargaChoices) if (on.contains(d)) d];
    if (next.join() == widget.pinned.join()) return;
    final keep = _pages[_page];
    widget.onPin?.call(next);
    // stay on the chart shown (back to D1 if it was unpinned)
    final i = math.max(0, [...ChartPager.base, ...next].indexOf(keep));
    if (_pc.hasClients) _pc.jumpToPage(i);
    if (i != _page) _shown(i);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final pages = _pages;
    if (_page >= pages.length) _page = pages.length - 1;
    String tab(int d) => d == bhavaChalit ? t.termAbbr('bhava_chalit') : 'D$d';
    return LayoutBuilder(
      builder: (context, box) {
        // until a page is measured: a square of the width and the legend line
        final h = _heights[_page] ?? box.maxWidth + MediaQuery.textScalerOf(context).scale(32);
        return PanelFrame(
          key: const ValueKey('chartPager'),
          title: widget.f.chart.parent != null
              ? '${l.transit} · ${vargaName(t, pages[_page])}'
              : vargaName(t, pages[_page]),
          tabs: pages.length < 2 ? null : [for (final d in pages) tab(d)],
          tab: _page,
          onTab: (i) => _pc.hasClients ? _pc.animateToPage(i, duration: Durations.medium2, curve: Curves.easeOut) : null,
          actions: [
            if (widget.onPin != null)
              IconButton(
                tooltip: l.chart11PinVargas,
                onPressed: _pin,
                icon: const Icon(Icons.add, size: 18),
              ),
          ],
          padding: EdgeInsets.zero,
          child: AnimatedSize(
            duration: Durations.short4,
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: h,
              child: PageView.builder(
                controller: _pc,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: pages.length,
                onPageChanged: _shown,
                itemBuilder: (context, i) => Semantics(
                  label: vargaName(t, pages[i]),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: _Measure(
                      onHeight: (v) {
                        if (mounted && _heights[i] != v) setState(() => _heights[i] = v);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m),
                        child: _chartPage(context, widget.f, pages[i], plain: widget.d1Only,
                            zoom: (z) => setState(() => _zoomed = z)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Reports its child's laid-out height after the frame (the pager sizes itself to the page shown).
class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasure r) => r.onHeight = onHeight;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);
  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h == _last) return;
    _last = h;
    SchedulerBinding.instance.addPostFrameCallback((_) => onHeight(h));
  }
}

/// The planets in one line under the phone's chart: each one's glyph in its colour, sign and degree; it scrolls
/// sideways, and a tap opens that planet in the Inspector. [plain] (सामान्य): the planet's full name and its sign.
class PlanetStrip extends StatelessWidget {
  const PlanetStrip(this.f, {super.key, this.plain = false});
  final Focused f;
  final bool plain;

  /// Its height at the text size (the shell pins it at this extent).
  static double extent(BuildContext context) =>
      math.max(context.tokens.control, MediaQuery.textScalerOf(context).scale(16) * 1.5 + 2 * Space.s);

  @override
  Widget build(BuildContext context) {
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final rows = f.view == null ? const <PlanetRow>[] : f.rows;
    return Material(
      key: const ValueKey('planetStrip'),
      color: tok.panel,
      shape: Border(bottom: BorderSide(color: tok.line), top: BorderSide(color: tok.line)),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        children: [
          for (final r in rows)
            InkWell(
              onTap: f.onSelect == null ? null : () => f.onSelect!((planet: r.name, house: null, dasha: null, varga: null)),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: Space.s),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: plain ? t.planet(r.name) : t.planetAbbr(r.name),
                        style: TextStyle(color: planetColor(context, r.name), fontWeight: FontWeight.w700),
                      ),
                      if (r.retro) TextSpan(text: '℞', style: TextStyle(color: tok.muted)),
                      TextSpan(text: ' ${plain ? t.sign(r.sign) : signDms(t, r.lon, seconds: false)}'),
                    ],
                  ),
                  style: tt.bodySmall!.merge(tabular),
                  semanticsLabel: '${t.planet(r.name)} ${t.sign(r.sign)}${plain ? '' : ' ${dms(r.lon % 30, seconds: false)}'}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// [chart] over [below]: in a docked pane the chart is the largest square the height leaves, with [below] right under
/// it; a square of the width in a list.
Widget _chartOver(Widget chart, List<Widget> below) => LayoutBuilder(
  builder: (context, c) => c.maxHeight.isFinite
      ? minHeight(
          200,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(child: chart),
              ...below,
            ],
          ),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [chart, ...below],
        ),
);

/// D[n] of [f] (its own positions for D1; the Bhava Chalit chart for [bhavaChalit]), or why it cannot be drawn.
Widget _chart(BuildContext context, Focused f, int n,
    {ValueChanged<ChartHit>? onTap, Focused? overlay, bool degrees = true}) {
  if (f.view == null) return ErrorState(f.error!);
  final t = Terms.of(context);
  final lons = [for (final r in f.rows) r.lon];
  if (n == bhavaChalit) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: buildChart(
        context,
        title: t.termAbbr('bhava_chalit'),
        lons: lons,
        retro: [for (final r in f.rows) r.retro],
        marks: chartMarks(f),
        style: f.chart.style,
        onTap: onTap,
        selectedHouse: f.selected?.house,
        hover: hoveredPlanet,
        tooltip: (id) => planetTip(context, f, id),
        bhavas: [for (final r in f.rows) r.bhava],
        madhyaSigns: [for (final m in f.view!.madhyas) m ~/ 30 % 12],
      ),
    );
  }
  try {
    final signs = n == 1 ? null : f.engine.vargaSigns(lons, n);
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: buildChart(
        context,
        title: 'D$n ${t.varga(n)}',
        lons: lons,
        signs: signs,
        retro: [for (final r in f.rows) r.retro],
        marks: n == 1 ? chartMarks(f) : null,
        style: f.chart.style,
        onTap: onTap,
        selectedHouse: f.selected?.house,
        overlay: overlay?.view == null ? null : [for (final r in overlay!.rows.skip(1)) r.lon],
        hover: hoveredPlanet,
        tooltip: n == 1 && degrees ? (id) => planetTip(context, f, id) : null,
        aspects: n == 1,
        degrees: degrees,
      ),
    );
  } catch (e) {
    return ErrorState(e);
  }
}

/// Charts drawn side by side by Compare: [overlay]'s bodies in [f]'s houses (bi-wheel), or none.
Widget chartOf(BuildContext context, Focused f, {Focused? overlay}) => _chart(context, f, 1, overlay: overlay);

/// The Bhava Chalit chart among the chart choices (a number no varga has): planets by Sripati bhava, not by sign.
const bhavaChalit = 0;

/// The chart choices of the chart panels (▾ and ‹ ›): the 16 vargas, then the Bhava Chalit chart.
const vargaChoices = [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60, bhavaChalit];

/// The second chart (default D9), any varga: the chart, its purpose, and a chip per varga.
class VargaPanel extends StatelessWidget {
  const VargaPanel(this.f, {super.key, this.chips = true});
  final Focused f;

  /// The D-chips under the chart; without them (Classic's short column) the title's ▾ and ‹ › pick the varga.
  final bool chips;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final n = f.chart.varga;
    void set(int d) {
      f.chart.varga = d;
      f.onChanged?.call();
    }

    Widget chip(int d) => Semantics(
      button: true,
      selected: d == n,
      label: vargaName(t, d),
      child: InkWell(
        onTap: () => set(d),
        borderRadius: BorderRadius.circular(Radii.control),
        child: Container(
          constraints: BoxConstraints(minWidth: 32, minHeight: tok.touch ? tok.control : 20),
          padding: const EdgeInsets.symmetric(horizontal: Space.s),
          decoration: BoxDecoration(
            color: d == n ? tok.selection : tok.panel,
            border: Border.all(color: d == n ? tok.accent : tok.line),
            borderRadius: BorderRadius.circular(Radii.control),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: ExcludeSemantics(
              child: Text(
                d == bhavaChalit ? t.termAbbr('bhava_chalit') : 'D$d',
                style: tt.labelSmall!.copyWith(
                  color: d == n ? tok.text : tok.muted,
                  fontWeight: d == n ? FontWeight.w600 : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return PanelFrame(
      title: vargaName(t, n),
      picks: vargaPicks(context, f, (d) => f.chart.varga = d),
      onCycle: vargaCycle(f, n, (d) => f.chart.varga = d),
      child: _chartOver(_chart(context, f, n), [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s),
          child: Text(
            n == bhavaChalit ? l.shellChalitCaption : 'D$n · ${vargaPurposes(l)[n] ?? ''}',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelSmall,
          ),
        ),
        // every varga in reach; on touch the 48 dp chips would take three rows and
        // squeeze the chart, so there they scroll in one row
        if (!chips)
          const SizedBox.shrink()
        else if (context.tokens.touch)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(spacing: Space.s, children: [for (final d in vargaChoices) chip(d)]),
          )
        else
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            alignment: WrapAlignment.center,
            children: [for (final d in vargaChoices) chip(d)],
          ),
      ]),
    );
  }
}

final _dignityMemo = <String, Map<String, String>>{};

/// D1 dignity of the seven planets (BPHS 3, the engine's Vargas call in this chart's ayanamsa and node; a planet the
/// two charts put in different signs, within a hair of a boundary, gets none), or none when the engine cannot say.
Map<String, String> dignities(Focused f) {
  final v = f.view!;
  final p = f.profile;
  final key = '${v.jdUt} ${f.rec.lat} ${f.rec.lon} ${p.ayanamsa} ${p.trueNode}';
  if (_dignityMemo.length > 8) _dignityMemo.clear();
  return _dignityMemo[key] ??= () {
    try {
      final sign = {for (final r in f.rows) r.name: r.sign};
      final d1 = vargasView(
        jdUt: v.jdUt,
        lat: f.rec.lat,
        lon: f.rec.lon,
        d2: 'bphs',
        d3: 'bphs',
        d60: 'bphs',
        ayanamsa: p.ayanamsa,
        trueNode: p.trueNode,
      ).charts.firstWhere((c) => c.n == 1);
      return {
        for (final r in d1.rows)
          if (r.dignity != null && r.sign == sign[r.body]) r.body: r.dignity!,
      };
    } catch (_) {
      return <String, String>{};
    }
  }();
}

/// D1 chart markers per row of [f] (lagna first, empty): ℞ (not the nodes), combust, exalted / debilitated, own sign
/// (own or moolatrikona), vargottama (the same sign in D9).
List<Set<BodyState>> chartMarks(Focused f) {
  final rows = f.rows;
  final dig = dignities(f);
  List<int>? d9;
  try {
    d9 = f.engine.vargaSigns([for (final r in rows) r.lon], 9);
  } catch (_) {}
  return [
    for (final (i, r) in rows.indexed)
      i == 0
          ? const <BodyState>{}
          : {
              if (r.retro && i < 8) BodyState.retrograde,
              if (r.combust) BodyState.combust,
              if (dig[r.name] == 'exalted') BodyState.exalted,
              if (dig[r.name] == 'debilitated') BodyState.debilitated,
              if (dig[r.name] == 'own' || dig[r.name] == 'moolatrikona') BodyState.ownSign,
              if (d9 != null && d9[i] == r.lon ~/ 30 % 12) BodyState.vargottama,
            },
  ];
}

/// Planet table: Pl Sign Degree Nak Pa NL SL Dignity H. The Pl cell carries ℞
/// and c ([PlanetCell]); the lords are planet-coloured at 400. Dignity is a short plain word (the glossary's
/// abbreviation), coloured only when strong (exalted, moolatrikona, own) or weak (debilitated, enemy), blank for the
/// nodes. Signs are spelled out in Hindi (the abbreviations are not words). The nakshatra takes the spare width.
/// Narrow, it drops Dignity, Pa, SL ... (DenseTable). Tapping a row selects the body.
class PositionsPanel extends StatelessWidget {
  const PositionsPanel(this.f, {super.key, this.housesFrom, this.title});
  final Focused f;

  /// Lagna sign the houses count from (the natal one for transits); default the chart's own.
  final int? housesFrom;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    Widget frame(Widget child) => PanelFrame(title: title ?? l.shellPlanets, padding: EdgeInsets.zero, child: child);
    if (f.view == null) return frame(ErrorState(f.error!));
    final asc = housesFrom ?? f.view!.asc.sign;
    // A Placidus profile (KP) shows Placidus houses, a Sripati one Sripati bhavas (the engine's, Raman Manual ch. X);
    // transits count whole signs from the natal lagna.
    final houses = f.profile.options['houses'];
    final sripati = housesFrom == null && houses == 'sripati';
    Map<String, int>? placidus;
    if (housesFrom == null && houses == 'placidus') {
      try {
        placidus = f.engine.placidusHouses(f.rec.jdUt, f.rec.lat, f.rec.lon);
      } catch (e) {
        return frame(ErrorState(e));
      }
    }
    final dig = dignities(f);
    final tok = context.tokens;
    return frame(DenseTable(
        columns: [
          Col(l.shellColPl),
          Col(l.sign),
          Col(l.degree, numeric: true),
          Col(l.nakshatra, priority: 1, fill: true),
          Col(l.shellColPa, numeric: true, priority: 2),
          Col(l.uxAColNl, priority: 1),
          Col(l.uxAColSl, priority: 2),
          Col(l.strengthDignity, priority: 4),
          Col(
            placidus == null && !sripati ? l.shellColH : '${l.shellColH} (${optionLabel(l, houses!)})',
            numeric: true,
            priority: 1,
          ),
        ],
        rows: [
          for (final r in f.rows)
            DenseRow(
              [
                PlanetCell(r.name, retro: r.retro, combust: r.combust),
                signText(t, r.sign),
                dms(r.lon % 30),
                nakshatraOf(t, r.lon),
                '${r.pada}',
                PlanetCell(r.starLord, weight: FontWeight.w400),
                PlanetCell(r.subLord, weight: FontWeight.w400),
                switch (dig[r.name]) {
                  null => '',
                  final d => Text(
                    t.termAbbr(d),
                    style: TextStyle(
                      color: switch (d) {
                        'exalted' || 'moolatrikona' || 'own' => tok.fg(Tone.good),
                        'debilitated' || 'enemy' || 'great_enemy' => tok.fg(Tone.bad),
                        _ => tok.muted,
                      },
                    ),
                  ),
                },
                '${placidus?[r.name] ?? (sripati ? r.bhava : (r.sign - asc) % 12 + 1)}',
              ],
              // "लग्न 5°10′55″ सिंह, मघा 2": the row in the UI language
              semanticLabel: [
                t.planet(r.name),
                if (r.retro && r.name != 'rahu' && r.name != 'ketu') t.term('retrograde'),
                if (r.combust) t.term('combust'),
                '${dms(r.lon % 30)} ${t.sign(r.sign)}',
                '${nakshatraOf(t, r.lon)} ${r.pada}',
              ].join(', '),
              selected: f.selected?.planet == r.name,
              onTap: f.onSelect == null ? null : () => f.onSelect!((planet: r.name, house: null, dasha: null, varga: null)),
            ),
        ],
      ));
  }
}

/// The natal D1 with the transits at the time cursor in its houses (one chart, transit labels
/// italic and prefixed t), and the cursor's moment under it.
class TransitChartPanel extends StatelessWidget {
  const TransitChartPanel(this.f, {super.key});
  final Focused f;

  @override
  Widget build(BuildContext context) {
    final n = f.natal;
    return PanelFrame(
      title: L.of(context).timeNatalTransit,
      child: _chartOver(chartOf(context, n, overlay: n.transit), [
        Padding(
          padding: const EdgeInsets.only(top: Space.xs),
          child: ChartCaption([('${L.of(context).transit} ${zoned(atHome(f.cursor))}', null)]),
        ),
      ]),
    );
  }
}

/// Transit positions at the time cursor, houses counted from the natal lagna.
class TransitPanel extends StatelessWidget {
  const TransitPanel(this.f, {super.key});
  final Focused f;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final n = f.natal;
    final title = '${l.transit} ${zoned(atHome(f.cursor))}';
    if (n.view == null) return PanelFrame(title: title, child: ErrorState(n.error!));
    return PositionsPanel(f.transit, housesFrom: n.view!.asc.sign, title: title);
  }
}

/// Birth panchangs computed, by engine and inputs (a birth's panchang never changes).
final _birthPanchang = <Object, BirthPanchang>{};

/// Birth facts in three tabs: Avakhada, the birth panchang, and the birth data (clock time, place, zone,
/// UT, ayanamsa, accuracy), each as two key / value columns.
class FactsPanel extends StatefulWidget {
  const FactsPanel(this.f, {super.key});
  final Focused f;

  @override
  State<FactsPanel> createState() => _FactsPanelState();
}

class _FactsPanelState extends State<FactsPanel> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final f = widget.f.natal;
    final r = f.rec;
    List<(String, Object)> pairs;
    if (tab == 0) {
      return _frame(l, AvakhadaTable(f));
    } else if (tab == 1) {
      try {
        final key = (f.engine, r.jdUt, r.lat, r.lon, r.utcOffsetS, f.profile.sunrise, f.profile.ayanamsa);
        if (_birthPanchang.length > 32) _birthPanchang.clear();
        // once per chart and option, not on every rebuild (the time cursor's ticks redraw this panel)
        final p = _birthPanchang[key] ??=
            f.engine.panchang(r.jdUt, r.lat, r.lon, r.utcOffsetS, f.profile.sunrise, ayanamsa: f.profile.ayanamsa);
        String local(double jd) => hhmm(utcFromJd(jd).add(Duration(seconds: r.utcOffsetS)));
        pairs = [
          (l.shellWeekday, byEnglish(t, G.vara, p.vara)),
          (l.shellTithi, '${t.paksha(p.paksha)} ${byEnglish(t, G.tithi, p.tithi)}'),
          (l.nakshatra, byEnglish(t, G.nakshatra, p.nakshatra)),
          (l.yoga, byEnglish(t, G.yoga, p.yoga)),
          (l.karana, byEnglish(t, G.karana, p.karana)),
          (l.sunrise, local(p.sunriseJd)),
          (l.sunset, local(p.sunsetJd)),
        ];
      } catch (e) {
        return _frame(l, ErrorState(e));
      }
    } else {
      pairs = [
        (l.localTime, '${birthText(r, weekday: t)}  UTC${offset(r.utcOffsetS)}'),
        (l.place, placeTextOf(t, r)),
        (l.shellCoordinates, latLon(r.lat, r.lon)),
        ('UT', '${dateTime(utcFromJd(r.jdUt))}  JD ${r.jdUt.toStringAsFixed(5)}'),
        if (f.view != null) (l.ayanamsa, '${optionLabel(l, f.profile.ayanamsa)} ${dms(f.view!.ayanamsa)}'),
        (l.accuracy, accuracyText(l, r)),
      ];
    }
    return _frame(l, SingleChildScrollView(child: tab == 2 ? KeyValueList(pairs) : TwoColumns(pairs)));
  }

  Widget _frame(L l, Widget child) => PanelFrame(
    title: l.birthFacts,
    tabs: [l.shellAvakhada, l.panchang, l.shellBirth],
    tab: tab,
    onTab: (i) => setState(() => tab = i),
    child: child,
  );
}

/// Key / value pairs in two columns side by side (the first half left).
class TwoColumns extends StatelessWidget {
  const TwoColumns(this.pairs, {super.key});
  final List<(String, Object)> pairs;

  @override
  Widget build(BuildContext context) {
    final half = (pairs.length + 1) ~/ 2;
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth < 360
          ? KeyValueList(pairs) // too narrow for two: one column
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: KeyValueList(pairs.sublist(0, half))),
                const SizedBox(width: Space.xl),
                Expanded(child: KeyValueList(pairs.sublist(half))),
              ],
            ),
    );
  }
}

/// 26.9124° N, 75.7873° E
String latLon(double lat, double lon) =>
    '${lat.abs().toStringAsFixed(4)}° ${lat < 0 ? 'S' : 'N'}, ${lon.abs().toStringAsFixed(4)}° ${lon < 0 ? 'W' : 'E'}';

/// "B ±10 min" (the rectification grade), or "-".
String accuracyText(L l, ChartRecord r) =>
    '${r.accuracy ?? '-'}${r.uncertaintyMin != null ? ' ±${r.uncertaintyMin} ${l.shellMinutes}' : ''}';

/// Planet id of a chart label ('Su' -> 'sun').
String? planetOfAbbr(String? abbr) => abbr == null ? null : planetKeys.elementAtOrNull(latinAbbr.indexOf(abbr));
