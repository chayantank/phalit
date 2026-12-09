// The frame: key caps only on the search pill, value-only chips that follow the view, the
// chart style out of the chips, birth data once, a one-row header below 860 px, the palette's sections, the time
// bar's "Step moves", the collapsed rail's avatars, the database's "Last used", the place in the UI language.
import 'dart:io';

import 'package:app/data/db.dart';
import 'package:app/charts/kundli_chart.dart' show ChartStyle;
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/shell/command_palette.dart';
import 'package:app/shell/dasha_hero.dart' show RunningDashaLine;
import 'package:app/shell/shortcuts.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/ui/format.dart' show atHome;
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _open(WidgetTester t, Size size, {ChartDb? db}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  db ??= ChartDb.memory()..save(sampleChart());
  await t.pumpWidget(KundliApp(settings: AppSettings(db), engine: FakeEngine(), dbPath: ':memory:'));
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().first);
  await settle(t);
  await t.pumpAndSettle();
  return ws;
}

final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

/// The top of the preset tabs: the header's height.
double _headerHeight(WidgetTester t) => t.getTopLeft(find.byType(TabBar).first).dy;

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    k.initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });

  testWidgets('F-8: key caps only on Search; chips show values, their names in tooltips; no Style chip; birth data once',
      variant: _mac, (t) async {
    await _open(t, const Size(1440, 900));
    expect(find.byType(KeyCap), findsOneWidget); // ⌘K on the search pill
    expect(find.byTooltip(RegExp('^Edit.*F2')), findsWidgets); // the keys moved into the tooltips
    expect(find.byTooltip(RegExp('^Report  ⌘P')), findsOneWidget);
    expect(find.textContaining('Ayanamsa Lahiri', findRichText: true), findsNothing);
    expect(find.textContaining('Lahiri 23', findRichText: true), findsWidgets);
    for (final name in ['Ayanamsa', 'Node', 'Houses', 'Year', 'Profile']) {
      expect(find.byTooltip(RegExp('^$name')), findsOneWidget, reason: name);
    }
    expect(find.byTooltip(RegExp('^Style')), findsNothing);
    // the rail is open and shows the birth data: the header gives the name, sex and grade only
    expect(find.textContaining('12-03-1984 (Monday)'), findsNothing); // the rail has "12-03-1984 · Monday"
    expect(find.textContaining('Pune, Maharashtra'), findsOneWidget);
    expect(find.textContaining('Accuracy B'), findsNWidgets(2)); // the rail's line and the header's tag
  });

  testWidgets('F-8: the collapsed rail leaves the birth line in the header; the chart style is in ⚙', variant: _mac,
      (t) async {
    final ws = await _open(t, const Size(1280, 1000));
    expect(find.textContaining('12-03-1984 (Monday)'), findsOneWidget); // the header's birth line
    await t.tap(find.byTooltip('Display and language'));
    await t.pumpAndSettle();
    expect(find.text('Chart style'.toUpperCase()), findsOneWidget);
    await t.tap(find.text('South'));
    await t.pumpAndSettle();
    expect(ws.current!.style, ChartStyle.south);
  });

  testWidgets('F-1: below 860 px the header is one row; the birth line moves into the name tooltip', variant: _mac,
      (t) async {
    await _open(t, const Size(1280, 1000));
    final two = _headerHeight(t);
    await _open(t, const Size(1280, 800));
    final one = _headerHeight(t);
    // ignore: avoid_print
    print('header: $two px on two lines, $one px on one row (frees ${two - one} px)');
    expect(one, lessThanOrEqualTo(two - 24));
    expect((t.getCenter(find.byType(RunningDashaLine)).dy - t.getCenter(find.text('Ramesh Kumar').first).dy).abs(),
        lessThan(4));
    expect(find.textContaining('12-03-1984 (Monday)'), findsNothing);
    expect(find.byTooltip(RegExp('12-03-1984')), findsOneWidget);
  });

  testWidgets('F-2: on KP the chips show KP New, Placidus and the KP profile, locked; never Parashari-Lahiri',
      variant: _mac, (t) async {
    final ws = await _open(t, const Size(1920, 1080));
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsOneWidget);
    ws.setPreset(Preset.kp);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsNothing);
    // the locked chip never shows the chart's Lahiri degrees (KP's own settings line may show KP New's)
    final ayChip = find.byTooltip(RegExp('^Ayanamsa  ·  KP uses Placidus'));
    expect(find.descendant(of: ayChip, matching: find.textContaining(RegExp(r'\d'), findRichText: true)), findsNothing);
    for (final name in ['Ayanamsa', 'Houses', 'Profile']) { // the node follows the chart's profile (KP round)
      expect(find.byTooltip(RegExp('^$name  ·  KP uses Placidus')), findsOneWidget, reason: name);
    }
    expect(find.byTooltip(RegExp('^Profile')), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyH);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
    expect(find.byType(PopupMenuItem<String>), findsNothing); // the houses key does nothing to KP
  });

  testWidgets('F-2: the tablet chips follow its KP page',
      variant: TargetPlatformVariant.only(TargetPlatform.android), (t) async {
    final ws = await _open(t, const Size(1000, 1300));
    expect(find.byTooltip(RegExp('^Profile  ·  KP uses')), findsNothing);
    ws.openViewPage(ViewId.kp.index);
    await settle(t);
    await t.pumpAndSettle();
    // batch D: the tablet KP page drops the chip strip (KP shows its own settings line), so no Lahiri chip shows
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsNothing);
    expect(find.byTooltip(RegExp('^Ayanamsa  ·  ')), findsNothing);
  });

  testWidgets('F-9: no banner; Vargas and Jaimini follow a Raman chart and lock only the houses at whole sign',
      variant: _mac, (t) async {
    final ws = await _open(t, const Size(1920, 1080));
    ws.setOption(Act.ayanamsa, 'raman');
    ws.setOption(Act.houses, 'sripati');
    ws.setPreset(Preset.vargas);
    await settle(t);
    await t.pumpAndSettle();
    // no banner; the views carry a small whole-sign caption instead
    expect(find.byKey(const ValueKey('fixedBanner')), findsNothing);
    expect(find.byTooltip(RegExp('^Ayanamsa  ·  Vargas, strength')), findsNothing); // the views use the chart's
    expect(find.byTooltip(RegExp('^Houses  ·  Vargas, strength')), findsOneWidget);
    expect(find.textContaining('Raman', findRichText: true), findsWidgets);
    ws.setPreset(Preset.jaimini);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.byTooltip(RegExp('^Houses  ·  Vargas, strength')), findsOneWidget);
  });

  testWidgets('F-24: the palette in sections; "Chart for now"', variant: _mac, (t) async {
    await _open(t, const Size(1440, 900));
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyK);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
    expect(find.text('CHARTS'), findsOneWidget);
    expect(find.text('Chart for now'), findsOneWidget);
    expect(find.textContaining('horary'), findsNothing);
    await t.enterText(find.byType(TextField), 'now');
    await t.pumpAndSettle();
    final charts = t.getTopLeft(find.text('CHARTS')).dy, time = t.getTopLeft(find.text('TIME')).dy;
    expect(t.getTopLeft(find.text('Chart for now')).dy, inExclusiveRange(charts, time));
    expect(t.getTopLeft(find.descendant(of: find.byType(Dialog), matching: find.text('Time cursor to now'))).dy, greaterThan(time)); // the cursor to now, under Time
  });

  testWidgets('F-30: "Step moves: Transit time ▾"; its menu starts Rectify', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1440, 900));
    expect(find.text('Moving'), findsNothing);
    await t.tap(find.textContaining('Transit time', findRichText: true));
    await t.pumpAndSettle();
    await t.tap(find.text('Birth (rectify)').last);
    await t.pumpAndSettle();
    expect(ws.rectifying, isNotNull);
  });

  // the cursor is shown and typed in the device's zone (atHome); run with TZ=America/New_York to check off IST
  testWidgets('Go to date: the typed time is the time the bar then shows, in any machine zone', variant: _mac,
      (t) async {
    final ws = await _open(t, const Size(1440, 900));
    ws.goToDate();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '01-06-2026 14:30');
    await t.tap(find.text('Go'));
    await t.pumpAndSettle();
    expect(find.textContaining('01-06-2026 14:30'), findsWidgets);
    expect(atHome(ws.cursor).local, DateTime.utc(2026, 6, 1, 14, 30));
  });

  testWidgets('F-21: the collapsed rail shows initials in a circle, an icon for the Now chart', variant: _mac,
      (t) async {
    await _open(t, const Size(1280, 800));
    expect(find.descendant(of: find.byType(CircleAvatar), matching: find.text('RK')), findsOneWidget);
    expect(find.descendant(of: find.byType(CircleAvatar), matching: find.byIcon(Icons.schedule)), findsOneWidget);
    expect(WorkspaceState.initials('आशा वर्मा'), 'आव');
    expect(WorkspaceState.initials('Cher'), 'C');
  });

  testWidgets('F-23: database "Last used" is relative, the grade explained, Lagna/Moon/dasha columns on demand',
      variant: _mac, (t) async {
    final ws = await _open(t, const Size(1440, 900));
    ws.openDatabase();
    await t.pumpAndSettle();
    expect(find.text('Last used'), findsOneWidget);
    expect(find.text('just now'), findsOneWidget); // opened by _open
    expect(find.byTooltip('B · rounded'), findsOneWidget);
    expect(find.text('Moon'), findsNothing);
    await t.tap(find.byIcon(Icons.more_vert));
    await t.pumpAndSettle();
    await t.tap(find.text('Lagna, Moon and dasha columns'));
    await t.pumpAndSettle();
    expect(find.text('Moon'), findsWidgets);
  });

  test('"Last used" reads minutes, hours, days, then the date', () {
    final l = lookupL(const Locale('en'));
    final c = sampleChart()..opened = DateTime.utc(2026, 12, 1, 10).toIso8601String();
    final at = DateTime.utc(2026, 12, 1, 10);
    expect(lastUsed(l, c, at.add(const Duration(seconds: 20))), 'just now');
    expect(lastUsed(l, c, at.add(const Duration(minutes: 5))), '5 min ago');
    expect(lastUsed(l, c, at.add(const Duration(hours: 2))), '2 h ago');
    expect(lastUsed(l, c, at.add(const Duration(days: 3))), '3 d ago');
    expect(lastUsed(l, c, at.add(const Duration(days: 40))), '01-12-2026');
  });

  test('F-25: a place stored in Devanagari reads in English from the atlas', () {
    final before = ChartDb.englishPlace;
    addTearDown(() => ChartDb.englishPlace = before);
    ChartDb.englishPlace = (id, name, lat, lon) => name.startsWith('जयपुर') ? 'Jaipur, Rajasthan' : null;
    final hi = ChartRecord.fromJson(sampleChart().toJson()
      ..['place_name'] = 'जयपुर, राजस्थान, IN'
      ..['place_id'] = null);
    expect(hi.placeFor(hindi: false), 'Jaipur, Rajasthan'); // no place id: by name and coordinates
    expect(sampleChart().placeFor(hindi: false), 'Pune, Maharashtra, IN'); // typed in English: kept
  });
}
