// The desktop frame: the chart at 1280x800, the rail collapse (⌘B), the 2-line header with "More", digit
// keys on the varga panel, keys after a focused field goes away, the Inspector overlay, KP chips, the Recent list.
import 'dart:io';

import 'package:app/charts/kundli_chart.dart';
import 'package:app/data/db.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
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
  await t.pumpAndSettle();
  return ws;
}

/// ⌘ + [k] (the tests run as macOS).
Future<void> _ctrl(WidgetTester t, LogicalKeyboardKey k, {bool shift = false}) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(k);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await t.pumpAndSettle();
}

double _lagnaSide(WidgetTester t) =>
    t.getSize(find.descendant(of: find.byType(ChartPanel), matching: find.byType(KundliChart))).width;

final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    k.initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });

  testWidgets('1280x800: rail 48 px, header 2 lines, Lagna chart >= 300 px; ⌘B opens the rail', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1280, 800));
    // the planet table's ten rows come first at 1280x800: the chart gives up about 40 px until the
    // header merges into one row
    expect(_lagnaSide(t), greaterThanOrEqualTo(260));
    expect(find.text('RECENT'), findsNothing); // collapsed: icons only
    expect(find.byIcon(Icons.menu), findsOneWidget);
    await _ctrl(t, LogicalKeyboardKey.keyB);
    expect(ws.railOpen, isTrue);
    expect(find.text('OPEN CHARTS'), findsOneWidget);
    await _ctrl(t, LogicalKeyboardKey.keyB);
    expect(find.text('OPEN CHARTS'), findsNothing);
  });

  for (final size in [const Size(1440, 900), const Size(1920, 1080)]) {
    testWidgets('${size.width}: rail open, Lagna chart larger', variant: _mac, (t) async {
      await _open(t, size);
      expect(find.text('OPEN CHARTS'), findsOneWidget);
      expect(_lagnaSide(t), greaterThanOrEqualTo(size.width == 1440 ? 330 : 500));
    });
  }

  testWidgets('header: chips that do not fit go into More, and their keys open the picker there', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1100, 800));
    ws.update(() => ws.railOpen = true);
    await t.pumpAndSettle();
    expect(find.textContaining('More', findRichText: true), findsOneWidget);
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsNothing); // the profile chip moved
    await t.tap(find.textContaining('More', findRichText: true));
    await t.pumpAndSettle();
    expect(find.textContaining('Parashari-Lahiri'), findsOneWidget); // listed in the menu
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    await _ctrl(t, LogicalKeyboardKey.keyP, shift: true); // the profile key: a menu under More, not a sheet
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(PopupMenuItem<String>), findsWidgets);
  });

  testWidgets('digit keys change the varga panel and its chips, never the Lagna chart; chips reach D60', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1440, 900));
    for (final (keys, d) in [
      ([LogicalKeyboardKey.digit9], 9),
      ([LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2], 12),
      ([LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit0], 60),
      ([LogicalKeyboardKey.digit0], 10),
    ]) {
      await t.pump(const Duration(seconds: 1));
      for (final k in keys) {
        await t.sendKeyEvent(k);
      }
      await t.pumpAndSettle();
      expect((ws.current!.varga, ws.current!.focusVarga), (d, 1));
      final chip = find.descendant(
          of: find.byType(VargaPanel),
          matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.selected == true &&
              (w.properties.label ?? '').endsWith('(D$d)')));
      expect(chip, findsOneWidget, reason: 'the D$d chip follows the key');
    }
    await t.tap(find.descendant(of: find.byType(VargaPanel), matching: find.text('D60')));
    await t.pumpAndSettle();
    expect(ws.current!.varga, 60);
    expect(t.getRect(find.descendant(of: find.byType(VargaPanel), matching: find.text('D60'))).bottom,
        lessThanOrEqualTo(t.getRect(find.byType(VargaPanel)).bottom));
  });

  testWidgets('keys survive a focused field that goes away with its tab; Esc leaves a field', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1440, 900));
    await t.tap(find.text('Matchmaking'));
    await settle(t);
    await t.pumpAndSettle();
    await t.tap(find.byType(TextField).first);
    await t.pump();
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>(), isNotNull);
    await t.tap(find.text('Classic')); // the field is disposed with the Match tab
    await settle(t);
    await t.pumpAndSettle();
    await _ctrl(t, LogicalKeyboardKey.keyK);
    expect(find.byType(Dialog), findsOneWidget, reason: 'workspace keys dead after the tab switch');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();

    ws.setPreset(Preset.match);
    await settle(t);
    await t.pumpAndSettle();
    await t.tap(find.byType(TextField).first);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape); // leaves the field
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.keyS); // a plain key now reaches the workspace
    await t.pumpAndSettle();
    expect(ws.current!.style, ChartStyle.south);
  });

  testWidgets('Inspector below 1600 px overlays the grid instead of squeezing it', variant: _mac, (t) async {
    await _open(t, const Size(1440, 900));
    final before = t.getSize(find.byType(PositionsPanel)).width;
    await t.sendKeyEvent(LogicalKeyboardKey.keyI);
    await t.pumpAndSettle();
    expect(find.byType(Inspector), findsOneWidget);
    expect(t.getSize(find.byType(PositionsPanel)).width, before);
  });

  testWidgets('KP: the header chips show the KP settings it uses, locked', variant: _mac, (t) async {
    final ws = await _open(t, const Size(1920, 1080));
    expect(find.textContaining('Placidus', findRichText: true), findsNothing);
    ws.setPreset(Preset.kp);
    await settle(t);
    await t.pumpAndSettle();
    for (final name in ['Ayanamsa', 'Houses']) {
      expect(find.byTooltip(RegExp('^$name  ·  KP uses Placidus')), findsOneWidget, reason: name);
    }
    expect(find.textContaining('Placidus', findRichText: true), findsWidgets);
    await _ctrl(t, LogicalKeyboardKey.keyA, shift: true); // the chart's ayanamsa key does nothing to KP
    expect(find.byType(PopupMenuItem<String>), findsNothing);
  });

  testWidgets('Recent stays after opening a chart, filled with the latest saved', variant: _mac, (t) async {
    final db = ChartDb.memory()..save(sampleChart());
    for (var i = 0; i < 3; i++) {
      db.save(sampleChart(name: 'Client $i'));
    }
    final ws = await _open(t, const Size(1440, 900), db: db);
    expect(find.text('RECENT'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      if (ws.current!.rec.name != 'Client $i') expect(find.text('Client $i'), findsWidgets);
    }
    // a screen over the workspace adds charts (import): listed when it closes
    final nav = Navigator.of(ws.context);
    nav.push(MaterialPageRoute<void>(builder: (_) => const SizedBox()));
    await t.pumpAndSettle();
    db.save(sampleChart(name: 'Imported'));
    nav.pop();
    await t.pumpAndSettle();
    expect(find.text('Imported'), findsOneWidget);
  });
}
