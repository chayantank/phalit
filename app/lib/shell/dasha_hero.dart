/// The running Vimshottari dasha: the panel with MD / AD / PD as the hero, and the one-line form for
/// the chart header.
library;

import 'package:material_ui/material_ui.dart';

import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../ui/ui.dart';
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
/// "now" (L+ shows the pratyantars of the running antar instead). Nw jumps to now, ‹ › to the other maha dashas;
/// a row moves the time cursor to its start, a hero line selects the period for the Inspector.
class DashaPanel extends StatefulWidget {
  const DashaPanel(this.f, {super.key});
  final Focused f;

  @override
  State<DashaPanel> createState() => _DashaPanelState();
}

class _DashaPanelState extends State<DashaPanel> {
  int shift = 0; // maha dashas away from the running one
  int level = 1; // 1: antardashas of the maha, 2: pratyantars of the running antar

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
            onTap: f.onSelect == null ? null : () => f.onSelect!((planet: null, house: null, dasha: i)),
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

    // touch: 48 dp icon buttons, and one level toggle instead of L− / L+ (two levels: one is always off), so the
    // phone title bar keeps room for its title (it overflowed with three 48 dp text buttons)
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
    final left = (pd.end - now).ceil();
    final parent = level == 1 ? mahaAfter(run[0], shift) : run[run.length > 1 ? 1 : 0];
    // the sub-periods of [parent] at [lvl] (1 antar, 2 pratyantar) under their header, the running one marked now
    List<Widget> periods(Period parent, int lvl) {
      final subs = subPeriods(parent);
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          child: SectionHeader(
            l.shellPeriodsIn(t.dashaLevel(levels[lvl]), t.planet(parent.lord), t.dashaLevel(levels[lvl - 1])),
          ),
        ),
        Expanded(
          child: DenseTable(
            reveal: subs.indexWhere((p) => p.start <= now && now < p.end).clamp(0, 8),
            columns: [
              const Col(''),
              Col(l.shellLord),
              Col(l.shellStart, numeric: true, priority: 2),
              Col(l.shellEnd, numeric: true),
              const Col('', priority: 1),
            ],
            rows: [
              for (final p in subs)
                () {
                  final on = p.start <= now && now < p.end;
                  return DenseRow(
                    [
                      on ? '▸' : '',
                      PlanetCell(p.lord, full: true),
                      _date(f, p.start),
                      _date(f, p.end),
                      on ? const NowMark() : '',
                    ],
                    now: on,
                    strong: on,
                    semanticLabel:
                        '${t.planet(p.lord)} ${_date(f, p.start)} – ${_date(f, p.end)}${on ? ', ${l.now}' : ''}',
                    onTap: f.onCursor == null ? null : () => f.onCursor!(utcFromJd(p.start)),
                  );
                }(),
            ],
          ),
        ),
      ];
    }

    return PanelFrame(
      title: title,
      padding: EdgeInsets.zero,
      onCycle: level == 1 ? (d) => setState(() => shift += d) : null,
      actions: [
        btn(l.now, l.shellJumpToNow, () {
          setState(() => shift = 0);
          f.onCursor?.call(DateTime.now().toUtc());
        }, Icons.today),
        if (tok.touch)
          btn(
            '',
            level > 1 ? l.shellFewerLevels : l.shellMoreLevels,
            () => setState(() {
              level = 3 - level;
              shift = 0;
            }),
            level > 1 ? Icons.unfold_less : Icons.unfold_more,
          )
        else ...[
          btn('L−', l.shellFewerLevels, level > 1 ? () => setState(() => level--) : null, Icons.unfold_less),
          btn(
            'L+',
            l.shellMoreLevels,
            level < 2
                ? () => setState(() {
                    level++;
                    shift = 0;
                  })
                : null,
            Icons.unfold_more,
          ),
        ],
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
                    l.shellDaysLeft(left, t.planet(pd.lord), t.dashaLevel(levels[run.length - 1])),
                    style: tt.labelSmall,
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                // room for two full lists (a tall panel, 1920 px): the pratyantars of the running antar under the
                // antars
                builder: (context, c) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...periods(parent, level),
                    if (level == 1 && shift == 0 && run.length > 1 && c.maxHeight >= 16 * tok.row)
                      ...periods(run[1], 2),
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
