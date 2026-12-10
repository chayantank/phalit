/// KP sub-views. Each panel takes the chart input and calls the bridge; no astrology here.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/kp.dart';
import '../../ui/ui.dart';

/// Degrees within the sign; the epsilon matches the engine snapping float noise onto boundaries.
String kdms(double lon) => dms(lon % 30 + 1e-6 / 3600);

/// The time cursor (a Julian day, UT) in the user's home zone.
String utDate(double jd) =>
    zoned(atHome(DateTime.fromMillisecondsSinceEpoch(((jd - 2440587.5) * 86400000).round(), isUtc: true)));

/// Mean nodes always move backwards; only the seven planets get the (R) mark.
bool shownRetro(KpPoint p) => p.retro && p.name != 'rahu' && p.name != 'ketu';

/// Panels side by side (by flex) when wide, stacked in half-width panes and on phones.
Widget panels(List<(int, Widget)> items) => LayoutBuilder(
  builder: (context, c) => c.maxWidth >= 900
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, (f, w)) in items.indexed) ...[
              if (i > 0) const SizedBox(width: Space.m),
              Expanded(flex: f, child: w),
            ],
          ],
        )
      : stack([for (final (_, w) in items) w]),
);

/// Widgets one under the other, [Space.m] apart.
Widget stack(List<Widget> ws) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final (i, w) in ws.indexed) ...[if (i > 0) const SizedBox(height: Space.m), w],
  ],
);

/// A caption under a table (footnotes, legends).
Widget caption(BuildContext context, String s) => Padding(
  padding: const EdgeInsets.all(Space.m),
  child: Text(s, style: Theme.of(context).textTheme.labelSmall),
);

const kpLords = ['sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu'];

/// The width of [span] at the user's text size.
double spanWidth(BuildContext context, InlineSpan span) => (TextPainter(
  text: span,
  textDirection: TextDirection.ltr,
  textScaler: MediaQuery.textScalerOf(context),
)..layout()).width;

double textWidth(BuildContext context, String s, TextStyle st) => spanWidth(context, TextSpan(text: s, style: st));

/// A planet in a KP table: its abbreviation in its colour, semibold, on an 8 % tint of it (a
/// 12 % tint leaves the Sun below 4.5:1 on hover), all the same width so tokens line up in columns.
/// [strong] (no planet in its star): bold with a ● after it. [style]: larger type (the ruling planets).
class PlanetToken extends StatelessWidget {
  const PlanetToken(this.id, {super.key, this.strong = false, this.style});
  final String id;
  final bool strong;
  final TextStyle? style;

  static TextSpan _span(BuildContext context, String id, bool strong, TextStyle? style) {
    final tt = Theme.of(context).textTheme;
    final c = context.tokens.planet(id);
    return TextSpan(
      text: Terms.of(context).planetAbbr(id),
      style: (style ?? tt.bodySmall!).copyWith(color: c, fontWeight: strong ? FontWeight.w800 : FontWeight.w600),
      children: [if (strong) TextSpan(text: '●', style: tt.labelSmall!.copyWith(color: c))],
    );
  }

  /// The widest token (a strong one) in [style]: every token of that style has it.
  static double width(BuildContext context, [TextStyle? style]) =>
      [for (final p in kpLords) spanWidth(context, _span(context, p, true, style))].reduce(math.max).ceilToDouble() +
      2 * Space.s;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.planet(id);
    final name = Terms.of(context).planet(id);
    return Semantics(
      label: strong ? '$name, ${L.of(context).kpStrong}' : name,
      excludeSemantics: true,
      // no alignment box: in a stretched row cell it would take the row's height
      child: SizedBox(
        width: width(context, style),
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(Radii.control)),
          child: Text.rich(_span(context, id, strong, style), maxLines: 1, softWrap: false, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Planets as tokens, wrapping between tokens; a muted – for none.
Widget tokens(BuildContext context, Iterable<String> ids, {Set<String> strong = const {}, TextStyle? style}) =>
    ids.isEmpty
    ? Text('–', style: TextStyle(color: context.tokens.muted))
    : Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        children: [for (final p in ids) PlanetToken(p, strong: strong.contains(p), style: style)],
      );

/// Planet names for a screen reader, strong ones marked; "none" for none.
String said(BuildContext context, Iterable<String> ids, {Set<String> strong = const {}}) {
  final t = Terms.of(context), l = L.of(context);
  return ids.isEmpty
      ? l.kpNone
      : ids.map((p) => strong.contains(p) ? '${t.planet(p)} (${l.kpStrong})' : t.planet(p)).join(', ');
}

/// A table cell at least a control high (28 on desktop, 48 on touch), the content centred with a little room.
Widget roomy(BuildContext context, Widget w) => Container(
  constraints: BoxConstraints(minHeight: context.tokens.control),
  padding: const EdgeInsets.symmetric(vertical: Space.xs),
  alignment: Alignment.centerLeft,
  child: w,
);

/// The width of a house pill (two digits) at the user's text size.
double pillWidth(BuildContext context) =>
    textWidth(context, '12', Theme.of(context).textTheme.labelSmall!).ceilToDouble() + 2 * Space.s;

/// A house number in a KP table: a small sunken pill, all one width so houses line up.
Widget housePill(BuildContext context, int h) {
  final tok = context.tokens;
  return Container(
    width: pillWidth(context),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: tok.sunken,
      border: Border.all(color: tok.line),
      borderRadius: BorderRadius.circular(Radii.control),
    ),
    child: Text('$h', style: Theme.of(context).textTheme.labelSmall!.copyWith(color: tok.text)),
  );
}

/// House pills, wrapping; a muted – for none.
Widget housePills(BuildContext context, Iterable<int> hs) => hs.isEmpty
    ? Text('–', style: TextStyle(color: context.tokens.muted))
    : Wrap(spacing: Space.xs, runSpacing: Space.xs, children: [for (final h in hs) housePill(context, h)]);

/// A phone's sign-and-degree cell: the sign (after the cusp number, [house]), the degree under it in muted type (see
/// [signDegreeCol]).
Widget signOverDegree(BuildContext context, Terms t, KpPoint p, {bool house = false}) {
  final tt = Theme.of(context).textTheme;
  return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('${house ? '${p.house}  ' : ''}${signText(t, p.sign)}', style: tt.bodySmall),
    Text(kdms(p.lon), style: tt.labelSmall!.copyWith(color: context.tokens.muted).merge(tabular)),
  ]);
}

/// The column of [signOverDegree] cells: as wide as the longest sign or degree (widget cells need a fixed width).
/// [house]: the cusp number leads it (a phone's cusp table: one column fewer, so the lords and "+N" fit).
Col signDegreeCol(BuildContext context, Terms t, L l, {bool house = false}) {
  final tt = Theme.of(context).textTheme;
  final pad = context.tokens.touch ? Space.l : Space.m;
  final head = house ? '${l.kpCusp} · ${l.sign}' : l.sign;
  final w = [
    for (var i = 0; i < 12; i++) textWidth(context, '${house ? '12  ' : ''}${signText(t, i)}', tt.bodySmall!),
    textWidth(context, '29°59′59″', tt.labelSmall!),
    textWidth(context, head, tt.labelMedium!),
  ].reduce(math.max);
  return Col(head, width: (w + 2 * pad + 2).ceilToDouble());
}

/// A [DenseTable] column of [PlanetToken]s (widget cells need a fixed width): one token plus padding.
Col lordCol(BuildContext context, String label, {int priority = 0}) {
  final head = textWidth(context, label, Theme.of(context).textTheme.labelMedium!);
  final pad = context.tokens.touch ? Space.l : Space.m;
  return Col(label, width: (math.max(PlanetToken.width(context), head) + 2 * pad + 2).ceilToDouble(), priority: priority);
}

/// The KP first screen under the ruling planets (house significators do not hide in
/// a sub-tab): the KP chart beside the cusps, then the significators (all levels; by house or by planet) beside the
/// planets and the houses each planet signifies. Stacked when narrow.
class KpBoard extends StatefulWidget {
  const KpBoard({super.key, required this.input, this.style = ChartStyle.north});
  final KpInput input;
  final ChartStyle style;

  @override
  State<KpBoard> createState() => _KpBoardState();
}

class _KpBoardState extends State<KpBoard> {
  bool byPlanet = false; // the significators by house (the default) or by planet

  @override
  Widget build(BuildContext context) {
    final input = widget.input, style = widget.style;
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final KpChart c;
    final KpSignificators s;
    try {
      c = kpChart(input: input);
      s = kpSignificators(input: input);
    } catch (e) {
      return ErrorState(e);
    }
    // narrow (a phone): the degree under the sign in one column, so the three lord columns fit without a sideways scroll
    List<Object> lords(KpPoint p, bool narrow) => [
      if (narrow) signOverDegree(context, t, p) else ...[signText(t, p.sign), kdms(p.lon)],
      t.nakshatra(p.nakshatra),
      '${p.pada}',
      for (final x in [p.signLord, p.starLord, p.subLord, p.subsubLord]) PlanetToken(x),
    ];
    List<Col> cols(String first, bool narrow) => [
      Col(first),
      if (narrow) signDegreeCol(context, t, l) else ...[Col(l.sign), Col(l.degree, numeric: true)],
      Col(l.nakshatra, priority: 1),
      Col(l.pada, numeric: true, priority: 2),
      lordCol(context, l.kpSignLord, priority: 3),
      // short headers on a phone: the header, not the token, sets these columns' width
      lordCol(context, narrow ? l.uxvKpStarShort : l.starLord),
      lordCol(context, narrow ? l.uxvKpSubShort : l.subLord),
      lordCol(context, narrow ? l.uxvKpSubSubShort : l.kpSubSubLord),
    ];
    const en = Terms(); // the chart takes English abbreviations and draws Devanagari itself in the Hindi UI
    final data = ChartData(
      ascendantSign: c.cusps[0].sign,
      ascendantDegree: c.cusps[0].lon % 30,
      cuspSigns: [for (final p in c.cusps) p.sign],
      title: input.horary == 0 ? 'KP' : '${l.kpHorary} ${input.horary}',
      bodies: [
        for (final p in c.planets)
          ChartBody(
            abbr: en.planetAbbr(p.name),
            name: t.planet(p.name),
            sign: p.sign,
            house: p.house,
            degree: p.lon % 30,
            states: {if (shownRetro(p)) BodyState.retrograde},
          ),
        if (style != ChartStyle.north)
          for (final p in c.cusps.skip(1))
            ChartBody(abbr: 'C${p.house}', name: l.kpCuspN(p.house), sign: p.sign, degree: p.lon % 30),
      ],
    );
    final retro = t.termAbbr('retrograde');
    final strong = s.strongWithoutTenants.toSet();
    final levels = [l.kpLevel1, l.kpLevel2, l.kpLevel3, l.kpLevel4, l.kpLevel5].take(s.houses.first.levels.length).toList();
    final tt = Theme.of(context).textTheme;
    final pad = tok.touch ? Space.l : Space.m;
    final pillW = pillWidth(context);
    Widget pill(int h) => housePill(context, h);
    final chart = PanelFrame(
      title: input.horary == 0 ? l.kpChartTitle : l.kpHoraryChart(input.horary),
      actions: [ChartLegend(data: data)],
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AspectRatio(aspectRatio: 1, child: KundliChart(data: data, style: style, showDegrees: true)),
        ),
      ),
    );
    final cusps = PanelFrame(
      title: l.kpCuspsPlacidus,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, box) => DenseTable(
          // a phone: the cusp number in the sign column
          columns: box.maxWidth < 560
              ? [signDegreeCol(context, t, l, house: true), ...cols(l.kpCusp, true).skip(2)]
              : cols(l.kpCusp, false),
          rows: [
            for (final p in c.cusps)
              DenseRow(
                box.maxWidth < 560
                    ? [signOverDegree(context, t, p, house: true), ...lords(p, true).skip(1)]
                    : ['${p.house}', ...lords(p, false)],
                semanticLabel: '${l.kpCuspN(p.house)}: ${t.sign(p.sign)} ${kdms(p.lon)}',
              ),
          ],
        ),
      ),
    );
    final planets = PanelFrame(
      title: l.kpPlanets,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(builder: (context, box) => DenseTable(
        columns: [...cols(l.body, box.maxWidth < 560), Col(l.kpHouse, numeric: true)],
        rows: [
          for (final p in c.planets)
            DenseRow(
              [
                Text('${t.planetAbbr(p.name)}${shownRetro(p) ? ' ($retro)' : ''}',
                    style: TextStyle(color: tok.planet(p.name), fontWeight: FontWeight.w600)),
                ...lords(p, box.maxWidth < 560),
                '${p.house}',
              ],
              semanticLabel: '${t.planet(p.name)}${shownRetro(p) ? ', ${t.term('retrograde')}' : ''}',
            ),
        ],
      )),
    );

    // The significators: a first column (house, or planet) and one column per level, each cell the items (planet
    // tokens, or house pills) that signify at that level. Level column i holds k[i] items a line and its header in
    // about two lines; from 2 a line, the column with the most lines widens while the table fits. Still too wide (a
    // phone), it scrolls under the frozen first column.
    Widget levelTable(Col first, double itemW, List<(Object, List<List<Object>>, String)> rows,
        Widget Function(List<Object>) cell) => LayoutBuilder(builder: (context, box) {
      final most = [for (var i = 0; i < levels.length; i++) rows.map((r) => r.$2[i].length).fold(1, math.max)];
      double w(int i, int k) {
        final n = math.min(most[i], k);
        final head = math.max(textWidth(context, levels[i], tt.labelMedium!) * 0.6,
            levels[i].split(' ').map((x) => textWidth(context, x, tt.labelMedium!)).reduce(math.max));
        return (math.max(head, n * itemW + (n - 1) * Space.xs) + 2 * pad).ceilToDouble();
      }
      final k = [for (final n in most) math.min(2, n)];
      double total() => first.width! + [for (var i = 0; i < k.length; i++) w(i, k[i])].reduce((a, b) => a + b);
      int lines(int i) => (most[i] / k[i]).ceil();
      final full = <int>{};
      while (true) {
        final grow = [for (var i = 0; i < k.length; i++) if (k[i] < most[i] && !full.contains(i)) i];
        if (grow.isEmpty) break;
        final i = grow.reduce((a, b) => lines(b) > lines(a) ? b : a);
        k[i]++;
        if (total() > box.maxWidth) {
          k[i]--;
          full.add(i);
        }
      }
      return DenseTable(
        columns: [first, for (var i = 0; i < levels.length; i++) Col(levels[i], width: w(i, k[i]), rule: true)],
        rows: [
          for (final (head, items, said) in rows)
            DenseRow([head, for (final x in items) roomy(context, cell(x))], semanticLabel: said),
        ],
      );
    });
    String levelsSaid(String head, List<String> each) =>
        [head, for (final (i, x) in each.indexed) '${levels[i]}: $x'].join('; ');
    final houseW = (math.max(textWidth(context, l.kpHouse, tt.labelMedium!), textWidth(context, '12', tt.bodySmall!)) +
            2 * pad).ceilToDouble();
    final byHouse = levelTable(Col(l.kpHouse, numeric: true, width: houseW), PlanetToken.width(context), [
      for (final h in s.houses)
        (
          Text('${h.house}', style: const TextStyle(fontWeight: FontWeight.w700)),
          h.levels,
          levelsSaid('${l.kpHouse} ${h.house}', [for (final x in h.levels) said(context, x, strong: strong)]),
        ),
    ], (x) => tokens(context, x.cast<String>(), strong: strong));
    // the same engine table read the other way: the houses each planet signifies, level by level
    List<int> housesAt(String p, int i) => [for (final h in s.houses) if (h.levels[i].contains(p)) h.house];
    final byPlanetTable = levelTable(lordCol(context, l.body), pillW, [
      for (final p in kpLords)
        (
          PlanetToken(p, strong: strong.contains(p)),
          [for (var i = 0; i < levels.length; i++) housesAt(p, i)],
          levelsSaid(said(context, [p], strong: strong), [
            for (var i = 0; i < levels.length; i++)
              housesAt(p, i).isEmpty ? l.kpNone : '${l.houses} ${housesAt(p, i).join(', ')}',
          ]),
        ),
    ], (x) => x.isEmpty
        ? Text('–', style: TextStyle(color: tok.muted))
        : Wrap(spacing: Space.xs, runSpacing: Space.xs, children: [for (final h in x) pill(h as int)]));
    final switcher = Segments(
      value: byPlanet,
      options: {false: l.kpByHouse, true: l.kpByPlanet},
      onChanged: (v) => setState(() => byPlanet = v),
    );
    // on a phone at large text the switch is wider than the title bar: it goes above the table instead
    final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 600;
    final houses = PanelFrame(
      title: l.kpHouseSignificators,
      padding: EdgeInsets.zero,
      actions: [if (!narrow) switcher],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (narrow) Padding(padding: const EdgeInsets.all(Space.s), child: Align(alignment: Alignment.centerLeft, child: switcher)),
          byPlanet ? byPlanetTable : byHouse,
          caption(context, l.kpStrongLegend),
        ],
      ),
    );
    final signifies = PanelFrame(
      title: l.kpPlanetSignifies,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(builder: (context, box) {
            final first = lordCol(context, l.body);
            double fit(int n) => (n * pillW + (n - 1) * Space.xs + 2 * pad).ceilToDouble();
            // 12 slots a line, or 1-6 over 7-12 when that does not fit (phones)
            final slots = fit(12) <= box.maxWidth - first.width! ? 12 : 6;
            return DenseTable(
              columns: [first, Col(l.houses, width: fit(slots))],
              rows: [
                for (final p in s.planets)
                  DenseRow(
                    [
                      PlanetToken(p.planet, strong: strong.contains(p.planet)),
                      // house n always in slot n, so a house reads down the column (sized: the table widens spare cells)
                      roomy(context, SizedBox(
                        width: fit(slots) - 2 * pad,
                        child: Wrap(spacing: Space.xs, runSpacing: Space.xs, children: [
                          for (var h = 1; h <= 12; h++) p.houses.contains(h) ? pill(h) : SizedBox(width: pillW),
                        ]),
                      )),
                    ],
                    semanticLabel: '${said(context, [p.planet], strong: strong)}: ${l.houses} ${p.houses.join(', ')}',
                  ),
              ],
            );
          }),
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: KeyValueList([
              (l.kpActsFor(t.planet('rahu')), Semantics(label: said(context, s.rahuAgents), child: tokens(context, s.rahuAgents))),
              (l.kpActsFor(t.planet('ketu')), Semantics(label: said(context, s.ketuAgents), child: tokens(context, s.ketuAgents))),
            ]),
          ),
        ],
      ),
    );
    // the KP chart beside the cusps first, then the significators beside the planets. Narrow:
    // chart, cusps, significators, planets.
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= 900
          ? stack([
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: chart),
                  const SizedBox(width: Space.m),
                  Expanded(flex: 3, child: cusps),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: houses),
                  const SizedBox(width: Space.m),
                  Expanded(child: stack([planets, signifies])),
                ],
              ),
            ])
          : stack([chart, cusps, houses, planets, signifies]),
    );
  }
}

/// Ruling planets at a moment and place: the ruling set strongest first, large, in full names and
/// planet colours (the answer comes first); under it each component's lord, then the rejected ones
/// with the reason. [below]: the view's settings line. [compact] (a phone): one line of the ruling set; a tap opens the
/// whole card in a sheet.
class KpRulingHero extends StatelessWidget {
  const KpRulingHero({
    super.key,
    required this.jdUt,
    required this.lat,
    required this.lon,
    required this.order,
    required this.aspectMode,
    required this.sunrise,
    this.ayanamsa = 'kp_new',
    this.trueNode = false,
    this.onNow,
    this.below = const [],
    this.compact = false,
  });
  final double jdUt, lat, lon;
  final String order, aspectMode, sunrise, ayanamsa;
  final bool trueNode, compact;

  /// Moves the time cursor to now (the ↻ button); null hides it.
  final VoidCallback? onNow;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final KpRulingPlanets r;
    try {
      r = kpRulingPlanets(jdUt: jdUt, lat: lat, lon: lon, order: order, aspectMode: aspectMode, sunrise: sunrise,
          ayanamsa: ayanamsa, trueNode: trueNode);
    } catch (e) {
      return ErrorState(e);
    }
    String role(String id) => switch (id) {
      'asc_sign' => l.kpSignLordOf(t.planet('lagna')),
      'asc_star' => l.kpStarLordOf(t.planet('lagna')),
      'moon_sign' => l.kpSignLordOf(t.planet('moon')),
      'moon_star' => l.kpStarLordOf(t.planet('moon')),
      _ => l.kpDayLord(kpSunriseLabel(l, sunrise)),
    };
    if (compact) return _line(context, r);
    final big = tt.titleLarge!.copyWith(fontWeight: FontWeight.w600);
    final slot = tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600);
    Widget part(String caption, Widget value, String said) => Semantics(
      label: '$caption: $said',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [Text(caption, style: tt.labelSmall), value],
      ),
    );
    return PanelFrame(
      title: l.kpRulingAt(utDate(jdUt)),
      actions: [
        if (onNow != null)
          IconButton(
            tooltip: l.kpRpNow,
            icon: const Icon(Icons.refresh, size: 18),
            onPressed: onNow,
            visualDensity: VisualDensity.compact,
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          part(
            l.kpRulingStrongestFirst,
            Text.rich(
              TextSpan(children: [
                for (final (i, p) in r.ruling.indexed) ...[
                  if (i > 0) TextSpan(text: ' · ', style: TextStyle(color: tok.muted)),
                  TextSpan(text: t.planet(p), style: TextStyle(color: tok.planet(p))),
                ],
              ]),
              style: big,
            ),
            r.ruling.map(t.planet).join(', '),
          ),
          const SizedBox(height: Space.m),
          Wrap(
            spacing: Space.xxl,
            runSpacing: Space.s,
            children: [
              for (final p in r.parts)
                part(role(p.role), Text(t.planet(p.planet), style: slot.copyWith(color: tok.planet(p.planet))),
                    t.planet(p.planet)),
            ],
          ),
          if (r.rejected.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                '${l.kpRejected}: ${[
                  for (final x in r.rejected)
                    '${t.planetAbbr(x.planet)}: ${x.retrograde ? t.term('retrograde') : l.kpInStarOfRetro(t.planetAbbr(x.starOf!), t.term('retrograde'))}',
                ].join('; ')}',
                style: tt.labelSmall!.copyWith(color: tok.muted),
              ),
            ),
          if (below.isNotEmpty) ...[const SizedBox(height: Space.s), ...below],
        ],
      ),
    );
  }
}

extension on KpRulingHero {
  /// "Ruling  Ma · Ke · Ju  ↻": one 48 dp line; the full card (components, rejected, settings) in a sheet.
  Widget _line(BuildContext context, KpRulingPlanets r) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    void sheet() => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
          child: KpRulingHero(jdUt: jdUt, lat: lat, lon: lon, order: order, aspectMode: aspectMode, sunrise: sunrise,
              ayanamsa: ayanamsa, trueNode: trueNode, below: below),
        ),
      ),
    );
    return Material(
      key: const ValueKey('rpLine'),
      color: tok.sunken,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: tok.line),
        borderRadius: BorderRadius.circular(Radii.panel),
      ),
      child: InkWell(
        onTap: sheet,
        child: Container(
          constraints: BoxConstraints(minHeight: tok.control),
          padding: const EdgeInsets.only(left: Space.m),
          child: Row(
            children: [
              Text(l.chart11Ruling, style: tt.labelMedium!.copyWith(color: tok.muted)),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    for (final (i, p) in r.ruling.indexed) ...[
                      if (i > 0) TextSpan(text: ' · ', style: TextStyle(color: tok.muted)),
                      TextSpan(text: t.planet(p), style: TextStyle(color: tok.planet(p))),
                    ],
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                  semanticsLabel: '${l.chart11Ruling}: ${r.ruling.map(t.planet).join(', ')}',
                ),
              ),
              if (onNow != null)
                IconButton(tooltip: l.kpRpNow, icon: const Icon(Icons.refresh, size: 18), onPressed: onNow),
              Icon(Icons.expand_more, size: 18, color: tok.muted),
              const SizedBox(width: Space.s),
            ],
          ),
        ),
      ),
    );
  }
}

/// A setting KP fixes for itself: the old "uses KP New, Placidus" banner as chips with a lock.
class LockedChip extends StatelessWidget {
  const LockedChip(this.text, {super.key, this.tip});
  final String text;

  /// Why it is fixed (default: KP fixes it).
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    return Tooltip(
      message: tip ?? L.of(context).shellKpFixed,
      child: Container(
        constraints: BoxConstraints(minHeight: tok.control),
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        decoration: BoxDecoration(
          color: tok.sunken,
          border: Border.all(color: tok.line),
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 14, color: tok.muted),
            const SizedBox(width: Space.s),
            Flexible(child: Text(text, style: Theme.of(context).textTheme.labelLarge)),
          ],
        ),
      ),
    );
  }
}

String kpSunriseLabel(L l, String id) => switch (id) {
  'hindu' => l.kpSunriseHindu,
  'astronomical' => l.kpSunriseAstronomical,
  _ => l.shellSunriseCrc,
};
