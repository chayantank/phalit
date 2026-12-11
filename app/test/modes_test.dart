// The two modes, सामान्य and ज्योतिषी (settings/modes.dart): unset is ज्योतिषी with everything; सामान्य hides the
// plan's list on the phone bar, More, the ⋮ menus, Settings, home and the desktop; one tap switches both ways; the
// first-run step; a backup carries the mode; nothing overflows at 360×640 with very large text.
// SHOTS=<dir> writes 360×740 Hindi screenshots there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/backup.dart';
import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/shell/command_palette.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/shortcuts.dart' show Act;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/views/explain/explain_view.dart' show ExplainView;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

const phone = Size(412, 915), small = Size(360, 640), shotSize = Size(360, 740);

/// The KP, varga, strength, dasha-table and client tiles of More; none in सामान्य.
const _proTiles = ['kp', 'horary', 'yogas', 'vargas', 'positions', 'strength', 'ashtakavarga', 'jaimini', 'dasha',
    'transitChart', 'facts', 'client'];

/// What सामान्य keeps in More.
const _basicTiles = ['readings', 'match', 'panchang', 'report', 'clients', 'settings'];

Future<(AppSettings, WorkspaceState)> _app(WidgetTester t,
    {Size size = phone, String lang = 'en', AppMode? mode, double zoom = 1, bool android = true}) async {
  debugDefaultTargetPlatformOverride = android ? TargetPlatform.android : TargetPlatform.windows;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()
    ..save(sampleChart())
    ..save(sampleChart(name: 'Priya Sharma')..sex = 'f');
  final s = AppSettings(db)
    ..language = lang
    ..homePlace = pune
    ..zoom = zoom;
  if (mode != null) s.mode = mode;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await settle(t);
  await t.pumpAndSettle();
  return (s, t.state<WorkspaceState>(find.byType(Workspace)));
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await settle(t);
  await t.pumpAndSettle();
}

/// The first chart open on the phone.
Future<void> _chart(WidgetTester t, WorkspaceState ws) async {
  ws.openChart(ws.db.list().first);
  await settle(t);
  await t.pumpAndSettle();
}

Future<void> _menu(WidgetTester t) =>
    _tap(t, find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)));

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void _tiles(List<String> shown, List<String> hidden) {
  for (final k in shown) {
    expect(find.byKey(ValueKey('tile_$k')), findsOneWidget, reason: k);
  }
  for (final k in hidden) {
    expect(find.byKey(ValueKey('tile_$k')), findsNothing, reason: k);
  }
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  test('unset is ज्योतिषी with everything shown; सामान्य hides the list; the setting round-trips', () {
    final s = AppSettings(ChartDb.memory());
    expect((s.modeChoice, s.mode, s.basic), (null, AppMode.pro, false));
    for (final x in [...ViewId.values, ...ProOnly.values, ...Preset.values]) {
      expect(s.shows(x), isTrue, reason: '$x');
    }
    s.mode = AppMode.basic;
    expect((s.modeChoice, s.basic), (AppMode.basic, true));
    expect([for (final v in ViewId.values) if (s.shows(v)) v],
        [ViewId.chart, ViewId.match, ViewId.panchang, ViewId.running, ViewId.explain]);
    for (final x in ProOnly.values) {
      expect(s.shows(x), isFalse, reason: '$x');
    }
    expect([for (final p in Preset.values) if (s.shows(p)) p], [Preset.natal, Preset.match, Preset.classic]);
    expect(phoneTabs(AppMode.basic), [PhoneTab.chart, PhoneTab.explain, PhoneTab.more]);
    expect(phoneTabs(AppMode.pro), PhoneTab.values);
  });

  test('a backup carries the mode; a backup from before the modes restores as ज्योतिषी', () {
    final tmp = Directory.systemTemp.createTempSync('modes');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final basic = AppSettings(ChartDb.memory())..mode = AppMode.basic;
    writeBackup(basic.db, '${tmp.path}/basic.kundlidb');
    writeBackup(ChartDb.memory(), '${tmp.path}/old.kundlidb'); // no mode key: an install from before

    final s = AppSettings(ChartDb.memory())..mode = AppMode.pro;
    restoreBackup(s.db, '${tmp.path}/basic.kundlidb', Directory('${tmp.path}/safe'), merge: false);
    s.reloaded();
    expect(s.mode, AppMode.basic);
    restoreBackup(s.db, '${tmp.path}/old.kundlidb', Directory('${tmp.path}/safe2'), merge: false);
    s.reloaded();
    expect((s.modeChoice, s.mode), (null, AppMode.pro));
  });

  test('Merge into a fresh install takes the backup\'s mode (none = ज्योतिषी); into one with charts keeps its own', () {
    final tmp = Directory.systemTemp.createTempSync('modes');
    addTearDown(() => tmp.deleteSync(recursive: true));
    writeBackup((ChartDb.memory()..save(sampleChart())), '${tmp.path}/old.kundlidb'); // no mode key
    writeBackup((AppSettings(ChartDb.memory()..save(sampleChart()))..mode = AppMode.basic).db, '${tmp.path}/basic.kundlidb');
    var n = 0;
    AppMode merged(AppSettings s, String file) {
      restoreBackup(s.db, '${tmp.path}/$file', Directory('${tmp.path}/safe${n++}'), merge: true);
      s.reloaded();
      return s.mode;
    }

    expect(merged(AppSettings(ChartDb.memory())..mode = AppMode.basic, 'old.kundlidb'), AppMode.pro);
    expect(merged(AppSettings(ChartDb.memory())..mode = AppMode.pro, 'basic.kundlidb'), AppMode.basic);
    final mine = AppSettings(ChartDb.memory()..save(sampleChart(name: 'Mine')))..mode = AppMode.basic;
    expect(merged(mine, 'old.kundlidb'), AppMode.basic);
  });

  test('the mode is read once, again after a restore', () {
    final s = AppSettings(ChartDb.memory())..mode = AppMode.basic;
    s.db.setSetting('mode', 'pro'); // under the cache, as a restore does
    expect(s.basic, isTrue);
    s.reloaded();
    expect(s.basic, isFalse);
  });

  testWidgets('switching to सामान्य stops Play and Live, drops Rectify, resets the cursor, closes transit charts',
      (t) async {
    final (s, ws) = await _app(t, size: const Size(1400, 900), android: false);
    await _chart(t, ws);
    final natal = ws.current!;
    ws.openTransit();
    await settle(t);
    ws.cursor = DateTime.utc(2001);
    ws.focus = ws.open.indexOf(natal);
    ws.setRectify(true);
    ws.togglePlay();
    expect((ws.playing, ws.rectifying != null, ws.open.any((o) => o.parent != null)), (true, true, true));
    s.mode = AppMode.basic;
    await settleAll(t);
    expect((ws.playing, ws.live, ws.rectifying), (false, false, null));
    expect(ws.open.where((o) => o.parent != null), isEmpty);
    expect(ws.current, natal);
    expect(DateTime.now().toUtc().difference(ws.cursor).inSeconds.abs(), lessThan(5));
    await _done(t);
  });

  testWidgets('phone, unset: the five tabs and every tile; the ⋮ switches to सामान्य and back in one tap', (t) async {
    final (s, ws) = await _app(t);
    expect(find.byKey(const ValueKey('tile_horary')), findsOneWidget); // home's "Ask a question"
    await _chart(t, ws);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.byKey(const ValueKey('settingsChip')), findsOneWidget);
    expect(find.byKey(const ValueKey('transitChip')), findsOneWidget);
    await _tap(t, find.text('More'));
    _tiles([..._proTiles, ..._basicTiles], []);

    await _menu(t);
    expect(find.text('Third tab: Transit'), findsOneWidget);
    await _tap(t, find.text('Switch to Basic mode'));
    expect(s.mode, AppMode.basic);
    expect(find.text('Basic mode on'), findsOneWidget); // the snackbar; no restart
    // the bar: Chart · समझें · More, still on More
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    _tiles(_basicTiles, _proTiles);
    expect(find.text('Clients'), findsNothing); // no client wording
    await _tap(t, find.text('Chart'));
    expect(find.byKey(const ValueKey('settingsChip')), findsNothing);
    expect(find.byKey(const ValueKey('transitChip')), findsNothing);
    expect(find.byKey(const ValueKey('runningCard')), findsOneWidget); // the running dasha in words
    expect(find.text('All periods ›'), findsNothing);
    expect(find.text('D9'), findsNothing); // D1 alone
    await _menu(t);
    expect(find.text('Third tab: Transit'), findsNothing);
    await _tap(t, find.text('Switch to Astrologer mode'));
    expect(s.mode, AppMode.pro);
    expect(find.text('Astrologer mode on'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('D9'), findsOneWidget);
    await _done(t);
  });

  testWidgets('phone, सामान्य: home without horary, import or the rows\' dasha; its ⋮ switches back', (t) async {
    final (s, ws) = await _app(t, mode: AppMode.basic);
    _tiles(['match', 'panchang'], ['horary']);
    await _menu(t);
    expect(find.text('Import charts'), findsNothing);
    await _tap(t, find.text('Switch to Astrologer mode'));
    expect(s.mode, AppMode.pro);
    _tiles(['match', 'panchang', 'horary'], []);
    // a hidden view cannot be opened in सामान्य (a palette or Alt+letter on a phone)
    s.mode = AppMode.basic;
    await _chart(t, ws);
    ws.openViewPage(ViewId.kp.index);
    await t.pumpAndSettle();
    expect(ws.mobile.currentState!.view, isNull);
    ws.openViewPage(ViewId.panchang.index);
    await settle(t);
    await t.pumpAndSettle();
    expect(ws.mobile.currentState!.view, ViewId.panchang.index);
    expect(find.byKey(const ValueKey('pillDock')), findsNothing); // no time pill
    await _done(t);
  });

  testWidgets('Settings: the mode first; सामान्य hides the practice, report look and calculation pages', (t) async {
    final (s, ws) = await _app(t);
    ws.openSettings();
    await t.pumpAndSettle();
    final first = t.getRect(find.byKey(const ValueKey('settings_mode')));
    expect(first.top, lessThan(t.getRect(find.byKey(const ValueKey('settings_practice'))).top));
    expect(find.text('Mode: Astrologer'), findsOneWidget);
    await _tap(t, find.descendant(of: find.byKey(const ValueKey('modeChoice')), matching: find.text('Basic')));
    expect((s.mode, find.text('Mode: Basic').evaluate().length, find.text('Basic mode on').evaluate().length),
        (AppMode.basic, 1, 1));
    for (final p in ['practice', 'calculation', 'report']) {
      expect(find.byKey(ValueKey('settings_$p')), findsNothing, reason: p);
    }
    for (final p in ['display', 'data', 'about']) {
      expect(find.byKey(ValueKey('settings_$p')), findsOneWidget, reason: p);
    }
    await _tap(t, find.descendant(of: find.byKey(const ValueKey('modeChoice')), matching: find.text('Astrologer')));
    expect(find.byKey(const ValueKey('settings_practice')), findsOneWidget);
    await _done(t);
  });

  testWidgets('first run: आप कौन हैं with nothing chosen; सामान्य skips the profile and practice steps', (t) async {
    t.view.physicalSize = shotSize;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppSettings(ChartDb.memory())..preferHindiOnFirstRun();
    await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:', wizard: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('wizardNext')));
    await t.pumpAndSettle();
    expect(find.textContaining('आप कौन हैं?'), findsOneWidget);
    expect(find.text('सामान्य उपयोगकर्ता'), findsOneWidget);
    expect(find.text('ज्योतिषी'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing); // nothing preselected
    expect(s.modeChoice, isNull);
    await _shot(t, 'first_run_who');
    final steps = find.textContaining(RegExp(r'^चरण 2 / \d'));
    final total = (t.widget<Text>(steps).data!).split('/')[1].trim().split(' ').first;
    await t.tap(find.byKey(const ValueKey('mode_pro')));
    await t.pumpAndSettle();
    expect(s.mode, AppMode.pro);
    await _shot(t, 'first_run_who_pro');
    final pro = (t.widget<Text>(find.textContaining(RegExp(r'^चरण 2 / \d'))).data!).split('/')[1].trim().split(' ').first;
    expect(int.parse(pro) - int.parse(total), 2); // the profile and practice steps
    await t.tap(find.byKey(const ValueKey('mode_basic')));
    await t.pumpAndSettle();
    expect(s.mode, AppMode.basic);
    expect(find.textContaining('चरण 2 / $total'), findsOneWidget);
    while (find.text('शुरू करें').evaluate().isEmpty) {
      await t.tap(find.byKey(const ValueKey('wizardNext')));
      await t.pumpAndSettle();
      expect(find.text('आपकी प्रैक्टिस'), findsNothing);
    }
    await t.tap(find.text('शुरू करें'));
    await t.pumpAndSettle();
    expect((s.onboarded, s.mode), (true, AppMode.basic));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('desktop, सामान्य: three layouts, no time bar, a palette without the hidden views; the ⚙ switches',
      (t) async {
    final (s, ws) = await _app(t, size: const Size(1400, 900), mode: AppMode.basic, android: false);
    await _chart(t, ws);
    final tabs = find.descendant(of: find.byType(TabBar).first, matching: find.byType(Tab));
    expect(tabs, findsNWidgets(3));
    final labels = [for (final c in ws.commands()) c.label];
    expect(labels.where((c) => c.contains('KP')), isEmpty);
    expect(labels.where((c) => c.startsWith('Varga: D')), isEmpty);
    expect(labels, contains('View: Panchang'));
    expect(labels, contains('Mode: Astrologer'));
    ws.act(Act.presetKp);
    ws.showView(ViewId.kp.index);
    await t.pumpAndSettle();
    expect(ws.preset, Preset.natal);
    paletteMatches(ws.commands(), 'Mode Astrologer').single.run();
    await settle(t);
    await t.pumpAndSettle();
    expect(s.mode, AppMode.pro);
    expect(find.descendant(of: find.byType(TabBar).first, matching: find.byType(Tab)), findsNWidgets(Preset.values.length));
    await _done(t);
  });

  for (final mode in AppMode.values) {
    testWidgets('desktop, ${mode.name}: कुंडली समझें in the palette (and सामान्य\'s natal layout); the Inspector',
        (t) async {
      final (s, ws) = await _app(t, size: const Size(1400, 900), mode: mode, android: false);
      await _chart(t, ws);
      await settle(t);
      final l = L.of(t.element(find.byType(Workspace)));
      // सामान्य's first layout: the chart and running dasha beside the page
      expect(find.byType(ExplainView), mode == AppMode.basic ? findsOneWidget : findsNothing);
      await _shot(t, '${mode.name}_desktop_natal');
      paletteMatches(ws.commands(), '${l.view} ${l.undTitle}').first.run();
      await settle(t);
      await t.pumpAndSettle();
      expect(ws.preset, Preset.classic);
      expect(find.byType(ExplainView), findsOneWidget);
      // the Inspector on a planet: no Strength or Yogas in सामान्य
      ws.select((planet: 'mars', house: null, dasha: null, varga: 1));
      await settle(t);
      await t.pumpAndSettle();
      final inspector = find.byType(Inspector);
      expect(inspector, findsOneWidget);
      for (final tab in [l.shellTabStrength, l.yogas]) {
        expect(find.descendant(of: inspector, matching: find.text(tab)), mode == AppMode.basic ? findsNothing : findsOneWidget,
            reason: tab);
      }
      await _done(t);
    });
  }

  testWidgets('My charts: no Import in सामान्य', (t) async {
    for (final mode in AppMode.values) {
      for (final size in [phone, const Size(1400, 900)]) {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = AppSettings(ChartDb.memory()..save(sampleChart()))..mode = mode;
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: L.supportedLocales,
          home: ChartDatabase(db: s.db, engine: FakeEngine(), profileId: s.profileId),
        ));
        await t.pumpAndSettle();
        final n = find.byIcon(Icons.file_open_outlined).evaluate().length;
        expect(n, mode == AppMode.basic ? 0 : 1, reason: '$mode $size');
      }
    }
    await t.pumpWidget(const SizedBox());
  });

  // very large text (बहुत बड़ा) on a small phone, in both modes: home, the chart, More, Settings
  for (final mode in AppMode.values) {
    testWidgets('360×640 at very large text, ${mode.name}: nothing overflows', (t) async {
      final (_, ws) = await _app(t, size: small, lang: 'hi', mode: mode, zoom: 1.5);
      expect(t.takeException(), isNull, reason: 'home');
      await _menu(t);
      expect(t.takeException(), isNull, reason: 'home ⋮');
      await t.tapAt(const Offset(10, 600));
      await t.pumpAndSettle();
      await _chart(t, ws);
      expect(t.takeException(), isNull, reason: 'chart');
      for (var i = 0; i < find.byType(NavigationDestination).evaluate().length; i++) {
        await _tap(t, find.byType(NavigationDestination).at(i));
        expect(t.takeException(), isNull, reason: 'tab $i');
      }
      await _menu(t);
      expect(t.takeException(), isNull, reason: 'chart ⋮');
      await t.tapAt(const Offset(10, 600));
      await t.pumpAndSettle();
      ws.openSettings();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'settings');
      await _done(t);
    });
  }

  // SHOTS: 360×740 in Hindi, each mode: the chart's bar, More, the ⋮ with the switch, Settings with the mode row
  testWidgets('screenshots', (t) async {
    if (Platform.environment['SHOTS'] == null) return;
    for (final mode in AppMode.values) {
      final (_, ws) = await _app(t, size: shotSize, lang: 'hi', mode: mode);
      await _menu(t);
      await _shot(t, '${mode.name}_home_menu');
      await t.tapAt(const Offset(10, 700));
      await t.pumpAndSettle();
      await _chart(t, ws);
      await _shot(t, '${mode.name}_chart');
      await _tap(t, find.byType(NavigationDestination).last);
      await _shot(t, '${mode.name}_more');
      await t.scrollUntilVisible(find.byKey(const ValueKey('tile_settings')), 200);
      await t.pumpAndSettle();
      await _shot(t, '${mode.name}_more_end');
      await _menu(t);
      await _shot(t, '${mode.name}_chart_menu');
      await t.tapAt(const Offset(10, 700));
      await t.pumpAndSettle();
      ws.openSettings();
      await t.pumpAndSettle();
      await _shot(t, '${mode.name}_settings');
      await _done(t);
      final (_, d) = await _app(t, size: const Size(1280, 800), lang: 'hi', mode: mode, android: false);
      await _chart(t, d);
      await _shot(t, '${mode.name}_desktop');
      await _done(t);
    }
  });
}
