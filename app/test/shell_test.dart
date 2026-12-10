import 'package:app/data/db.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/compare.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/present.dart';
import 'package:app/shell/shortcuts.dart';
import 'package:app/shell/time_bar.dart' show timeSteps;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<AppSettings> _app(WidgetTester t, Size size, {String? lang}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()..save(sampleChart());
  final s = AppSettings(db)..homePlace = WorkspaceState.placeOf(sampleChart()); // Pune, chosen as home
  if (lang != null) s.language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
  return s;
}

Future<void> _ctrl(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await t.sendKeyEvent(k);
  await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await t.pumpAndSettle();
}

/// Opens the sample chart through the command palette (Ctrl+K, type, Enter).
Future<void> _openViaPalette(WidgetTester t) async {
  await _ctrl(t, LogicalKeyboardKey.keyK);
  await t.enterText(find.byType(TextField), 'open ramesh');
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pumpAndSettle();
}

void main() {
  // The hosted views call the Rust core directly (host build: see test/views/time_views_test.dart).
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('relaunch: the chart last looked at, not the Now chart', (t) async {
    t.view.physicalSize = const Size(400, 860);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = sampleChart();
    final db = ChartDb.memory()
      ..save(a)
      ..markOpened(a.id);
    await t.pumpWidget(KundliApp(settings: AppSettings(db), engine: FakeEngine(), dbPath: ':memory:'));
    await t.pumpAndSettle();
    expect(t.state<WorkspaceState>(find.byType(Workspace)).current!.rec.id, a.id);
  });

  testWidgets('desktop: palette opens a chart, panels, settings line, time stepper, presets, derived chart', (t) async {
    await _app(t, const Size(1400, 900));
    expect(find.text('Now · Pune'), findsWidgets); // never an empty start: the Now chart (rail, header)
    expect(find.text('RECENT'), findsOneWidget);
    await _openViaPalette(t);
    expect(find.text('Ramesh Kumar'), findsWidgets); // open-chart card, header
    for (final p in ['Planets', 'Avakhada', 'Rasi (D1)', 'Vimshottari']) {
      expect(find.text(p), findsWidgets);
    }
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsOneWidget); // the header chips
    // the year as a word on its chip; the day count only in the picker
    expect(find.textContaining('Saura', findRichText: true), findsOneWidget);
    expect(find.textContaining('365.2422', findRichText: true), findsNothing);
    expect(find.text('Active calculation settings'), findsNothing); // no status bar

    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    final before = ws.cursor;
    await t.sendKeyEvent(LogicalKeyboardKey.bracketRight); // ] = one step (1 day) forward
    await t.pumpAndSettle();
    expect(ws.cursor.difference(before), const Duration(days: 1));
    await t.sendKeyEvent(LogicalKeyboardKey.bracketLeft);
    await t.pumpAndSettle();
    expect(ws.cursor, before);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS); // S = South Indian style for the focused chart
    await t.pumpAndSettle();
    expect(ws.current!.style.name, 'south');

    await t.tap(find.text('Classic')); // the layout tabs
    await t.pumpAndSettle();
    expect(find.byType(TabBar), findsNWidgets(2)); // the layouts, and Classic's views
    expect(find.text('Ashtakavarga'), findsOneWidget);

    await t.tap(find.byTooltip('Open transit chart (derived)'));
    await t.pumpAndSettle();
    expect(find.text('Transit: Ramesh Kumar'), findsWidgets); // rail and header
    expect(find.text('follows the time cursor'), findsOneWidget);
    await _ctrl(t, LogicalKeyboardKey.keyW); // closes the derived chart
    expect(find.text('Transit: Ramesh Kumar'), findsNothing);
  });

  testWidgets('Ctrl+O opens the database; Enter opens the top hit', (t) async {
    await _app(t, const Size(1400, 900));
    await _ctrl(t, LogicalKeyboardKey.keyO);
    expect(find.text('Chart database'), findsWidgets);
    await t.enterText(find.byType(TextField), 'pune');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.textContaining('Parashari-Lahiri', findRichText: true), findsOneWidget);
    expect(find.text('Planets'), findsWidgets);
  });

  testWidgets('phone: bottom bar Chart / Dasha / Transit / More', (t) async {
    await _app(t, const Size(400, 860));
    expect(find.byType(NavigationBar), findsNothing); // starts on home, not a chart
    expect(find.text('EN'), findsNothing); // the language toggle left the app bar
    await _openViaPalette(t);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Vimshottari'), findsWidgets); // the dasha card under the chart
    await t.tap(find.text('Dasha').last);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.textContaining('Vimshottari'), findsWidgets); // the running-dasha hero
    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    expect(find.text('Strength (shadbala)'), findsOneWidget);
  });

  testWidgets('language: one click and Ctrl+Shift+L switch live and persist; Ctrl+Shift+S names', (t) async {
    final s = await _app(t, const Size(1400, 900), lang: 'en');
    expect(find.text('EN'), findsNothing); // not in the rail any more: in the ⚙ menu
    await t.tap(find.byTooltip('Display and language'));
    await t.pumpAndSettle();
    expect(find.text('Jupiter'), findsOneWidget); // the names switch (English UI)
    await t.tap(find.text('हिन्दी'));
    await t.pumpAndSettle();
    expect((s.language, s.db.setting('language')), ('hi', 'hi'));
    expect(find.text('अभी · पुणे'), findsWidgets);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.pumpAndSettle();
    expect(find.text('Now · Pune'), findsWidgets);
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(s.names.name, 'sanskrit');
    expect(s.db.setting('names'), 'sanskrit');
  });

  testWidgets('Hindi UI, high contrast and zoom', (t) async {
    final s = await _app(t, const Size(1400, 900), lang: 'hi');
    expect(find.text('अभी · पुणे'), findsWidgets);
    s.zoom = 1.5;
    await t.pumpAndSettle();
    final mq = MediaQuery.of(t.element(find.byType(Workspace)));
    expect(mq.textScaler.scale(10), closeTo(15, 0.01));
  });

  testWidgets('keys: style, vargas by D-number, step unit, a setting key opens its picker (undo, marked, localised)',
      (t) async {
    final s = await _app(t, const Size(1400, 900));
    await _openViaPalette(t);
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyN); // Alt+N: North -> South
    await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await t.pumpAndSettle();
    expect(ws.current!.style.name, 'south');
    for (final (keys, d) in [
      ([LogicalKeyboardKey.digit9], 9), // 9 is D9
      ([LogicalKeyboardKey.digit0], 10),
      ([LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit6], 16), // two digits together
      ([LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit0], 60),
      ([LogicalKeyboardKey.digit2], 2),
    ]) {
      await t.pump(const Duration(seconds: 1));
      for (final k in keys) {
        await t.sendKeyEvent(k);
      }
      await t.pumpAndSettle();
      expect((ws.current!.varga, ws.current!.focusVarga), (d, 1)); // the varga panel, never the Lagna chart
    }
    await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight); // Alt+-> next step up: 1 week
    await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    final before = ws.cursor;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect((timeSteps[ws.step], ws.cursor.difference(before).inDays), ('1w', 7));

    Future<void> key(LogicalKeyboardKey k) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(k);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
    }

    // Ctrl+Shift+A never changes the ayanamsa blind; it opens the picker under its chip
    await key(LogicalKeyboardKey.keyA);
    expect(s.db.list().first.overrides, isEmpty);
    await t.tap(find.text('KP New').last);
    await t.pumpAndSettle();
    expect(find.text('Ayanamsa: KP New, for this chart'), findsOneWidget); // says what it did, with Undo
    expect(s.db.list().first.overrides, {'ayanamsa': 'kp_new'});
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(s.db.list().first.overrides, isEmpty);
    await key(LogicalKeyboardKey.keyA);
    await t.tap(find.text('KP New').last);
    await t.pumpAndSettle();
    await key(LogicalKeyboardKey.keyN);
    await t.tap(find.text('true').last);
    await t.pumpAndSettle();
    expect(find.text('●'), findsNWidgets(2)); // the override dots on the two chips
    expect(s.db.list().first.overrides, {'ayanamsa': 'kp_new', 'node': 'true'});
    expect(ws.focused(ws.current!).profile.ayanamsa, 'kp_new');

    s.language = 'hi';
    await t.pumpAndSettle();
    expect(find.textContaining('whole sign', findRichText: true), findsNothing);
    expect(find.textContaining('पूर्ण राशि', findRichText: true), findsWidgets); // the settings strip, and the chart caption
    expect(find.textContaining('स्पष्ट', findRichText: true), findsWidgets);
  });

  testWidgets('Inspector (I, row select, Esc), Present (F11, Esc), Compare (Ctrl+9)', (t) async {
    await _app(t, const Size(1400, 900));
    await _openViaPalette(t);
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    await t.sendKeyEvent(LogicalKeyboardKey.keyI);
    await t.pumpAndSettle();
    expect(find.byType(Inspector), findsOneWidget);
    expect(find.textContaining('Select a planet'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(PositionsPanel), matching: find.text('Su'))); // a planet table row
    await settle(t);
    await t.pumpAndSettle();
    expect(ws.selected?.planet, 'sun');
    expect(find.descendant(of: find.byType(Inspector), matching: find.text('Sun')), findsWidgets);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(Inspector), findsNothing);

    await t.sendKeyEvent(LogicalKeyboardKey.f11);
    await t.pumpAndSettle();
    expect(find.byType(PresentView), findsOneWidget);
    expect(find.text('Planets'), findsNothing); // no panels, no settings
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(PresentView), findsNothing);

    await _ctrl(t, LogicalKeyboardKey.digit9);
    expect(ws.preset, Preset.compare);
    expect(find.byType(ComparePane), findsOneWidget);
    expect(find.textContaining('B · Ramesh Kumar · KP'), findsOneWidget); // the same chart under another profile
    await t.tap(find.text('Overlay (bi-wheel)'));
    await t.pumpAndSettle();
    expect(find.textContaining(' + Ramesh Kumar'), findsOneWidget);
  });

  testWidgets('layout editing: remove a pane, saved per preset, reset', (t) async {
    final s = await _app(t, const Size(1400, 900));
    await _openViaPalette(t);
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    final panes = ws.layout(Preset.natal).expand((c) => c.views).length;
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyE);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(find.byTooltip('Remove pane'), findsNWidgets(panes));
    await t.tap(find.byTooltip('Remove pane').first);
    await t.pumpAndSettle();
    expect(ws.layout(Preset.natal).expand((c) => c.views).length, panes - 1);
    expect(s.db.setting('layout2_natal'), contains('"facts"'));
    expect(s.db.setting('layout2_natal'), isNot(contains('"chart"')));
    await t.tap(find.byTooltip('Move right').first);
    await t.pumpAndSettle();
    expect(ws.layout(Preset.natal)[1].views, [ViewId.varga]); // moved right within the top row
    await t.tap(find.text('Reset layout'));
    await t.pumpAndSettle();
    expect(ws.layout(Preset.natal).expand((c) => c.views).length, panes);
    expect(s.db.setting('layout2_natal'), '');
  });

  testWidgets('palette finds a varga by its Hindi name', (t) async {
    await _app(t, const Size(1400, 900));
    await _openViaPalette(t);
    t.state<WorkspaceState>(find.byType(Workspace)).current!.varga = 1;
    await _ctrl(t, LogicalKeyboardKey.keyK);
    await t.enterText(find.byType(TextField), 'नवांश');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(t.state<WorkspaceState>(find.byType(Workspace)).current!.varga, 9);
  });

  testWidgets('new chart docked in the rail: nothing pre-filled, live preview, Save & open; F2 edit: diff, Cancel',
      (t) async {
    final s = await _app(t, const Size(1400, 900));
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    final before = ws.open.length;
    await _ctrl(t, LogicalKeyboardKey.keyN);
    expect(find.byType(Dialog), findsNothing); // no modal
    expect(find.text('NEW CHART · LIVE PREVIEW'), findsOneWidget);
    expect(find.text('Preview · not saved'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape); // Esc closes the untitled chart
    await t.pumpAndSettle();
    expect(find.byType(BirthEntry), findsNothing);
    expect(ws.open.length, before);

    await _ctrl(t, LogicalKeyboardKey.keyN);
    final fields = find.descendant(of: find.byType(BirthEntry), matching: find.byType(TextField));
    await t.enterText(fields.first, 'Asha Verma 21/07/1990 2:35 pm Kolkata');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect((ws.current!.rec.name, ws.current!.rec.lat), ('Asha Verma', kolkata.lat)); // the panels follow the form
    expect(s.db.list().where((c) => c.name == 'Asha Verma'), isEmpty); // not saved yet
    await t.tap(find.text('Save & open'));
    await t.pumpAndSettle();
    expect(find.byType(BirthEntry), findsNothing);
    expect(s.db.list().firstWhere((c) => c.name == 'Asha Verma').birthLocal, '1990-07-21T14:35:00');

    await t.sendKeyEvent(LogicalKeyboardKey.f2); // edit in place
    await t.pumpAndSettle();
    expect(find.text('EDIT BIRTH DATA · LIVE'), findsOneWidget);
    await t.enterText(fields.at(3), '04:35'); // name, mobile, date, time
    await t.pumpAndSettle();
    expect(ws.current!.rec.birthLocal, '1990-07-21T04:35:00'); // live
    expect(find.text('No change to lagna, Moon or dasha'), findsOneWidget); // the diff line (canned engine)
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await t.tap(find.text('Discard')); // the time was changed: it asks first
    await t.pumpAndSettle();
    expect(ws.current!.rec.birthLocal, '1990-07-21T14:35:00');

    await _ctrl(t, LogicalKeyboardKey.keyN); // the place used last is offered, never filled in
    expect(find.text('Same as last: Kolkata, West Bengal'), findsOneWidget);
    expect(find.text('Kolkata, West Bengal'), findsNothing);
  });

  test('key labels: ⌘ symbols on macOS, Ctrl+ elsewhere, none on touch devices', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect((keyLabel(Act.ayanamsa), keyLabel(Act.palette), cmdLabel('S'), viewKeyLabel(2)), ('⇧⌘A', '⌘K', '⌘S', '⌥D'));
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect((keyLabel(Act.ayanamsa), cmdLabel('S'), keyLabel(Act.present), vargaKeyLabel(16)),
        ('Ctrl+Shift+A', 'Ctrl+S', 'F11', '1 6'));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect((keyLabel(Act.palette), cmdLabel('S'), vargaKeyLabel(16), keyTip('Inspector', Act.inspector)),
        ('', '', '', 'Inspector'));
    debugDefaultTargetPlatformOverride = null;
  });
}
