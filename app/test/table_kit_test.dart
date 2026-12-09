// The shared table kit (PlanetCell, NowMark,
// dashaChain, fill columns, reveal), the quieter planet table, Hindi names in tables, Rahu/Ketu at 1280x800, the
// Inspector, the dasha hero at large text, Compare and the Avakhada.
import 'dart:io';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart' show utcFromJd;
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _natal(WidgetTester t, Size size, {String? lang}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()..save(sampleChart());
  final s = AppSettings(db)..language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().first);
  await settle(t);
  await t.pumpAndSettle();
  return ws;
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      locale: locale,
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Material(child: child),
    );

final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

Finder _in<T>(Finder f) => find.descendant(of: find.byType(T), matching: f);

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    k.initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });
  tearDown(() => hoveredPlanet.value = null);

  test('F-5: one dasha chain format, en dashes', () {
    expect(dashaChain(['mercury', 'sun', 'venus'], const Terms()), 'Me–Su–Ve');
    expect(dashaChain(['mercury', 'sun'], const Terms(hindi: true)), 'बु–सू');
  });

  testWidgets('F-5/F-12: PlanetCell carries ℞ / c (Hindi व / अ), none on the nodes; tables measure it; it hovers', variant: _mac,
      (t) async {
    await t.pumpWidget(_app(DenseTable(
      columns: const [Col('Pl'), Col('Sign')],
      rows: const [
        DenseRow([PlanetCell('saturn', retro: true, combust: true), 'Sg']),
        DenseRow([PlanetCell('rahu', retro: true), 'Cp']),
        DenseRow([PlanetCell('mercury', full: true), 'Cn']),
      ],
    )));
    expect(find.text('Sa ℞ c'), findsOneWidget);
    expect(find.text('Ra'), findsOneWidget);
    expect(find.text('Mercury'), findsOneWidget);
    // measured like text: the column is as wide as "Mercury", so nothing is cut
    final cell = t.renderObject<RenderParagraph>(find.descendant(of: find.text('Mercury'), matching: find.byType(RichText)));
    expect(cell.didExceedMaxLines, isFalse);
    final style = t.widget<Text>(find.text('Mercury')).style!;
    expect((style.color, style.fontWeight), (t.element(find.text('Mercury')).tokens.planet('mercury'), FontWeight.w600));

    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(find.text('Mercury')));
    await t.pump();
    expect(hoveredPlanet.value, 'mercury');
    expect(t.widget<Text>(find.text('Mercury')).style!.backgroundColor, isNotNull);

    await t.pumpWidget(_app(const PlanetCell('saturn', retro: true, combust: true), locale: const Locale('hi')));
    await t.pumpAndSettle();
    expect(find.text('श व अ'), findsOneWidget);
  });

  testWidgets('NowMark says "now" in the accent; a table measures it', variant: _mac, (t) async {
    await t.pumpWidget(_app(const DenseTable(columns: [Col('Lord'), Col('')], rows: [DenseRow(['Su', NowMark()])])));
    expect(t.widget<Text>(find.text('now')).style!.color, t.element(find.text('now')).tokens.accent);
    expect(t.renderObject<RenderParagraph>(find.text('now')).didExceedMaxLines, isFalse);
    expect(t.getSize(find.text('now')).height, lessThan(20)); // one line, not wrapped letter by letter
  });

  testWidgets('DenseTable: a fill column takes the spare width; reveal scrolls the running row into view', variant: _mac, (t) async {
    await t.pumpWidget(_app(Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 600,
        height: 24 * 5.0 + 28,
        child: DenseTable(
          reveal: 15,
          columns: const [Col('A'), Col('Nak', fill: true), Col('H', numeric: true)],
          rows: [for (var i = 0; i < 20; i++) DenseRow(['r$i', 'n', '$i'])],
        ),
      ),
    )));
    await t.pumpAndSettle();
    // the fill column doubles, the others stay at their content width, the rest stays empty
    expect(t.getTopLeft(find.text('Nak')).dx, lessThan(80)); // A stays at its content width
    expect(t.getTopLeft(find.text('H')).dx - t.getTopLeft(find.text('Nak')).dx,
        greaterThan(2 * t.getSize(find.text('Nak')).width + 2 * Space.m));
    expect(t.getTopRight(find.text('H')).dx, lessThan(400));
    expect(find.text('r15'), findsOneWidget);
    expect(find.text('r0'), findsNothing);
  });

  testWidgets('F-1: at 1280x800 the planet table shows all ten rows, Rahu and Ketu included', variant: _mac, (t) async {
    await _natal(t, const Size(1280, 800));
    final panel = t.getRect(find.byType(PositionsPanel));
    for (final abbr in ['As', 'Ra', 'Ke']) {
      expect(panel.contains(t.getRect(_in<PositionsPanel>(find.text(abbr))).bottomCenter), isTrue, reason: abbr);
    }
  });

  testWidgets('F-6: no R / C columns; ℞ in the Pl cell; dignity is a plain word, blank for the nodes', variant: _mac, (t) async {
    await _natal(t, const Size(1440, 900));
    expect(_in<PositionsPanel>(find.text('R')), findsNothing);
    expect(_in<PositionsPanel>(find.text('C')), findsNothing);
    expect(_in<PositionsPanel>(find.textContaining('Sa ℞')), findsOneWidget); // FakeEngine: Saturn retrograde
    expect(_in<PositionsPanel>(find.byType(StatusTag)), findsNothing);
    expect(_in<PositionsPanel>(find.text('—')), findsNothing);
  });

  testWidgets('F-7: Hindi tables spell signs out and head the lords नक्षत्रेश / उप-स्वामी', variant: _mac, (t) async {
    await _natal(t, const Size(1440, 900), lang: 'hi');
    expect(_in<PositionsPanel>(find.text('नक्षत्रेश')), findsOneWidget);
    expect(_in<PositionsPanel>(find.text('उप-स्वामी')), findsOneWidget);
    expect(_in<PositionsPanel>(find.text('न.स्वा.')), findsNothing);
    expect(_in<PositionsPanel>(find.text('कुंभ')), findsWidgets); // the lagna 312°: Aquarius in full
  });

  testWidgets('F-15: Inspector title is the name with markers, tabs in one row without Source, source as a footer', variant: _mac,
      (t) async {
    final ws = await _natal(t, const Size(1700, 1000));
    ws.select((planet: 'saturn', house: null, dasha: null));
    await settle(t);
    final insp = find.byType(Inspector);
    expect(find.descendant(of: insp, matching: find.text('Saturn ℞')), findsOneWidget);
    expect(find.descendant(of: insp, matching: find.text('Source')), findsNothing);
    expect(find.descendant(of: insp, matching: find.textContaining('Source: ')), findsOneWidget);
    expect(find.descendant(of: insp, matching: find.text('Navamsa')), findsOneWidget);
    expect(find.descendant(of: insp, matching: find.text('Aspects houses')), findsOneWidget);
    final tabs = ['Facts', 'Strength', 'Aspects', 'Hits', 'Yogas'];
    final ys = {for (final s in tabs) t.getCenter(find.descendant(of: insp, matching: find.text(s))).dy};
    expect(ys, hasLength(1)); // one row
  });

  testWidgets('F-19: at 200 % text the dasha hero puts the dates on their own line, unclipped', variant: _mac,
      (t) async {
    final rec = sampleChart();
    final f = Focused(OpenChart(rec), FakeEngine(), utcFromJd(rec.jdUt + 100));
    await t.pumpWidget(_app(MediaQuery(
      data: const MediaQueryData(size: Size(300, 800), textScaler: TextScaler.linear(2)),
      child: Align(alignment: Alignment.topLeft, child: SizedBox(width: 300, height: 560, child: DashaPanel(f))),
    )));
    await t.pumpAndSettle();
    final until = _in<DashaPanel>(find.textContaining('to ')).first;
    expect(t.renderObject<RenderParagraph>(until).didExceedMaxLines, isFalse);
    final name = _in<DashaPanel>(find.text('Venus')).first;
    expect(t.getTopLeft(until).dy, greaterThan(t.getBottomLeft(name).dy - 1));
  });

  testWidgets('Compare: bodies as PlanetCells, the dasha as one chain', variant: _mac, (t) async {
    final ws = await _natal(t, const Size(1440, 900));
    ws.setPreset(Preset.compare);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.byType(PlanetCell), findsWidgets);
    expect(find.text('Ve'), findsWidgets); // FakeEngine's one-level dasha
    expect(find.textContaining(' / '), findsNothing);
  });

  testWidgets('F-16: Avakhada has the Moon sign and nakshatra, two columns from 360 px', variant: _mac, (t) async {
    await _natal(t, const Size(1440, 900));
    expect(find.text('Sign (Moon)'), findsOneWidget);
    expect(t.getCenter(find.text('Varna')).dx, lessThan(t.getCenter(find.text('Yunja')).dx));
  });
}
