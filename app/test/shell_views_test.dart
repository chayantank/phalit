// The shell hosts every finished view, in the Classic tabs and the task presets, and the time cursor flows both ways.
// Needs the host library (see test/views/time_views_test.dart).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/hosted.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/shortcuts.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/ui/dense_table.dart' show DenseTable;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/views/kp/kp_view.dart';
import 'package:app/views/rules/rules_browser.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/layout.dart' show classicViews;
import 'package:app/views/strength/ashtakavarga_view.dart';
import 'package:app/views/strength/jaimini_view.dart';
import 'package:app/views/strength/strength_view.dart';
import 'package:app/views/strength/vargas_view.dart';
import 'package:app/views/time/dasha_view.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:app/views/time/transit_view.dart';
import 'package:app/charts/kundli_chart.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ActionChip;

import 'fake_engine.dart';
import 'settle.dart';

const hosted = {
  ViewId.chart: ChartPanel, ViewId.positions: PositionsPanel, ViewId.dasha: DashaView, ViewId.transit: TransitView,
  ViewId.facts: FactsPanel, ViewId.vargas: VargasView, ViewId.strength: StrengthView,
  ViewId.ashtakavarga: AshtakavargaView, ViewId.kp: KpView, ViewId.jaimini: JaiminiView, ViewId.yogas: RulesBrowser,
  ViewId.match: MatchPane, ViewId.panchang: PanchangView,
};

Future<WorkspaceState> _open(WidgetTester t, {Size size = const Size(1600, 1000)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()
    ..save(sampleChart())
    ..save(sampleChart(name: 'Priya Sharma')..sex = 'f');
  await t.pumpWidget(KundliApp(settings: AppSettings(db), engine: FakeEngine(), dbPath: ':memory:'));
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().firstWhere((c) => c.name == 'Ramesh Kumar'));
  ws.cursor = DateTime.utc(2026, 12, 7, 6, 30);
  await _settle(t);
  return ws;
}

Future<void> _settle(WidgetTester t) async {
  await settle(t);
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  if (Platform.environment['SHOTS'] != '1') return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first; // the whole window, dialogs included
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('../docs/integrated_$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
  });

  testWidgets('Classic tabs host every view; nothing is left pending', (t) async {
    final ws = await _open(t);
    for (final v in ViewId.values.take(classicViews)) {
      ws.showView(v.index);
      await _settle(t);
      expect(find.byType(hosted[v]!), findsWidgets, reason: v.name);
      expect(find.textContaining('Not wired yet'), findsNothing);
      expect(find.textContaining('Cannot compute'), findsNothing, reason: v.name);
      // Classic strength once showed nothing: the table must be there, not a progress bar
      if (v == ViewId.strength) expect(find.byType(DenseTable), findsWidgets);
    }
  });

  testWidgets('task presets and Alt+letter view keys', (t) async {
    final ws = await _open(t);
    const shown = {
      Preset.vargas: [VargasView], Preset.dasha: [DashaView, TransitView], Preset.kp: [KpView],
      Preset.jaimini: [JaiminiView], Preset.transit: [TransitView, PanchangView], Preset.match: [MatchPane],
    };
    for (final MapEntry(key: p, value: types) in shown.entries) {
      ws.act(Act.values[Act.presetNatal.index + p.index]);
      await _settle(t);
      expect(ws.preset, p);
      for (final ty in types) {
        expect(find.byType(ty), findsWidgets, reason: '$p $ty');
      }
      await _shot(t, p.name);
    }
    await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyK);
    await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await _settle(t);
    expect((ws.preset, ws.tab), (Preset.classic, ViewId.kp.index));
    expect(find.byType(KpView), findsOneWidget);
  });

  testWidgets('matchmaking is never blank: a prompt and partners first, then the score hero', (t) async {
    final ws = await _open(t);
    ws.act(Act.values[Act.presetNatal.index + Preset.match.index]);
    await _settle(t);
    expect(find.textContaining("Pick the partner's chart"), findsOneWidget);
    expect(find.text('New chart'), findsOneWidget);
    await t.tap(find.widgetWithText(ActionChip, 'Priya Sharma'));
    final score = find.textContaining(RegExp(r'^[\d.]+ / 36$'));
    for (var i = 0; i < 200 && score.evaluate().isEmpty; i++) { // the match runs off the UI thread
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump();
    }
    expect(find.textContaining(RegExp(r'^[\d.]+ / 36$')), findsOneWidget);
    expect(find.text('Ashtakoota'), findsOneWidget);
    await _shot(t, 'match_with_partner');
  });

  testWidgets('time cursor: shell -> views and views -> shell', (t) async {
    final ws = await _open(t);
    ws.act(Act.presetDasha);
    await _settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.bracketRight); // one day forward
    await _settle(t);
    expect(ws.cursor, DateTime.utc(2026, 12, 8, 6, 30));
    expect(t.widget<DashaView>(find.byType(DashaView)).cursor, ws.cursor);
    expect(t.widget<TransitView>(find.byType(TransitView)).cursor, ws.cursor);
    // touch: a long-press on the first maha dasha opens its menu; its start
    await t.longPress(find.descendant(of: find.byType(DashaView), matching: find.bySemanticsLabel(RegExp('^Mahadasha '))).first);
    await _settle(t);
    await t.tap(find.text('Set time to start').last);
    await _settle(t);
    final start = t.widget<DashaView>(find.byType(DashaView)).cursor;
    expect(ws.cursor, start);
    expect(start.isBefore(DateTime.utc(1985)), isTrue);
    expect(t.widget<TransitView>(find.byType(TransitView)).cursor, start);

    ws.act(Act.presetKp);
    await _settle(t);
    expect(t.widget<KpView>(find.byType(KpView)).cursorJd, closeTo(start.millisecondsSinceEpoch / 864e5 + 2440587.5, 1e-9));
  });

  testWidgets('chart tap selects the house in the Inspector; KP profile shows Placidus houses', (t) async {
    final ws = await _open(t);
    final chart = find.byType(KundliChart).first;
    await t.tapAt(t.getTopLeft(chart) + Offset(t.getSize(chart).width / 2, t.getSize(chart).height / 4)); // 1st house
    await _settle(t);
    expect(find.byType(Inspector), findsOneWidget);
    expect(ws.selected, isNotNull); // the house, or a body in it
    ws.select((planet: null, house: 1, dasha: null, varga: null));
    await _settle(t);
    expect(find.textContaining('House 1'), findsOneWidget);
    ws.select((planet: 'sun', house: null, dasha: null, varga: null));
    await _settle(t);
    // the Inspector's heading, in the Sun's colour
    expect(find.descendant(of: find.byType(Inspector), matching: find.text('Sun')), findsWidgets);
    for (final tab in ['Facts', 'Strength', 'Aspects', 'Hits', 'Yogas']) {
      expect(find.descendant(of: find.byType(Inspector), matching: find.text(tab)), findsOneWidget, reason: tab);
    }
    // the source is a footer under every tab, not a tab
    expect(find.textContaining('Swiss Ephemeris (sidereal, the profile\'s ayanamsa); star and sub lords: KP table'),
        findsOneWidget);
    await _shot(t, 'inspector');
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.byType(Inspector), findsNothing);

    expect(find.text('H'), findsOneWidget); // the planet table's house column (whole signs)
    final r = ws.current!.rec;
    ws.current!.rec = ChartRecord.fromJson(r.toJson()..['profile_id'] = 'kp');
    ws.act(Act.presetNatal);
    await _settle(t);
    expect(find.text('H (Placidus)'), findsOneWidget);
    expect(find.text('H'), findsNothing);
  });
}
