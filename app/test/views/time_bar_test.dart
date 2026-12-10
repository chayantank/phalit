// The time bar in the workspace, the rectification hints, the panchang's horas, moon
// and balas, charts with a typed UTC offset, and the Now chart's header. Real Rust engine (release host build).
import 'package:app/data/db.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/time_bar.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/time.dart' as rs;
import 'package:app/ui/ui.dart';
import 'package:app/views/time/dasha_view.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:app/views/time/time_common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import '../settle.dart';
import 'time_views_test.dart' show chart, cursor, initAll, latinWords, show, text;

Future<(WorkspaceState, ChartDb)> _workspace(WidgetTester t) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()..save(sampleChart());
  await t.pumpWidget(KundliApp(settings: AppSettings(db), engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().first);
  await t.pumpAndSettle();
  return (ws, db);
}

Future<void> _key(WidgetTester t, LogicalKeyboardKey k, {bool shift = false}) async {
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(k);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(initAll);

  testWidgets('time bar: event steps land on the engine boundary; x10, units, play, live, go to date', (t) async {
    final (ws, _) = await _workspace(t);
    final r = ws.current!.rec;
    final tc = rs.TimeChart(jdUt: r.jdUt, lat: r.lat, lon: r.lon, ayanamsa: 'lahiri', trueNode: false, tz: r.tzZone);
    for (final kind in ['tithi', 'd9_lagna', 'nakshatra', 'sign:0']) {
      ws.update(() => ws.step = timeSteps.indexOf(kind));
      final before = ws.cursor;
      await _key(t, LogicalKeyboardKey.bracketRight);
      final want = rs.nextBoundary(chart: tc, kind: kind, atJd: jdOf(before), back: false)!;
      expect((jdOf(ws.cursor) - want).abs() < 1e-8, isTrue, reason: kind);
      await _key(t, LogicalKeyboardKey.bracketLeft); // back: the start of the segment it was in
      expect(ws.cursor.isBefore(before), isTrue, reason: kind);
    }
    ws.update(() => ws.step = timeSteps.indexOf('dasha'));
    final b0 = ws.cursor;
    await _key(t, LogicalKeyboardKey.bracketRight);
    expect(ws.cursor.isAfter(b0), isTrue);
    expect(find.textContaining(':', findRichText: true), findsWidgets);

    ws.update(() => ws.step = timeSteps.indexOf('1d'));
    final d0 = ws.cursor;
    await _key(t, LogicalKeyboardKey.arrowRight, shift: true); // Shift: x10
    expect(ws.cursor.difference(d0), const Duration(days: 10));
    await _key(t, LogicalKeyboardKey.comma); // , . change the unit
    expect(timeSteps[ws.step], '1h');
    await _key(t, LogicalKeyboardKey.period);
    await _key(t, LogicalKeyboardKey.period);
    expect(timeSteps[ws.step], '1w');

    await _key(t, LogicalKeyboardKey.keyP);
    expect(ws.playing, isTrue);
    final p0 = ws.cursor;
    await t.pump(const Duration(milliseconds: 600));
    expect(ws.cursor.difference(p0).inDays, greaterThanOrEqualTo(14)); // 4 steps a second
    await _key(t, LogicalKeyboardKey.keyP);
    expect(ws.playing, isFalse);
    await _key(t, LogicalKeyboardKey.keyL);
    expect((ws.live, DateTime.now().toUtc().difference(ws.cursor).inSeconds.abs() < 5), (true, true));
    await _key(t, LogicalKeyboardKey.bracketRight); // stepping leaves Live
    expect(ws.live, isFalse);

    await _key(t, LogicalKeyboardKey.keyG);
    await t.enterText(find.byType(TextField), '31-02-2030 10:00');
    await t.tap(find.text('Go'));
    await t.pumpAndSettle();
    expect(find.text('Type the date as DD-MM-YYYY HH:MM'), findsOneWidget);
    await t.enterText(find.byType(TextField), '01-01-2030 10:05');
    await t.tap(find.text('Go'));
    await t.pumpAndSettle();
    expect(atHome(ws.cursor).local, DateTime.utc(2030, 1, 1, 10, 5));
  });

  testWidgets('rectify: R moves the birth time with a banner; hints step to a change; Discard and Save time', (t) async {
    final (ws, db) = await _workspace(t);
    final saved = ws.current!.rec;
    await _key(t, LogicalKeyboardKey.keyR);
    expect(ws.rectifying, isNotNull);
    expect(find.textContaining('Rectifying: 06:40:00', findRichText: true), findsOneWidget);
    ws.update(() => ws.step = timeSteps.indexOf('10min'));
    await _key(t, LogicalKeyboardKey.bracketRight);
    expect(ws.current!.rec.birthLocal, '1984-03-12T06:50:00');
    expect(((ws.current!.rec.jdUt - saved.jdUt) * 1440).round(), 10);
    expect(find.textContaining('(+10.0 min), not saved', findRichText: true), findsOneWidget);
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect((ws.rectifying, ws.current!.rec.jdUt), (null, saved.jdUt));

    await _key(t, LogicalKeyboardKey.keyR);
    await t.tap(find.text('Hints…'));
    await settleAll(t); // the scan runs off the UI thread
    expect(find.text('Rectification hints'), findsOneWidget);
    final f = ws.focused(ws.current!);
    final events = (await t.runAsync(() => rs.boundaryScan(
        chart: timeChartOf(saved, f.profile),
        windowMin: 10)))!;
    expect(events, isNotEmpty); // ±10 min (the chart's uncertainty)
    expect(find.text('Step to it'), findsNWidgets(events.length));
    await t.tap(find.text('Step to it').first);
    await t.pumpAndSettle();
    expect((ws.current!.rec.jdUt - events.first.at.jd).abs() < 1e-6, isTrue);
    await t.tap(find.text('Save time'));
    await t.pumpAndSettle();
    expect((ws.rectifying, db.list().first.jdUt), (null, ws.current!.rec.jdUt));
  });

  testWidgets('the Now chart: no clock seconds, the zone as IST', (t) async {
    final (ws, _) = await _workspace(t);
    final now = ws.nowRecord(pune);
    expect(birthText(now), matches(RegExp(r'^\d\d-\d\d-\d{4} \d\d:\d\d IST$')));
  });

  testWidgets('panchang: horas, moonrise and moonset, tara and chandra bala (en, hi)', (t) async {
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: cursor, natalJd: chart.jdUt));
    final p = (await t.runAsync(() => rs.panchang(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', atJd: jdOf(cursor), sunrise: 'crc', month: 'amanta',
        karana: 'brihat_samhita', abhijit: false, natalJd: chart.jdUt, ayanamsa: 'lahiri', hora: 'equal')))!;
    expect(p.horas.first.id, 'moon'); // Monday: the first hora is the Moon's (MM vivaha 32)
    expect(find.bySemanticsLabel(RegExp(r'^1: Moon, 06:30 – ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^24: ')), findsOneWidget);
    expect(text('Moonrise'), findsOneWidget);
    expect(text('Tara bala'), findsOneWidget);
    expect(text('house ${p.chandra!.house} from the natal Moon'), findsOneWidget);
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: cursor, natalJd: chart.jdUt), hindi: true);
    expect(text('तारा बल'), findsOneWidget);
    expect(latinWords(t), isEmpty);
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: cursor)); // no natal: no balas
    expect(text('Tara bala'), findsNothing);
  });

  testWidgets('a chart with a typed UTC offset (zone "manual") shows its times, not an error', (t) async {
    final r = ChartRecord.fromJson(sampleChart().toJson()..['tz_zone'] = 'manual');
    expect(tzOf(r), 'UTC+05:30');
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: tzOf(r), cursor: cursor));
    expect(find.text('06:30'), findsWidgets); // sunrise, as with Asia/Kolkata
    expect(text('UTC+05:30'), findsWidgets);
    final manual = rs.TimeChart(jdUt: chart.jdUt, lat: 13.0, lon: 77.58, ayanamsa: 'lahiri', trueNode: false, tz: tzOf(r));
    await show(t, DashaView(chart: manual, cursor: cursor));
    expect(find.textContaining('Balance at birth: Rahu'), findsOneWidget); // the tree, not an error
  });
}
