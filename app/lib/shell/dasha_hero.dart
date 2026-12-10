/// The running Vimshottari dasha: the panel with MD / AD / PD as the hero, and the one-line form for
/// the chart header.
library;

import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../ui/ui.dart';
import '../views/time/time_common.dart' show holdTimeAt, periodMenu;
import 'panels.dart';

/// Vimshottari lords in order and their years (BPHS 46.12-17).
const _order = ['ketu', 'venus', 'sun', 'moon', 'mars', 'rahu', 'jupiter', 'saturn', 'mercury'];
const _years = {
  'ketu': 7,
  'venus': 20,
  'sun': 6,
  'moon': 10,
  'mars': 7,
  'rahu': 18,
  'jupiter': 16,
  'saturn': 19,
  'mercury': 17,
};

typedef Period = ({String lord, double start, double end});

/// The nine sub-periods of [p], from its own lord, each years / 120 of it (BPHS 46). The engine divides the same
/// way for a year of a fixed number of days, which every year option of a chart is, so these match its periods.
List<Period> subPeriods(Period p) {
  final i = _order.indexOf(p.lord);
  var s = p.start;
  return [
    for (var k = 0; k < 9; k++)
      (lord: _order[(i + k) % 9], start: s, end: s += (p.end - p.start) * _years[_order[(i + k) % 9]]! / 120),
  ];
}

/// The maha dasha [k] periods after (before, negative) [md], at [md]'s days per year.
Period mahaAfter(Period md, int k) {
  final perYear = (md.end - md.start) / _years[md.lord]!;
  var p = md;
  for (var n = 0; n != k; n += k.sign) {
    final i = (_order.indexOf(p.lord) + k.sign) % 9;
    final len = _years[_order[i]]! * perYear;
    p = k > 0
        ? (lord: _order[i], start: p.end, end: p.end + len)
        : (lord: _order[i], start: p.start - len, end: p.start);
  }
  return p;
}

Period _period(ChartDashaRow d) => (lord: d.lord, start: d.startJd, end: d.endJd);

/// A date in the chart's zone, as the app writes dates.
String _date(Focused f, double jd) => dmy(atChart(f.engine, f.rec, jd).local);

/// The running Vimshottari periods at the time cursor: the maha, antar and pratyantar lords in their colours (large),
/// a bar of the pratyantar with the days left, then the antardashas of the maha dasha with the running one marked
/// "now". A tap on an antar opens its pratyantars under a path (all maha dashas › maha › antar, each crumb a link;
/// the first lists the maha dashas of the cycle, a tap on one its antars), and a button opens the running antar's.
/// Now jumps to now, ‹ › to the other maha dashas; a row's menu (a long-press on touch; a labelled button on desktop;
/// a screen reader's action) moves the time cursor to its start, with a snackbar to undo it; a hero line selects the period for the Inspector. [DashaPanelState.up] is the phone's Back.
class DashaPanel extends StatefulWidget {
  const DashaPanel(this.f, {super.key});
  final Focused f;

  @override
  State<DashaPanel> createState() => DashaPanelState();
}

class DashaPanelState extends State<DashaPanel> {
  int shift = 0; // maha dashas away from the running one
  Period? antar; // the antar whose pratyantars are listed (a tapped row); null: the antars of the maha
  bool mahas = false; // the list of maha dashas (the top of the path)

  /// One level up the path (pratyantars → antars → maha dashas), as Back does on a phone; false at the top.
  bool up() {
    if (antar == null && mahas) return false;
    setState(() => antar == null ? mahas = true : antar = null);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final n = f.natal;
    final v = n.view;
    final title = t.dasha('vimshottari');
    if (v == null) return PanelFrame(title: title, child: ErrorState(n.error!));
    if (v.dasha.isEmpty) return PanelFrame(title: title, child: EmptyState(l.outsideCycle));
    final run = [for (final d in v.dasha) _period(d)];
    final now = jdFromUtc(f.cursor);
    final levels = ['maha', 'antar', 'pratyantar'];

    final scaler = MediaQuery.textScalerOf(context);
    double w(String s, TextStyle st) => (TextPainter(
      text: TextSpan(text: s, style: st),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout()).width;
    Widget hero(int i, TextStyle style) {
      final p = run[i];
      final dates = i == 2 ? '${_date(f, p.start)} → ${_date(f, p.end)}' : l.shellUntil(_date(f, p.end));
      final name = Text(t.planet(p.lord), style: style.copyWith(color: planetColor(context, p.lord)));
      final word = Text(t.dashaLevel(levels[i]), style: tt.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis);
      // when lord, level and dates do not fit one line (large text, a phone) they take two: the lord and its level, then
      // the dates
      return LayoutBuilder(
        builder: (context, c) {
          final twoLines =
              w(t.planet(p.lord), style) +
                  w(t.dashaLevel(levels[i]), tt.labelSmall!) +
                  w(dates, tt.bodySmall!) +
                  3 * Space.s >
              c.maxWidth;
          return InkWell(
            onTap: f.onSelect == null ? null : () => f.onSelect!((planet: null, house: null, dasha: i, varga: null)),
            child: Container(
              constraints: BoxConstraints(minHeight: tok.touch ? tok.control : 0), // a 48 dp target on touch
              alignment: Alignment.centerLeft,
              child: twoLines
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(spacing: Space.s, crossAxisAlignment: WrapCrossAlignment.end, children: [name, word]),
                        Text(dates, style: tt.bodySmall!.copyWith(color: tok.muted)),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        name,
                        const SizedBox(width: Space.s),
                        Expanded(child: word),
                        // narrow, the level word gives way first, then the start date
                        Expanded(
                          flex: 3,
                          child: Text(
                            dates,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            textAlign: TextAlign.end,
                            style: tt.bodySmall!.copyWith(color: tok.muted),
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      );
    }

    // touch: a 48 dp icon button, so the phone title bar keeps room for its title
    Widget btn(String label, String tip, VoidCallback? on, IconData icon) => tok.touch
        ? IconButton(
            tooltip: tip,
            onPressed: on,
            icon: Icon(icon, size: 20),
            constraints: BoxConstraints.tightFor(width: tok.control, height: tok.control),
            padding: EdgeInsets.zero,
          )
        : Tooltip(
            message: tip,
            child: InkWell(
              onTap: on,
              child: Container(
                constraints: const BoxConstraints(minWidth: 24, minHeight: 20),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: Space.s),
                decoration: BoxDecoration(
                  color: tok.panel,
                  border: Border.all(color: tok.line),
                  borderRadius: BorderRadius.circular(Radii.control),
                ),
                child: Text(
                  label,
                  style: tt.labelSmall!.copyWith(color: on == null ? tok.muted : tok.text, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          );

    final pd = run.last; // the pratyantar (the engine gives all three levels inside the cycle)
    // whole days left in it from the time cursor; when the cursor is not today, the line says from which date (the
    // count was right for the cursor, but read as "left today" after a row moved the cursor)
    final left = (pd.end - now).floor();
    final today = (now - jdFromUtc(DateTime.now().toUtc())).abs() < 1;
    final md = mahaAfter(run[0], shift);
    final jump = f.onCursor;
    // the maha dashas of the cycle, from the one running at birth ([k0] maha dashas from the running one)
    var k0 = 0;
    while (k0 > -9 && mahaAfter(run[0], k0).start > n.rec.jdUt) {
      k0--;
    }
    final cycle = [for (var k = k0; k < k0 + 9; k++) mahaAfter(run[0], k)];
    // [subs] (the maha dashas, or the antars or pratyantars of one), the running one marked; a row opens its
    // sub-periods (named [sub]) with [open], the calendar button moves the time cursor to a period's start. Start and
    // end always show, on a phone too: the running row is marked by its ▸ and highlight, not a "now" column
    Widget table(List<Period> subs, {void Function(Period)? open, String sub = ''}) => LayoutBuilder(builder: (context, box) {
      // narrow (a phone): start over end in one column, so both show beside the lord and the buttons
      final stacked = box.maxWidth < 480;
      final head = '${l.shellStart} / ${l.shellEnd}';
      final datesW = (math.max(w(_date(f, now), tt.bodySmall!), w(head, tt.labelMedium!)) +
              2 * (tok.touch ? Space.l : Space.m) + 2)
          .ceilToDouble();
      return DenseTable(
        reveal: subs.indexWhere((p) => p.start <= now && now < p.end).clamp(0, 8),
        columns: [
          const Col(''),
          Col(l.shellLord),
          if (stacked)
            Col(head, numeric: true, width: datesW)
          else ...[
            Col(l.shellStart, numeric: true),
            Col(l.shellEnd, numeric: true),
          ],
          // touch: no unlabelled icon on every row; the move is in the row's menu
          if (jump != null && !tok.touch) Col('', width: tok.control),
          if (open != null) Col('', width: tok.row),
        ],
        rows: [
          for (final p in subs)
            () {
              final on = p.start <= now && now < p.end;
              final label = l.uxvDashaGoStart(_date(f, p.start));
              // a minute in: exactly at the boundary the period before would still be the running one ("0 days left")
              void go() => holdTimeAt(context, jump!, to: utcFromJd(p.start + 1 / 1440), from: f.cursor,
                  date: _date(f, p.start));
              void menu() => periodMenu(context, '${t.planet(p.lord)} · ${_date(f, p.start)} – ${_date(f, p.end)}', [
                (Icons.event_available_outlined, label, go),
              ]);
              return DenseRow(
                [
                  on ? '▸' : '',
                  PlanetCell(p.lord, full: true),
                  if (stacked)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(_date(f, p.start), style: tt.bodySmall),
                        Text(_date(f, p.end), style: tt.bodySmall!.copyWith(color: tok.muted)),
                      ],
                    )
                  else ...[
                    _date(f, p.start),
                    _date(f, p.end),
                  ],
                  if (jump != null && !tok.touch)
                    IconButton(
                      tooltip: label,
                      onPressed: go,
                      icon: const Icon(Icons.event_available_outlined, size: 18),
                      constraints: BoxConstraints.tightFor(width: tok.control, height: tok.row),
                      padding: EdgeInsets.zero,
                    ),
                  if (open != null) Icon(Icons.chevron_right, size: 18, color: tok.muted),
                ],
                now: on,
                strong: on,
                semanticLabel:
                    '${t.planet(p.lord)} ${_date(f, p.start)} – ${_date(f, p.end)}${on ? ', ${l.now}' : ''}'
                    '${open != null ? ', ${l.dashaTapToOpen(sub)}' : ''}',
                // a pratyantar row has nothing to open: a tap gives its menu too
                onTap: open != null ? () => setState(() => open(p)) : jump != null && tok.touch ? menu : null,
                onLongPress: jump != null && tok.touch ? menu : null,
                actions: jump == null ? null : {CustomSemanticsAction(label: label): go},
              );
            }(),
        ],
      );
    });

    // where the list is: "Maha dashas › Venus mahadasha › Rahu antardasha", every crumb a link to its list (the last,
    // the list shown, in bold). Under it, a button opens the pratyantars of the running antar
    final a = antar;
    Widget crumb(String text, bool here, VoidCallback onTap) => TextButton(
      onPressed: () => setState(onTap),
      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Space.s)),
      child: Text(
        text,
        style: tt.labelMedium!.copyWith(color: here ? tok.text : tok.accent, fontWeight: here ? FontWeight.w600 : null),
      ),
    );
    final trail = Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.s),
      child: Wrap(
        spacing: Space.s,
        runSpacing: Space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            label: l.dashaPath,
            container: true,
            child: Wrap(
              spacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                crumb(l.v102vAllMahas, mahas, () {
                  mahas = true;
                  antar = null;
                }),
                if (!mahas) ...[
                  Text('›', style: tt.labelMedium),
                  crumb('${t.planet(md.lord)} ${t.dashaLevel(levels[0])}', a == null, () => antar = null),
                ],
                if (!mahas && a != null) ...[
                  Text('›', style: tt.labelMedium),
                  crumb('${t.planet(a.lord)} ${t.dashaLevel(levels[1])}', true, () {}),
                ],
              ],
            ),
          ),
          // a button, not a crumb: it jumps to the running antar's pratyantars
          if (!mahas && a == null && shift == 0 && run.length > 1)
            FilledButton.tonalIcon(
              onPressed: () => setState(() => antar = run[1]),
              icon: const Icon(Icons.subdirectory_arrow_right, size: 18),
              label: Text(l.dashaShowSubs(t.dashaLevel(levels[2]), t.planet(run[1].lord))),
            ),
        ],
      ),
    );

    return PanelFrame(
      title: title,
      padding: EdgeInsets.zero,
      onCycle: a == null && !mahas ? (d) => setState(() => shift += d) : null,
      actions: [
        btn(l.now, l.shellJumpToNow, () {
          setState(() {
            shift = 0;
            antar = null;
            mahas = false;
          });
          f.onCursor?.call(DateTime.now().toUtc());
        }, Icons.today),
      ],
      child: minHeight(
        360,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, style) in [tt.titleLarge!, tt.titleMedium!, tt.titleSmall!].take(run.length).indexed)
                    hero(i, style),
                  const SizedBox(height: Space.s),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.control),
                    child: LinearProgressIndicator(
                      value: ((now - pd.start) / (pd.end - pd.start)).clamp(0, 1),
                      minHeight: 6,
                      color: tok.accent,
                      backgroundColor: tok.line,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    today
                        ? l.shellDaysLeft(left, t.planet(pd.lord), t.dashaLevel(levels[run.length - 1]))
                        : l.dashaDaysLeftOn(
                            left,
                            t.planet(pd.lord),
                            t.dashaLevel(levels[run.length - 1]),
                            _date(f, now),
                          ),
                    style: tt.labelSmall,
                  ),
                ],
              ),
            ),
            trail,
            Expanded(
              child: LayoutBuilder(
                // room for two full lists (a tall panel, 1920 px): the pratyantars of the running antar under the
                // antars
                builder: (context, c) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: mahas
                          ? table(cycle, sub: t.dashaLevel(levels[1]), open: (p) {
                              mahas = false;
                              shift = k0 + cycle.indexOf(p);
                            })
                          : a == null
                          ? table(subPeriods(md), sub: t.dashaLevel(levels[2]), open: (p) => antar = p)
                          : table(subPeriods(a)),
                    ),
                    if (!mahas && a == null && shift == 0 && run.length > 1 && c.maxHeight >= 16 * tok.row) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.m),
                        child: SectionHeader(
                          l.shellPeriodsIn(t.dashaLevel(levels[2]), t.planet(run[1].lord), t.dashaLevel(levels[1])),
                        ),
                      ),
                      Expanded(child: table(subPeriods(run[1]))),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The running dasha in one line for the chart header: "Me–Su–Ve to 2027-01-09", in the accent.
class RunningDashaLine extends StatelessWidget {
  const RunningDashaLine(this.f, {super.key});
  final Focused f;

  /// "Me–Su–Ve to 10-01-2027", or empty.
  static String text(BuildContext context, Focused f) {
    final t = Terms.of(context);
    final d = f.natal.view?.dasha ?? const [];
    return d.isEmpty
        ? ''
        : '${dashaChain([for (final p in d) p.lord], t)} ${L.of(context).shellUntil(_date(f.natal, d.last.endJd))}';
  }

  @override
  Widget build(BuildContext context) {
    final s = text(context, f);
    if (s.isEmpty) return const SizedBox.shrink();
    return Text(s, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: context.tokens.accent));
  }
}
