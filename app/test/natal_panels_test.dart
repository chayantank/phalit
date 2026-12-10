// The Natal first screen: dasha sub-periods against the engine, combustion, column
// dropping, the panel picker and ‹ ›, and the Inspector beside (not instead of) the grid.
import 'dart:io';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';


Future<WorkspaceState> _natal(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()..save(sampleChart());
  await t.pumpWidget(KundliApp(settings: AppSettings(db), engine: FakeEngine(), dbPath: ':memory:'));
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().first);
  await t.pumpAndSettle();
  return ws;
}

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    k.initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });

  test('antar and pratyantar lists divide like the engine; maha dashas follow on', () {
    for (final year in ['saura', 'savana', 'sidereal_year']) {
      final v = k.compute(jdUt: 2448093.878, lat: 26.9124, lon: 75.7873, ayanamsa: 'lahiri', trueNode: false,
          nowJd: 2461381.5, year: year);
      final [md, ad, pd] = [for (final d in v.dasha) (lord: d.lord, start: d.startJd, end: d.endJd)];
      bool same(Period a, Period b) => a.lord == b.lord && (a.start - b.start).abs() < 1e-6 && (a.end - b.end).abs() < 1e-6;
      expect(subPeriods(md).where((p) => same(p, ad)), hasLength(1), reason: year);
      expect(subPeriods(ad).where((p) => same(p, pd)), hasLength(1), reason: year);
      expect(subPeriods(md).last.end, closeTo(md.end, 1e-6));
      final next = mahaAfter(md, 1);
      expect((next.start, next.lord), (md.end, 'ketu')); // Mercury -> Ketu
      expect(same(mahaAfter(next, -1), md), isTrue);
    }
  });

  test('combustion comes from the engine and marks what the old screen heuristic marked (Surya Siddhanta 9.6-9)', () {
    // the orbs the screen used before engine_rs::combust; the marker must not change
    bool old(PlanetRow r, double sun) {
      final orb = const {'moon': 12.0, 'mars': 17.0, 'jupiter': 11.0, 'saturn': 15.0}[r.name] ??
          switch (r.name) { 'mercury' => r.retro ? 12.0 : 14.0, 'venus' => r.retro ? 8.0 : 10.0, _ => null };
      final d = (r.lon - sun) % 360;
      return orb != null && (d < orb || 360 - d < orb);
    }
    var marked = 0;
    for (var i = 0; i < 400; i++) {
      final v = k.compute(jdUt: 2440000.5 + i * 37.3, lat: 19.0, lon: 72.8, ayanamsa: 'lahiri', trueNode: false,
          nowJd: 2461381.5, year: 'saura');
      final sun = v.planets.firstWhere((p) => p.name == 'sun').lon;
      for (final r in [v.asc, ...v.planets]) {
        expect(r.combust, r.name != 'sun' && old(r, sun), reason: '${r.name} $i');
        if (r.combust) marked++;
      }
    }
    expect(marked, greaterThan(100));
  });

  testWidgets('a narrow table drops columns by priority and says so; the cue shows them all', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Material(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 200,
            child: DenseTable(
              columns: const [Col('Body'), Col('Sign'), Col('Dignity', priority: 2), Col('Pada', priority: 1)],
              rows: const [DenseRow(['Jupiter', 'Cancer', 'Exalted', '4'])],
            ),
          ),
        ),
      ),
    ));
    expect(find.text('Dignity'), findsNothing);
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('+2 ›'), findsOneWidget);
    await t.tap(find.text('+2 ›'));
    await t.pumpAndSettle();
    expect(find.text('Dignity'), findsOneWidget); // all of them, scrolling sideways
    expect(find.text('Exalted'), findsOneWidget);
  });

  testWidgets('natal: 40/24/36 over the planet table; picker, ‹ ›, auto-saved; the Inspector keeps the grid', (t) async {
    final ws = await _natal(t, const Size(1440, 900));
    final w = [for (final p in [ChartPanel, VargaPanel, DashaPanel]) t.getSize(find.byType(p)).width];
    expect(w[0] / w[2], closeTo(40 / 36, 0.05));
    expect(w[1] / w[2], closeTo(24 / 36, 0.05));
    expect(t.getSize(find.byType(PositionsPanel)).width, greaterThan(w[0] + w[1]));
    expect(find.byType(TransitPanel), findsNothing);
    expect(find.text('Avakhada'), findsOneWidget);

    await t.tap(find.byTooltip('Next').first); // Rasi (D1) -> D2
    await t.pumpAndSettle();
    expect(ws.current!.focusVarga, 2);

    await t.tap(find.text('▾ ').at(1)); // the Navamsa panel's picker
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'D10');
    await t.pump();
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(ws.current!.varga, 10);

    await t.tap(find.text('▾ ').at(3)); // the planet table: change the pane
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'AV');
    await t.pump();
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(ws.layout(Preset.natal)[3].views, [ViewId.ashtakavarga]);
    expect(ws.db.setting('layout2_natal'), contains('"ashtakavarga"'));

    ws.select((planet: 'mars', house: null, dasha: null, varga: null));
    await settle(t);
    await t.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget); // the presets only: the grid is not split into tabs
    expect(find.byType(VargaPanel), findsOneWidget);
  });
}
