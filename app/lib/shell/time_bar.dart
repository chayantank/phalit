/// The time bar: the time cursor, its step and the bar under the panels. A mixin of the workspace state
/// so the panels, the phone shell and the keys share one cursor.
///   Step moves: Transit time ▾   « ‹ 07-12-2026 06:30 IST › »   Step 1 day ▾   ▶   Now   Live   Go to date
/// Steps: clock spans, or the exact next engine event (lagna navamsa or rashi, tithi, Moon nakshatra, a planet's sign
/// ingress, a dasha boundary). Rectify moves the focused chart's birth time instead, unsaved until Save time.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../l10n/app_localizations.dart';
import '../src/rust/api/time.dart' as rs;
import '../ui/ui.dart';
import '../views/time/rectification_view.dart';
import '../views/time/time_common.dart';
import 'panels.dart' show Focused, OpenChart;
import 'shortcuts.dart';

/// Step ids. The first five keep their old indices (lib/mobile picks them by index); [stepOrder] is the menu order.
/// Event ids are the engine's next_boundary kinds; 'sign:N' is the sign ingress of the N-th planet; 'dasha' the next
/// Vimshottari period boundary down to pratyantar.
const timeSteps = [
  '1min', '1h', '1d', '1mo', '1y', '1s', '10min', '1w', //
  'd9_lagna', 'lagna_sign', 'tithi', 'nakshatra', //
  'sign:0', 'sign:1', 'sign:2', 'sign:3', 'sign:4', 'sign:5', 'sign:6', 'sign:7', 'dasha',
];

/// Menu order of [timeSteps]: clock from 1 s up, then the events.
final stepOrder = [5, 0, 6, 1, 2, 7, 3, 4, for (var i = 8; i < timeSteps.length; i++) i];

const _planets = ['sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu'];
const _coarse = {'1min', '10min', '1h', '1d', '1w', '1mo', '1y'};

/// A step's name: "1 day", "Lagna navamsa", "Sun ingress".
String stepName(L l, Terms t, int i) => switch (timeSteps[i]) {
      '1s' => l.step1s,
      '1min' => l.step1min,
      '10min' => l.step10min,
      '1h' => l.step1h,
      '1d' => l.step1d,
      '1w' => l.step1w,
      '1mo' => l.step1mo,
      '1y' => l.step1y,
      'd9_lagna' => l.stepLagnaNavamsa,
      'lagna_sign' => l.stepLagnaRashi,
      'tithi' => l.timeTithi,
      'nakshatra' => l.stepMoonNakshatra,
      'dasha' => l.stepDasha,
      final s => l.stepIngress(t.planet(_planets[int.parse(s.substring(5))])),
    };

mixin TimeCursor<T extends StatefulWidget> on State<T> {
  DateTime _cursor = DateTime.now().toUtc();
  int step = 2; // index into [timeSteps]: 1 day

  /// The time cursor. Set to now it follows the clock ([liveCursor], a minute at a time) until set elsewhere: then it
  /// stays there (frozen) until set to now again.
  DateTime get cursor => _cursor;
  set cursor(DateTime t) {
    _cursor = t;
    liveCursor.value = t.difference(DateTime.now().toUtc()).inMilliseconds.abs() < 1000 ? t : null;
  }

  /// Following the clock (not moved by the user).
  bool get following => liveCursor.value != null;

  /// Rectify mode: the chart whose birth time the bar moves, and its record as saved.
  ({OpenChart chart, ChartRecord original})? rectifying;
  Timer? _play, _live, _minute;
  bool get playing => _play != null;
  bool get live => _live != null;

  // the workspace's
  OpenChart? get current;
  Focused focused(OpenChart c);
  ChartDb get db;

  @override
  void initState() {
    super.initState();
    liveCursor.value = _cursor;
    _minute = Timer.periodic(const Duration(seconds: 10), (_) => _tick());
  }

  /// A new minute while following the clock: the cursor moves to it without a rebuild (the pill and the ruling
  /// planets listen to [liveCursor]; everything else picks it up at its next build).
  void _tick() {
    final was = liveCursor.value, now = DateTime.now().toUtc();
    if (was == null || _play != null || rectifying != null || was.minute == now.minute && now.difference(was).inMinutes < 1) {
      return;
    }
    _cursor = now;
    liveCursor.value = now;
  }

  @override
  void dispose() {
    _play?.cancel();
    _live?.cancel();
    _minute?.cancel();
    super.dispose();
  }

  /// The chart a Rectify can move: the focused natal chart, not the Now chart.
  OpenChart? get _rectifiable {
    final c = current?.parent ?? current;
    return c == null || c.rec.kind == 'now' ? null : c;
  }

  /// [r] for the time APIs; [jd] replaces its birth time.
  rs.TimeChart _timeChart(Focused f, ChartRecord r, {double? jd}) => timeChartOf(r, f.profile, jdUt: jd);

  /// One step from [t]; null when the engine finds no such change (or no chart to step on).
  DateTime? _next(DateTime t, int sign) {
    final id = timeSteps[step];
    switch (id) {
      case '1s' || '1min' || '10min' || '1h' || '1d' || '1w':
        final s = const {'1s': 1, '1min': 60, '10min': 600, '1h': 3600, '1d': 86400, '1w': 604800}[id]!;
        return t.add(Duration(seconds: s * sign));
      case '1mo':
        return DateTime.utc(t.year, t.month + sign, t.day, t.hour, t.minute, t.second, t.millisecond, t.microsecond);
      case '1y':
        return DateTime.utc(t.year + sign, t.month, t.day, t.hour, t.minute, t.second, t.millisecond, t.microsecond);
    }
    final c = rectifying?.chart ?? current;
    if (c == null) return null;
    final f = focused(c);
    try {
      final jd = id == 'dasha'
          ? rs.dashaBoundary(chart: _timeChart(f.natal, f.natal.rec), system: 'vimshottari', year: f.natal.profile.year,
              balance: '${f.natal.profile.options['balance']}', atJd: jdOf(t), back: sign < 0, depth: 3)
          : rs.nextBoundary(chart: _timeChart(f, f.rec), kind: id, atJd: jdOf(t), back: sign < 0);
      return jd == null ? null : dateOfJd(jd);
    } catch (_) {
      return null; // shortcut: an engine error reads as "no such change"; show it if a real one ever turns up
    }
  }

  /// Moves the time cursor (Rectify: the birth time) one step, ten with [big]. Stops Live.
  void moveCursor(int sign, {bool big = false}) {
    _live?.cancel();
    _live = null;
    final r = rectifying;
    var t = r != null ? dateOfJd(r.chart.rec.jdUt) : cursor;
    for (var i = 0; i < (big ? 10 : 1); i++) {
      final n = _next(t, sign);
      if (n == null) {
        if (i == 0) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(L.of(context).stepNone)));
        }
        break;
      }
      t = n;
    }
    setState(() => r != null ? _setBirth(t) : cursor = t);
  }

  void _setBirth(DateTime utc) {
    final c = rectifying!.chart;
    // to the nearest second: stored birth instants are not whole seconds (06:40 +10 min must read 06:50:00)
    final local = utc.add(Duration(seconds: c.rec.utcOffsetS, milliseconds: 500)).toIso8601String().substring(0, 19);
    c.rec = ChartRecord.fromJson(c.rec.toJson()
      ..['jd_ut'] = jdOf(utc)
      ..['birth_local'] = local);
  }

  /// Moving: the time cursor (off) or the focused chart's birth time (on; leaving discards an unsaved change).
  void setRectify(bool on) {
    if (!on) return rectifyDone(save: false);
    final c = _rectifiable;
    if (c == null || rectifying != null) return;
    _play?.cancel();
    _live?.cancel();
    setState(() {
      _play = _live = null;
      rectifying = (chart: c, original: c.rec);
      if (timeSteps[step] == 'dasha') step = timeSteps.indexOf('d9_lagna');
    });
  }

  /// Ends Rectify: Save time keeps the moved birth time, Discard restores the saved one.
  void rectifyDone({required bool save}) {
    final r = rectifying;
    if (r == null) return;
    _play?.cancel();
    setState(() {
      _play = null;
      save ? db.save(r.chart.rec) : r.chart.rec = r.original;
      rectifying = null;
    });
  }

  Future<void> rectifyHints() async {
    final r = rectifying;
    if (r == null) return;
    final f = focused(r.chart);
    final jd = await showRectificationHints(context, _timeChart(f, r.original), window: r.original.uncertaintyMin);
    if (jd != null && mounted) setState(() => _setBirth(dateOfJd(jd)));
  }

  /// The time bar is hidden (सामान्य): stop Play and Live, drop an unsaved Rectify, the cursor back to now.
  void resetTime() {
    _play?.cancel();
    _live?.cancel();
    setState(() {
      _play = _live = null;
      if (rectifying case final r?) r.chart.rec = r.original;
      rectifying = null;
      cursor = DateTime.now().toUtc();
    });
  }

  void togglePlay() {
    _live?.cancel();
    _play?.cancel();
    setState(() {
      _live = null;
      _play = _play == null ? Timer.periodic(const Duration(milliseconds: 250), (_) => moveCursor(1)) : null;
    });
  }

  void toggleLive() {
    _play?.cancel();
    _live?.cancel();
    if (rectifying != null) return;
    setState(() {
      _play = null;
      cursor = DateTime.now().toUtc();
      _live = _live == null
          ? Timer.periodic(const Duration(seconds: 1), (_) => setState(() => cursor = DateTime.now().toUtc()))
          : null;
    });
  }

  /// "07-12-2026 06:30[:15]" typed: the cursor in the home zone, or (Rectify) the birth time in the chart's zone.
  Future<void> goToDate() async {
    final r = rectifying;
    final shown = r != null ? naive(r.chart.rec.birthLocal) : atHome(cursor).local;
    final v = await showDialog<DateTime>(context: context, builder: (_) => _GoToDate(dateTime(shown, seconds: shown.second != 0)));
    if (v == null || !mounted) return;
    _live?.cancel();
    setState(() {
      _live = null;
      r != null
          ? _setBirth(v.subtract(Duration(seconds: r.chart.rec.utcOffsetS)))
          : cursor = DateTime(v.year, v.month, v.day, v.hour, v.minute, v.second).toUtc();
    });
  }

  /// The time bar's keys.
  void timeAct(Act a) {
    switch (a) {
      case Act.stepBack:
        moveCursor(-1);
      case Act.stepFwd:
        moveCursor(1);
      case Act.bigStepBack:
        moveCursor(-1, big: true);
      case Act.bigStepFwd:
        moveCursor(1, big: true);
      case Act.stepSmaller || Act.stepLarger:
        final order = stepOrder.where(_offered).toList();
        final i = order.indexOf(step) + (a == Act.stepLarger ? 1 : -1);
        setState(() => step = order[i.clamp(0, order.length - 1)]);
      case Act.cursorNow:
        setState(() => cursor = DateTime.now().toUtc());
      case Act.play:
        togglePlay();
      case Act.live:
        toggleLive();
      case Act.goToDate:
        goToDate();
      case Act.rectify:
        setRectify(rectifying == null);
      default:
    }
  }

  bool _offered(int i) => rectifying == null || timeSteps[i] != 'dasha';

  Widget timeBar(L l) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final terms = Terms.of(context);
    final r = rectifying;
    Widget btn(IconData i, String tip, Act a, VoidCallback on) => IconButton(
      tooltip: keyTip(tip, a),
      onPressed: on,
      icon: Icon(i, size: 20),
      visualDensity: VisualDensity.compact,
    );
    final secs = !_coarse.contains(timeSteps[step]);
    String moment() {
      if (r != null) {
        final b = r.chart.rec;
        return '${dateTime(naive(b.birthLocal), seconds: true)} ${zoneAbbr('${b.tzChoice?['label'] ?? b.tzZone}', b.utcOffsetS)}';
      }
      final w = atHome(liveCursor.value ?? cursor); // following the clock: its minute, without a rebuild
      return '${dateTime(w.local, seconds: secs)} ${w.zone}';
    }
    final bar = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.xs,
      children: [
        // what the steps move, as one choice rather than a mode switch
        Tooltip(
          message: keyTip(l.timeRectify, Act.rectify),
          child: OptionChip<bool>(
            label: l.uxBStepMoves,
            value: r != null,
            items: {false: l.uxBTransitTime, if (_rectifiable != null || r != null) true: l.timeMovingBirth},
            onChanged: setRectify,
          ),
        ),
        const SizedBox(width: Space.s),
        btn(Icons.keyboard_double_arrow_left, l.bigStepBack, Act.bigStepBack, () => moveCursor(-1, big: true)),
        btn(Icons.chevron_left, l.stepBack, Act.stepBack, () => moveCursor(-1)),
        Semantics(
          label: r != null ? l.timeMovingBirth : l.timeCursor,
          child: ValueListenableBuilder(
            valueListenable: liveCursor,
            builder: (_, _, _) => Text(moment(), style: tt.labelLarge!.merge(tabular)),
          ),
        ),
        btn(Icons.chevron_right, l.stepForward, Act.stepFwd, () => moveCursor(1)),
        btn(Icons.keyboard_double_arrow_right, l.bigStepForward, Act.bigStepFwd, () => moveCursor(1, big: true)),
        const SizedBox(width: Space.s),
        OptionChip<int>(
          label: l.step,
          value: step,
          items: {for (final i in stepOrder.where(_offered)) i: stepName(l, terms, i)},
          onChanged: (v) => setState(() => step = v),
        ),
        btn(playing ? Icons.pause : Icons.play_arrow, playing ? l.timePause : l.timePlay, Act.play, togglePlay),
        if (r == null) ...[
          Tooltip(
            message: keyTip(l.now, Act.cursorNow),
            child: TextButton(onPressed: () => timeAct(Act.cursorNow), child: Text(l.now)),
          ),
          Tooltip(
            message: keyTip(l.timeLive, Act.live),
            child: FilterChip(label: Text(l.timeLive), selected: live, onSelected: (_) => toggleLive()),
          ),
        ],
        btn(Icons.event, l.timeGoToDate, Act.goToDate, goToDate),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: tok.panel,
        border: Border(top: BorderSide(color: tok.line)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (r != null)
          // the yellow "Rectifying" banner
          Container(
            color: tok.warnBg,
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.s, children: [
              Icon(Icons.warning_amber_outlined, size: 16, color: tok.warn),
              Text(l.rectifyBanner(hhmm(naive(r.chart.rec.birthLocal), seconds: true),
                  signedMinutes(l, (r.chart.rec.jdUt - r.original.jdUt) * 1440)), style: tt.bodySmall),
              TextButton(onPressed: () => rectifyDone(save: true), child: Text(l.rectifySave)),
              TextButton(onPressed: () => rectifyDone(save: false), child: Text(l.rectifyDiscard)),
              TextButton(onPressed: rectifyHints, child: Text('${l.rectifyHints}…')),
            ]),
          ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: Space.m), child: bar),
      ]),
    );
  }
}

class _GoToDate extends StatefulWidget {
  const _GoToDate(this.initial);
  final String initial;

  @override
  State<_GoToDate> createState() => _GoToDateState();
}

class _GoToDateState extends State<_GoToDate> {
  bool _bad = false;
  late final _ctl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  /// DD-MM-YYYY HH:MM[:SS] as a naive DateTime; null when it is not a real date.
  static DateTime? parse(String s) {
    final m = RegExp(r'^\s*(\d{1,2})-(\d{1,2})-(\d{4})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?\s*$').firstMatch(s);
    if (m == null) return null;
    final v = [for (var i = 1; i <= 6; i++) int.tryParse(m[i] ?? '0') ?? 0];
    final d = DateTime.utc(v[2], v[1], v[0], v[3], v[4], v[5]);
    return d.day == v[0] && d.month == v[1] && d.hour == v[3] && v[4] < 60 && v[5] < 60 ? d : null;
  }

  void _go() {
    final d = parse(_ctl.text);
    d == null ? setState(() => _bad = true) : Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AlertDialog(
      title: Text(l.timeGoToDate),
      content: SizedBox(
        width: 320,
        child: TextField(
          controller: _ctl,
          autofocus: true,
          decoration: InputDecoration(helperText: l.timeGoToDateHint, errorText: _bad ? l.timeDateInvalid : null),
          onSubmitted: (_) => _go(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _go, child: Text(l.timeGo)),
      ],
    );
  }
}
