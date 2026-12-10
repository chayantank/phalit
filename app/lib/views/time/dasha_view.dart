/// Dashas: system picker, a tree drillable to 5 levels with the running period marked at the time
/// cursor, and jumps to a period's start or end.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';
import '../slow.dart';
import 'dasha_timeline.dart';
import 'time_common.dart';

const _levels = ['maha', 'antar', 'pratyantar', 'sookshma', 'prana'];

/// A dasha system's name: the glossary's, with the Ashtottari start and the Jaimini origin of Chara.
String systemName(L l, Terms t, String s) => switch (s) {
  'ashtottari' => '${t.dasha(s)} (${t.nakshatra('ardra')})',
  'ashtottari_krittika' => '${t.dasha('ashtottari')} (${t.nakshatra('krittika')})',
  'chara' => '${t.dasha(s)} (${l.jaimini})',
  _ => t.dasha(s),
};

Map<String, String> yearNames(L l) => {
  'saura': l.uxCYearSaura,
  'savana': l.timeYearSavana,
  'sidereal': l.timeYearSidereal,
  'tropical_year': l.timeYearTropicalYear,
  'sidereal_year': l.timeYearSiderealYear,
  'solar_return': l.timeYearSolarReturn,
  'tithi': l.timeYearTithi,
};

/// The engine's one-line note on how a rasi or Kala dasha starts, in the UI language (the engine's English if new).
String _detail(L l, Terms t, String s) {
  const groups = {'ashvini': 0, 'bharani': 1, 'rohini': 3, 'mrigashira': 4};
  String seg(String x) => switch (x) {
    'khanda' => l.timeSegKhanda,
    'sudha' => l.timeSegSudha,
    'purna' => l.timeSegPurna,
    'mugdha' => l.timeSegMugdha,
    _ => x,
  };
  if (RegExp(r'^(\w+) group, pada (\d+), full span (\d+) years$').firstMatch(s) case final m?) {
    final g = groups[m[1]!.toLowerCase()];
    return l.timeKalachakraDetail(g == null ? m[1]! : nakshatraAt(t, g), m[2]!, m[3]!);
  }
  if (RegExp(r'^Born in the (\w+) part, ([\d.]+) ghatis in; unit ([\d.]+) years$').firstMatch(s) case final m?) {
    return l.timeKalaDetail(seg(m[1]!), m[2]!, m[3]!);
  }
  if (RegExp(r'^Born in the (\w+) part$').firstMatch(s) case final m?) return l.timeChakraDetail(seg(m[1]!));
  if (s == 'Two cycles from birth; count rule: minus one') return l.timeCharaDetail;
  return s;
}

class DashaView extends StatefulWidget {
  const DashaView({
    super.key,
    required this.chart,
    required this.cursor,
    this.system = 'vimshottari',
    this.year = 'saura',
    this.balance = 'longitude',
    this.onCursor,
    this.events = const [],
  });

  final rs.TimeChart chart;

  /// The time cursor: the running period at this instant is marked "now".
  final DateTime cursor;

  /// Initial options, from the active profile; the options strip overrides them for this view.
  final String system, year, balance;

  /// Called to move the time cursor (jump to a period's start or end). Null hides the jump buttons.
  final ValueChanged<DateTime>? onCursor;

  /// Life events shown on the timeline (◆).
  final List<(DateTime, String)> events;

  @override
  State<DashaView> createState() => _DashaViewState();
}

class _DashaViewState extends State<DashaView> {
  late String _system = widget.system, _year = widget.year, _balance = widget.balance;
  final _kids = <String, rs.DashaView>{};
  final _open = <String>{};
  bool _expanded = false; // the running path is opened once the tree is ready
  String? _other; // the second system card's system
  Object? _error;
  String? _hover; // the row under the pointer: only it shows the jump buttons

  @override
  void didUpdateWidget(DashaView old) {
    super.didUpdateWidget(old);
    if (old.chart != widget.chart || old.cursor != widget.cursor) _reload();
  }

  rs.DashaView _fetch(List<int> path) => _kids.putIfAbsent(
    path.join('.'),
    () => rs.dasha(
      chart: widget.chart,
      system: _system,
      year: _year,
      balance: _balance,
      path: Uint32List.fromList(path),
      atJd: jdOf(widget.cursor),
    ),
  );

  void _reload() {
    _kids.clear();
    _open.clear();
    _expanded = false;
  }

  void _expand() {
    _expanded = true;
    try {
      _error = null;
      final now = _fetch([]).now;
      for (var i = 1; i < now.length; i++) {
        _open.add(now.take(i).join('.'));
      }
    } catch (e) {
      _error = e;
    }
  }

  void _set(void Function() f) => setState(() {
    f();
    _reload();
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final years = yearNames(l);
    final options = Wrap(
      spacing: Space.m,
      runSpacing: Space.s,
      children: [
        OptionChip(
          label: l.timeSystem,
          value: _system,
          items: {for (final s in rs.dashaSystems()) s: systemName(l, t, s)},
          onChanged: (v) => _set(() => _system = v),
        ),
        Tooltip(
          message: _year == 'saura' ? l.timeYearSaura : '',
          child: OptionChip(
            label: l.dashaYear,
            value: _year,
            items: {...years, if (!years.containsKey(_year)) _year: l.timeYearDays(_year)},
            onChanged: (v) => _set(() => _year = v),
          ),
        ),
        OptionChip(
          label: l.timeBalance,
          value: _balance,
          items: {'longitude': l.timeByLongitude, 'time': l.timeByTime},
          onChanged: (v) => _set(() => _balance = v),
        ),
      ],
    );
    Widget prepared(String system, Widget Function() build) => Slow<void>(
      args: ('dasha', widget.chart, system, _year, _balance),
      call: () => rs.dashaPrepare(chart: widget.chart, system: system, year: _year, balance: _balance),
      builder: (_) => build(),
    );
    // The tree is built off the UI thread (up to ~3 s for solar-return years); the sync reads below hit its cache.
    // shortcut: the engine keeps 8 trees; a ninth option set re-reads an evicted one on the UI thread.
    Widget tree(bool scroll) {
      final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.all(Space.m), child: options),
          Expanded(child: prepared(_system, () => _tree(context, l, t))),
        ],
      );
      return PanelFrame(
        title: l.timeDashaTitle(systemName(l, t, _system)),
        padding: EdgeInsets.zero,
        // At large text on short panes the header leaves no room for the table: scroll the whole panel instead.
        child: scroll ? minHeight(480, body) : body,
      );
    }

    Widget timeline() => PanelFrame(
      title: l.timeDashaTimeline,
      child: prepared(_system, () {
        if (!_expanded) _expand();
        if (_error != null) return const SizedBox.shrink(); // the tree shows it
        final top = _fetch([]);
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DashaTimeline(
              periods: top.rows,
              subs: top.now.isEmpty ? const [] : _fetch([top.now.first]).rows,
              cursor: jdOf(widget.cursor),
              events: widget.events,
              onPick: widget.onCursor == null ? null : (jd) => widget.onCursor!(dateOfJd(jd)),
            ),
            if (widget.onCursor != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Text(l.timeTimelineHint, style: Theme.of(context).textTheme.labelSmall),
              ),
          ],
        );
        return body;
      }),
    );
    final second = _secondCard(context, l, t, prepared);
    // tree 44 % | timeline over the second system; stacked in narrow panes and on phones.
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 44, child: tree(true)),
              const SizedBox(width: Space.m),
              Expanded(
                flex: 56,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [timeline(), const SizedBox(height: Space.m), second],
                  ),
                ),
              ),
            ],
          );
        }
        final h = c.maxHeight.isFinite ? c.maxHeight : 0.0;
        final scale = MediaQuery.textScalerOf(context).scale(1);
        // a half-width pane (Dasha preset beside Transit) shows the top of the timeline under the tree; a phone
        // page gives the tree the whole height; the timeline and the second system follow when scrolled
        final half = c.maxWidth >= 560 && h >= 560 * scale;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: half ? max(h * 0.6, 420 * scale) : max(h, 480 * scale), child: tree(false)),
              const SizedBox(height: Space.m),
              timeline(),
              const SizedBox(height: Space.m),
              second,
            ],
          ),
        );
      },
    );
  }

  /// The running period in a second dasha system.
  Widget _secondCard(BuildContext context, L l, Terms t, Widget Function(String, Widget Function()) prepared) {
    final systems = rs.dashaSystems().where((s) => s != _system).toList();
    final other = systems.contains(_other) ? _other! : (systems.contains('yogini') ? 'yogini' : systems.first);
    return PanelFrame(
      title: l.timeSecondSystem,
      actions: [
        OptionChip(
          label: l.timeSystem,
          value: other,
          items: {for (final s in systems) s: systemName(l, t, s)},
          onChanged: (v) => setState(() => _other = v),
        ),
      ],
      child: prepared(other, () {
        rs.DashaView at(List<int> path) => rs.dasha(
          chart: widget.chart,
          system: other,
          year: _year,
          balance: _balance,
          path: Uint32List.fromList(path),
          atJd: jdOf(widget.cursor),
        );
        final now = at([]).now;
        final chain = [for (var i = 0; i < min(now.length, 3); i++) at(now.take(i).toList()).rows[now[i]]];
        return KeyValueList([
          (
            systemName(l, t, other),
            chain.isEmpty ? l.timeOutsideCycle : chain.map((r) => lordName(t, r.lord)).join(' › '),
          ),
          if (chain.isNotEmpty) (l.timeUntil, ymdhm(chain.last.end)),
        ]);
      }),
    );
  }

  Widget _tree(BuildContext context, L l, Terms t) {
    if (!_expanded) _expand();
    if (_error != null) return ErrorState(_error!);
    final top = _fetch([]);
    final now = top.now;
    // one line over the tree: the balance at birth and the zone of the dates; the running chain
    // is in the header and on the rows ("now")
    final facts = Text(
      [
        if (top.balanceYears != null) '${l.timeBalanceAtBirth}: ${lordName(t, top.rows.first.lord)} ${yearsSpan(l, top.balanceYears!)}',
        if (top.detail.isNotEmpty) _detail(l, t, top.detail),
        '${l.timeZone} ${zoneAbbr(top.zone)}',
      ].join(' · '),
      style: Theme.of(context).textTheme.labelSmall,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 600;
        final tok = context.tokens;
        final pad = tok.touch ? Space.l : Space.m;
        final cell = Theme.of(context).textTheme.bodySmall!;
        final bold = cell.copyWith(fontWeight: FontWeight.w600);
        final scaler = MediaQuery.textScalerOf(context);
        final indent = scaler.scale(Space.l);
        double measure(String s) => (TextPainter(
          text: TextSpan(text: s, style: bold),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout()).width;
        final rows = <DenseRow>[];
        var lordWidth = measure(l.timeLord);
        void walk(List<int> path, List<rs.DashaRow> list) {
          for (var i = 0; i < list.length; i++) {
            final p = [...path, i];
            final key = p.join('.');
            final r = list[i];
            final running = now.length >= p.length && now.take(p.length).join('.') == key;
            final open = _open.contains(key);
            final name = lordName(t, r.lord, short: compact);
            final depth = (path.length) * indent;
            lordWidth = lordWidth < depth + indent + measure(name) ? depth + indent + measure(name) : lordWidth;
            void toggle() => setState(() => open ? _open.remove(key) : _open.add(key));
            final level = t.dashaLevel(_levels[path.length]);
            final jump = widget.onCursor;
            // the cursor moves the whole app: said in a snackbar with Undo; the start a minute in, so the period is the
            // running one there (not the one ending at it)
            void hold(double jd, String date) =>
                holdTimeAt(context, jump!, to: dateOfJd(jd), from: widget.cursor, date: date);
            void toStart() => hold(r.start.jd + 1 / 1440, ymd(r.start));
            void toEnd() => hold(r.end.jd, ymd(r.end));
            // touch: no icon pair on every row; a long-press opens the row's menu
            void menu() => periodMenu(context, '$level ${lordName(t, r.lord)} · ${ymd(r.start)} – ${ymd(r.end)}', [
              (Icons.first_page, l.timeSetToStart, toStart),
              (Icons.last_page, l.timeSetToEnd, toEnd),
            ]);
            rows.add(
              DenseRow(
                [
                  _Lord(
                    depth: depth,
                    arrow: indent,
                    open: r.hasSub ? open : null,
                    label: name,
                    style: (running ? bold : cell).copyWith(color: tok.planet(r.lord)), // a sign lord: text colour
                    onTap: r.hasSub ? toggle : null,
                  ),
                  if (compact) '${ymd(r.start)} – ${ymd(r.end)}' else ...[ymdhm(r.start), ymdhm(r.end), _length(l, r)],
                  running ? const NowMark() : '',
                  if (jump != null && !tok.touch && (_hover == key || running))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _jump(context, l.timeSetToStart, Icons.first_page, toStart),
                        _jump(context, l.timeSetToEnd, Icons.last_page, toEnd),
                      ],
                    ),
                ],
                strong: running,
                now: running,
                onTap: r.hasSub ? toggle : jump != null && tok.touch ? menu : null,
                onLongPress: jump != null && tok.touch ? menu : null,
                actions: jump == null
                    ? null
                    : {
                        CustomSemanticsAction(label: l.timeSetToStart): toStart,
                        CustomSemanticsAction(label: l.timeSetToEnd): toEnd,
                      },
                onHover: jump == null ? null : (h) => setState(() => _hover = h ? key : (_hover == key ? null : _hover)),
                semanticLabel:
                    '$level ${lordName(t, r.lord)}, ${l.timeFromTo(ymdhm(r.start), ymdhm(r.end))}'
                    '${running ? ', ${l.timeRunningNow}' : ''}${r.hasSub ? ', ${open ? l.timeExpanded : l.timeCollapsed}' : ''}',
              ),
            );
            if (open) walk(p, _fetch(p).rows);
          }
        }

        walk([], top.rows);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.s), child: facts),
            Expanded(
              child: DenseTable(
                columns: [
                  Col(l.timeLord, width: lordWidth.ceilToDouble() + 2 * pad),
                  if (compact)
                    Col(l.timePeriod, numeric: true)
                  else ...[
                    Col(l.timeStart, numeric: true),
                    Col(l.timeEnd, numeric: true),
                    Col(l.timeLength, numeric: true),
                  ],
                  Col('', width: cellWidth(context, [l.now.toLowerCase()])),
                  if (widget.onCursor != null && !tok.touch) Col('', width: 2 * tok.row + 2 * pad),
                ],
                rows: rows,
              ),
            ),
          ],
        );
      },
    );
  }

  /// One format for every length: "2 y 4 m 26 d", "0 y 11 m 27 d"; under 30 days "15 d 4 h".
  String _length(L l, rs.DashaRow r) {
    final days = r.end.jd - r.start.jd;
    return days >= 30 ? yearsSpan(l, r.years) : l.uxCDaysHours(days.floor(), ((days % 1) * 24).floor());
  }

  Widget _jump(BuildContext context, String tip, IconData icon, VoidCallback onTap) {
    final s = context.tokens.row;
    return SizedBox.square(
      dimension: s,
      child: IconButton(
        tooltip: tip,
        icon: Icon(icon),
        iconSize: s * 2 / 3,
        onPressed: onTap,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.square(s),
          fixedSize: Size.square(s),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}

/// The lord cell of a tree row: indent per level, ▸/▾ for periods with sub-periods; focusable, Enter toggles.
class _Lord extends StatelessWidget {
  const _Lord({
    required this.depth,
    required this.arrow,
    required this.open,
    required this.label,
    required this.style,
    this.onTap,
  });
  final double depth, arrow;
  final bool? open;
  final String label;
  final TextStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    canRequestFocus: onTap != null,
    child: Padding(
      padding: EdgeInsets.only(left: depth),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: arrow,
            child: Text(
              open == null
                  ? ''
                  : open!
                  ? '▾'
                  : '▸',
              style: style,
            ),
          ),
          Text(label, style: style, maxLines: 1, softWrap: false),
        ],
      ),
    ),
  );
}
