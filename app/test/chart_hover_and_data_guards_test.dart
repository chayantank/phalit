// Chart hover (tooltip, drishti, the hovered planet in every table), the Inspector tabs, the
// Classic preset's fixed chart column, labelled header buttons, header and chip wording, the Transit preset's chart,
// and the data-loss guards (stale open charts, options while the form is docked, lenient birth_local,
// the database path, Delete in the database search, one compute per input).
import 'dart:io';

import 'package:app/charts/kundli_chart.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/shortcuts.dart' show Act;
import 'package:app/shell/workspace.dart';
import 'package:app/theme/theme.dart';
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

class _Counting extends FakeEngine {
  int computes = 0;
  @override
  ChartView compute(double jdUt, double lat, double lon,
      {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) {
    computes++;
    return super.compute(jdUt, lat, lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
  }
}

Future<WorkspaceState> _open(WidgetTester t, {Size size = const Size(1440, 900), ChartDb? db, Engine? engine}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  db ??= ChartDb.memory()..save(sampleChart());
  await t.pumpWidget(
    KundliApp(settings: AppSettings(db, path: 'test.db'), engine: engine ?? FakeEngine(), dbPath: ':memory:'),
  );
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().first);
  await settle(t);
  await t.pumpAndSettle();
  return ws;
}

final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

Finder _lagnaChart() => find.descendant(of: find.byType(ChartPanel), matching: find.byType(KundliChart)).first;

/// The centre of [abbr]'s label in the Lagna chart.
Offset _label(WidgetTester t, String abbr) {
  final chart = _lagnaChart();
  final w = t.widget<KundliChart>(chart);
  final l = ChartLayout.compute(
    data: w.data,
    style: w.style,
    side: t.getSize(chart).width,
    baseStyle: Theme.of(t.element(chart)).textTheme.bodyMedium!,
    tokens: t.element(chart).tokens,
    showDegrees: w.showDegrees,
  );
  final r = l.cells.expand((c) => c.bodyRects).firstWhere((b) => b.$2.abbr == abbr).$1;
  return t.getTopLeft(chart) + r.center;
}

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    k.initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });
  tearDown(() => hoveredPlanet.value = null);

  test('graha drishti from BPHS 26.2-5: 7th for all, Mars 4/8, Jupiter 5/9, Saturn 3/10; none for the nodes', () {
    expect(aspectedSigns('mars', 0), [3, 6, 7]);
    expect(aspectedSigns('jupiter', 11), [3, 5, 7]);
    expect(aspectedSigns('saturn', 9), [11, 3, 6]);
    expect(aspectedSigns('sun', 4), [10]);
    expect(aspectedSigns('rahu', 4), isEmpty);
    expect(aspectedSigns('lagna', 4), isEmpty);
  });

  testWidgets('hover a planet on the chart: tooltip with its lords, shared hover; a table name hovers it too', variant: _mac,
      (t) async {
    await _open(t);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(_label(t, 'Ma'));
    await t.pump(const Duration(seconds: 2)); // the tooltip's wait
    expect(hoveredPlanet.value, 'mars');
    expect(find.textContaining('Mars · ', findRichText: true), findsWidgets);
    expect(find.textContaining('Star lord: Moon', findRichText: true), findsOneWidget); // FakeEngine's star lord
    expect(find.textContaining('Transit: ', findRichText: true), findsOneWidget);
    // the planet table highlights Mars's name
    final cell = find.descendant(of: find.byType(PositionsPanel), matching: find.text('Ma')).first;
    expect(t.widget<Text>(cell).style?.backgroundColor, isNotNull);
    await mouse.moveTo(Offset.zero);
    await t.pumpAndSettle();
    expect(hoveredPlanet.value, isNull);

    // the other way: a name in the table sets the shared hover (the charts outline it and draw its drishti)
    await mouse.moveTo(t.getCenter(find.descendant(of: find.byType(PositionsPanel), matching: find.text('Sa ℞')).first));
    await t.pump();
    expect(hoveredPlanet.value, 'saturn');
    expect(find.byType(KundliChart), findsWidgets);
    await mouse.moveTo(Offset.zero);
    await t.pumpAndSettle();
  });

  testWidgets('Inspector: title in the planet colour, five tabs; aspects, hits, strength, yogas; source footer', variant: _mac,
      (t) async {
    final ws = await _open(t, size: const Size(1700, 1000));
    ws.select((planet: 'mars', house: null, dasha: null, varga: null));
    await settle(t);
    final insp = find.byType(Inspector);
    final title = find.descendant(of: insp, matching: find.text('Mars')).first;
    expect(t.widget<Text>(title).style!.color, t.element(title).tokens.planet('mars'));
    Future<void> tab(String name) async {
      final f = find.descendant(of: insp, matching: find.text(name));
      await t.ensureVisible(f);
      await t.tap(f);
      await settle(t);
      await t.pumpAndSettle();
    }

    // FakeEngine: Mars at 74° (Gemini, sign 2), lagna Aquarius (10)
    await tab('Aspects');
    expect(find.text('Aspects houses'), findsOneWidget);
    expect(find.textContaining('BPHS 26.2-5'), findsOneWidget);
    await tab('Hits');
    expect(find.textContaining('next 12 months'), findsWidgets);
    await tab('Strength');
    expect(find.text('Shadbala'), findsOneWidget);
    // the source is a footer under every tab; the "Rules present: Lahiri..." row is gone
    expect(find.textContaining('Options used: '), findsOneWidget);
    expect(find.textContaining('Lahiri · mean node · whole-sign houses'), findsNothing);
    expect(find.textContaining('Saura,'), findsNothing);
    expect(find.textContaining('365.2422'), findsNothing);

    // a house: no Strength tab
    ws.select((planet: null, house: 4, dasha: null, varga: null));
    await settle(t);
    expect(find.descendant(of: insp, matching: find.text('Strength')), findsNothing);
    expect(find.descendant(of: insp, matching: find.text('Aspects')), findsOneWidget);

    // a house tapped in D10: that varga's house (its own lagna sign and occupants), not the birth chart's
    final f = ws.focused(ws.current!);
    final d10 = f.engine.vargaSigns([for (final r in f.rows) r.lon], 10);
    expect(d10.first, isNot(f.view!.asc.sign)); // the canned chart: D10 lagna differs from D1
    ws.select((planet: null, house: 1, dasha: null, varga: 10));
    await settle(t);
    expect(find.descendant(of: insp, matching: find.textContaining('(D10) · House 1')), findsOneWidget);
    expect(find.descendant(of: insp, matching: find.text(signNames[d10.first])), findsWidgets);
    expect(find.descendant(of: insp, matching: find.text('Aspects')), findsNothing); // those read the birth chart
  });

  test('transit hits: runs of days in or aspecting a sign, from the cursor', () {
    final db = ChartDb.memory()..save(sampleChart());
    final f = Focused(OpenChart(db.list().first), FakeEngine(), DateTime.utc(2026, 1, 1));
    // FakeEngine's slow planets drift 0.1°/day: Jupiter at 148° + 0.1·days
    final hits = transitHits(f, 4);
    expect(hits, isNotEmpty);
    expect(hits.map((h) => h.$1), contains('jupiter'));
    for (final (_, _, from, to) in hits) {
      expect(to == null || to > from, isTrue);
    }
  });

  testWidgets('Classic: Rasi and a varga in a fixed column on every tab, not stretched; tablet without overflow',
      variant: _mac, (t) async {
    for (final size in [const Size(1280, 800), const Size(1440, 900), const Size(1920, 1080), const Size(800, 1280)]) {
      final ws = await _open(t, size: size);
      ws.setPreset(Preset.classic);
      ws.update(() => ws.tab = 0); // the state outlives pumpWidget between sizes
      await settle(t);
      await t.pumpAndSettle();
      expect(find.byType(ChartPanel), findsOneWidget);
      expect(find.byType(VargaPanel), findsOneWidget);
      final panel = t.getSize(find.byType(ChartPanel));
      final chart = t.getSize(_lagnaChart());
      // the chart fills its panel's width; the height left over is the title, legend and caption, not empty space
      expect(panel.width - chart.width, lessThan(40), reason: '$size');
      expect(panel.height - chart.height, lessThan(140), reason: '$size');
      for (final name in ['Positions', 'Dasha', 'Yogas']) {
        final tabF = find.descendant(of: find.byType(TabBar), matching: find.text(name)).last;
        await t.ensureVisible(tabF);
        await t.pumpAndSettle();
        await t.tap(tabF);
        await settle(t);
        await t.pumpAndSettle();
        expect(find.byType(ChartPanel), findsOneWidget, reason: name);
        expect(ws.tab, ViewId.values.indexWhere((v) => viewTitle(L.of(t.element(find.byType(Workspace))), v) == name),
            reason: name);
      }
    }
  });

  testWidgets('icon buttons labelled (tooltip and semantics); F11 presents; header in D°M′; year chip a word',
      variant: _mac, (t) async {
    final ws = await _open(t);
    for (final label in ['Inspector', 'Layout', 'Present']) {
      expect(find.text(label), findsWidgets, reason: label); // labelled, the key in the tooltip
    }
    expect(find.byTooltip('Display and language'), findsOneWidget); // ⚙ is icon-only
    expect(find.bySemanticsLabel(RegExp('Display and language')), findsWidgets);
    expect(find.textContaining('18°31′N 73°51′E'), findsWidgets);
    expect(find.textContaining('18.5196'), findsNothing);
    expect(find.textContaining('Saura ▾', findRichText: true), findsOneWidget); // the value; "Year" in the tooltip
    expect(find.byTooltip(RegExp('^Year')), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.f11);
    await t.pumpAndSettle();
    expect(ws.present, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    // narrow header (tablet portrait): icons only, each with its label in the tooltip and for screen readers
    await _open(t, size: const Size(800, 1280));
    ws.update(() {});
    for (final tip in ['Edit', 'Report', 'Present']) {
      expect(find.bySemanticsLabel(tip), findsWidgets, reason: tip);
      expect(find.byTooltip(RegExp('^$tip')), findsWidgets, reason: tip);
    }
  });

  testWidgets('docked form on a tablet: the header fits (no overflow)', variant: _mac, (t) async {
    final ws = await _open(t, size: const Size(800, 1280));
    await ws.editChart();
    await t.pumpAndSettle();
    expect(ws.form, isNotNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('Transit preset: the natal + transit chart first', variant: _mac, (t) async {
    final ws = await _open(t);
    ws.setPreset(Preset.transit);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.byType(TransitChartPanel), findsOneWidget);
    expect(find.text('Natal + transit'), findsWidgets);
  });

  testWidgets('Now chart: to the minute, with IST', variant: _mac, (t) async {
    final ws = await _open(t);
    ws.openNow();
    await t.pumpAndSettle();
    expect(ws.current!.rec.birthLocal.endsWith(':00'), isTrue);
    expect(find.textContaining(RegExp(r'\d\d:\d\d IST')), findsWidgets);
    expect(find.textContaining('UTC+05:30'), findsNothing);
  });

  testWidgets('an edit in the database reaches the open chart; an option change never writes the stale copy '
      'back nor un-trashes', variant: _mac, (t) async {
    final ws = await _open(t);
    final db = ws.db;
    final id = ws.current!.rec.id;
    // the database screen saves a new birth time while the chart is open, then closes
    db.save(ChartRecord.fromJson(db.get(id)!.toJson()..['birth_local'] = '1984-03-12T07:40:00'));
    final nav = Navigator.of(t.element(find.byType(Workspace)));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await t.pumpAndSettle();
    nav.pop();
    await t.pumpAndSettle();
    expect(ws.current!.rec.birthLocal, '1984-03-12T07:40:00');
    // even a stale copy writes only its options
    ws.current!.rec = ChartRecord.fromJson(ws.current!.rec.toJson()..['birth_local'] = '1984-03-12T06:40:00');
    ws.setOption(Act.node, 'true');
    expect(db.get(id)!.birthLocal, '1984-03-12T07:40:00');
    expect(db.get(id)!.overrides['node'], 'true');
    db.trash(id);
    ws.setOption(Act.node, 'mean');
    expect(db.get(id), isNull);
  });

  testWidgets('no option change while the birth form is docked; a second form cancels the first', variant: _mac,
      (t) async {
    final ws = await _open(t);
    final db = ws.db;
    final before = db.list().length;
    await ws.newChart();
    await t.pumpAndSettle();
    ws.setOption(Act.ayanamsa, 'kp_new');
    await ws.pickOption(Act.ayanamsa);
    await t.pumpAndSettle();
    expect(db.list().length, before); // no "Untitled" saved
    expect(find.byType(PopupMenuItem<String>), findsNothing);
    final draft = ws.current!;
    await ws.editChart(); // F2 on the draft's chart: the first form goes
    await t.pumpAndSettle();
    expect(ws.open.contains(draft), isFalse);
  });

  testWidgets('birth_local without seconds or with a zone opens; the database path keys the workspace',
      variant: _mac, (t) async {
    final db = ChartDb.memory()
      ..save(ChartRecord.fromJson(sampleChart().toJson()..['birth_local'] = '1984-03-12T06:40'));
    await _open(t, db: db);
    expect(t.takeException(), isNull);
    expect(find.textContaining('12-03-1984'), findsWidgets);
    expect(t.widget<Workspace>(find.byType(Workspace)).key, const ValueKey('test.db'));
  });

  testWidgets('Delete in the database search field deletes a character, not the chart', variant: _mac, (t) async {
    final ws = await _open(t);
    ws.openDatabase();
    await t.pumpAndSettle();
    final field = find.descendant(of: find.byType(ChartDatabase), matching: find.byType(TextField)).first;
    await t.enterText(field, 'Ram');
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await t.pumpAndSettle();
    expect(ws.db.list(), hasLength(1));
  });

  testWidgets('one compute per chart and moment, however often the workspace rebuilds', variant: _mac, (t) async {
    final e = _Counting();
    final ws = await _open(t, engine: e);
    final n = e.computes;
    for (var i = 0; i < 5; i++) {
      ws.update(() {});
      await t.pump();
    }
    expect(e.computes, n);
  });
}
