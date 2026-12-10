// Android phone and tablet: navigation, back, the time cursor on a view's own page, touch targets, EN/हि,
// text at 200 %. Touch density (Android platform), phone 412x915 dp, tablet 1280x800 dp.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/shortcuts.dart' show Act;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/views/rules/phal_view.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:app/views/time/transit_view.dart';
import 'package:app/ui/ui.dart' show DenseTable;
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

const phone = Size(412, 915), tablet = Size(1280, 800);

Future<(AppSettings, WorkspaceState)> _app(WidgetTester t, Size size, {String lang = 'en', double text = 1}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final db = ChartDb.memory()
    ..save(sampleChart())
    ..save(sampleChart(name: 'Priya Sharma')..sex = 'f');
  final s = AppSettings(db)
    ..language = lang
    ..homePlace = pune;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
  return (s, t.state<WorkspaceState>(find.byType(Workspace)));
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox()); // dispose before the platform override is reset
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await settle(t);
  await t.pumpAndSettle();
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute(); // the system back button / gesture
  await settle(t);
  await t.pumpAndSettle();
}

/// From home, a client's chart (the recent list is under the tiles).
Future<void> _client(WidgetTester t) async {
  await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
  await _tap(t, find.text('Ramesh Kumar'));
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('phone: home → chart → view, back, cursor on a view page, 48 dp targets', (t) async {
    final (_, ws) = await _app(t, phone);
    expect(find.byType(MobileShell), findsOneWidget);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget); // starts on home, not a chart
    expect(find.byType(NavigationBar), findsNothing);
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _client(t);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const ValueKey('runningCard')), findsOneWidget); // the dasha card on the Chart tab

    await _tap(t, find.text('Dasha').last);
    expect(find.textContaining('Vimshottari'), findsWidgets);
    final before = ws.cursor;
    await _tap(t, find.byTooltip('Step forward'));
    expect(ws.cursor.difference(before), const Duration(days: 1));

    await _tap(t, find.text('More'));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _tap(t, find.text('Panchang'));
    expect(find.byType(NavigationBar), findsNothing); // its own page
    // known bug: a view on its own page kept the cursor it was opened with
    await _tap(t, find.byTooltip('Step forward').last);
    expect(t.widget<PanchangView>(find.byType(PanchangView)).cursor, ws.cursor);
    expect(ws.cursor.difference(before), const Duration(days: 2));

    await _back(t);
    expect(find.byType(NavigationBar), findsOneWidget); // back on the chart, More still selected
    expect(find.text('Strength (shadbala)'), findsOneWidget);
    await _back(t);
    expect(find.byKey(const ValueKey('runningCard')), findsOneWidget); // Back on a tab: the Chart tab first
    await _back(t);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget); // home; the chart stays open
    expect(ws.open, hasLength(2)); // the Now chart and Ramesh Kumar

    // the palette (and Alt+letter) open a view page on the phone too
    ws.openViewPage(ViewId.yogas.index);
    await settle(t);
    await t.pumpAndSettle();
    expect(find.text('Yogas · Ramesh Kumar'), findsOneWidget); // a client's page names the client
    await _back(t);
    await _back(t);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget);
    await _done(t);
  });

  testWidgets('phone: Back goes up the dasha levels, then to the Chart tab, then home', (t) async {
    await _app(t, phone);
    await _client(t);
    await _tap(t, find.text('Dasha').last);
    expect(find.text('All mahadashas'), findsOneWidget);
    // into the running antar's pratyantars, then Back: antars, maha dashas, the Chart tab, home
    await _tap(t, find.descendant(of: find.byType(DenseTable), matching: find.byIcon(Icons.chevron_right)).first);
    expect(find.textContaining(RegExp(r'^[A-Z][a-z]+ Antardasha$')), findsOneWidget);
    await _back(t);
    expect(find.textContaining(RegExp(r'^[A-Z][a-z]+ Antardasha$')), findsNothing);
    expect(find.textContaining(RegExp(r'^[A-Z][a-z]+ Mahadasha$')), findsOneWidget);
    await _back(t);
    expect(find.textContaining(RegExp(r'^[A-Z][a-z]+ Mahadasha$')), findsNothing); // the maha dasha list
    expect(find.byType(NavigationBar), findsOneWidget);
    await _back(t);
    expect(find.byKey(const ValueKey('runningCard')), findsOneWidget);
    await _back(t);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget);
    await _done(t);
  });

  testWidgets('phone: the time pill follows the clock until moved, then says frozen with one tap back to now', (t) async {
    final (_, ws) = await _app(t, phone);
    await _client(t);
    await _tap(t, find.text('Transit').last);
    // docked under the page: nothing scrolls under it
    final pill = t.getRect(find.byKey(const ValueKey('timePill')));
    expect(pill.top, greaterThanOrEqualTo(t.getRect(find.byType(TransitView)).bottom - 1));
    expect(find.textContaining(RegExp(r'^Now · ')), findsOneWidget);
    expect(find.byKey(const ValueKey('pillNow')), findsNothing);
    // the minute ticks (no rebuild) and it still follows the clock
    await t.pump(const Duration(seconds: 70));
    expect(ws.following, isTrue);
    await _tap(t, find.byTooltip('Step forward'));
    expect(ws.following, isFalse);
    expect(find.textContaining(RegExp(r'^Frozen · ')), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('pillNow')));
    expect(ws.following, isTrue);
    expect(ws.cursor.difference(DateTime.now().toUtc()).inSeconds.abs(), lessThan(5));
    await _done(t);
  });

  testWidgets('phone: numbered KP horary from home, without a client: the Now chart\'s question tab', (t) async {
    await _app(t, phone);
    await _tap(t, find.byKey(const ValueKey('tile_horary')));
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    expect(find.byKey(const ValueKey('horaryEvent')), findsOneWidget);
    // its own page: titled with the moment's place, its list not "this chart's questions"
    expect(find.textContaining(RegExp(r'^Horary \(now, ')), findsOneWidget);
    expect(find.text('Questions without a chart'), findsOneWidget);
    expect(find.text('Horary questions for this chart'), findsNothing);
    await _done(t);
  });

  testWidgets('phone: Report on the chart\'s bar; More is grouped tiles, readings first', (t) async {
    await _app(t, phone);
    await _client(t);
    expect(find.byKey(const ValueKey('reportAction')), findsOneWidget);
    await _tap(t, find.text('More'));
    expect(find.text('Analysis'), findsOneWidget);
    for (final k in ['readings', 'kp', 'horary', 'match', 'panchang']) {
      expect(find.byKey(ValueKey('tile_$k')), findsOneWidget, reason: k);
    }
    await _tap(t, find.text('Readings'));
    expect(find.byType(NavigationBar), findsNothing); // its own page
    expect(find.byType(PhalView), findsOneWidget);
    await _back(t);
    await _tap(t, find.byKey(const ValueKey('reportAction')));
    expect(find.byType(ReportBuilder), findsOneWidget);
    await _back(t);
    await _done(t);
  });

  testWidgets('phone: language in the ⋮ menu, not the app bar; Hindi at 200 % text without overflow', (t) async {
    final (s, _) = await _app(t, phone);
    expect(find.text('हि'), findsNothing);
    await _tap(t, find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)));
    await _tap(t, find.text('Display…')); // home's ⋮: the display sheet
    expect(find.text('Display'), findsOneWidget); // titled
    await _tap(t, find.text('हिन्दी'));
    expect(s.language, 'hi');
    expect(find.text('दिखावट'), findsOneWidget); // the open sheet follows the language at once
    await _done(t);

    for (final lang in ['hi', 'en']) {
      final (_, ws) = await _app(t, phone, lang: lang, text: 2);
      ws.openChart(ws.db.list().first);
      await settle(t);
      await t.pumpAndSettle();
      for (final i in [0, 1, 2, 3]) {
        await _tap(t, find.byType(NavigationDestination).at(i));
        expect(t.takeException(), isNull, reason: '$lang tab $i');
      }
      await _done(t);
    }
  });

  testWidgets('phone: a setting\'s Undo goes after a few seconds and on leaving the screen; only for its chart',
      (t) async {
    final (_, ws) = await _app(t, phone);
    ws.openChart(ws.db.list().first);
    await settle(t);
    await t.pumpAndSettle();
    Future<void> change() async {
      ws.pickOption(Act.ayanamsa);
      await t.pumpAndSettle();
      await t.tap(find.text('KP New').last);
      await t.pumpAndSettle();
      expect(find.text('Undo'), findsOneWidget);
    }

    await change();
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    final chart = ws.current!;
    ws.update(() => chart.rec.overrides = {});
    await t.pumpAndSettle();
    await change();
    await _tap(t, find.byType(NavigationDestination).at(1)); // another tab
    expect(find.text('Undo'), findsNothing);
    // an Undo kept from another chart changes nothing
    await _tap(t, find.byType(NavigationDestination).at(0));
    ws.update(() => chart.rec.overrides = {});
    await t.pumpAndSettle();
    await change();
    final undo = t.widget<SnackBarAction>(find.byType(SnackBarAction));
    ws.openChart(ws.db.list().last);
    undo.onPressed();
    expect(chart.rec.overrides, {'ayanamsa': 'kp_new'});
    await settle(t);
    await t.pumpAndSettle();
    await _done(t);
  });

  testWidgets('phone in landscape stays one view at a time; a desktop window that short does not', (t) async {
    await _app(t, const Size(915, 412));
    expect(find.byType(MobileShell), findsOneWidget);
    await _done(t);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await t.pumpWidget(KundliApp(settings: AppSettings(ChartDb.memory()), engine: FakeEngine(), dbPath: ':memory:'));
    expect(find.byType(MobileShell), findsNothing);
    await _done(t);
  });

  // D1 and D9 side by side, the tables in tabs (beside them in landscape, below in portrait)
  for (final size in [tablet, const Size(1024, 768), const Size(800, 1280)]) {
    testWidgets('tablet ${size.width.round()}x${size.height.round()}: D1 and D9 side by side over tabbed tables',
        (t) async {
      for (final lang in ['en', 'hi']) {
        final (_, ws) = await _app(t, size, lang: lang);
        expect(find.byType(MobileShell), findsOneWidget);
        ws.openChart(ws.db.list().first);
        await settle(t);
        await t.pumpAndSettle();
        final d1 = t.getRect(find.descendant(of: find.byType(ChartPanel), matching: find.byType(KundliChart)));
        final d9 = t.getRect(find.descendant(of: find.byType(VargaPanel), matching: find.byType(KundliChart)));
        expect((d1.top - d9.top).abs(), lessThan(1)); // side by side
        expect(d1.width, greaterThanOrEqualTo(size.width == 1024 ? 240 : 300)); // the desktop grid gave 135-230
        final tabs = t.getRect(find.byType(TabBar));
        expect(size.width > size.height ? tabs.left >= d9.right : tabs.top >= d9.bottom, isTrue);
        for (final tab in [1, 2, 3, 0]) {
          await _tap(t, find.descendant(of: find.byType(TabBar), matching: find.byType(Tab)).at(tab));
          expect(t.takeException(), isNull, reason: '$lang table tab $tab');
        }
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        // a selection opens the Inspector as a 360 dp sheet from the right
        ws.select((planet: 'sun', house: null, dasha: null, varga: null));
        await settle(t);
        await t.pump(const Duration(milliseconds: 300)); // the sheet opens after the frame; then its rules load
        await settle(t);
        await t.pumpAndSettle();
        expect(t.getRect(find.byType(Inspector)).right, size.width);
        expect(t.getSize(find.byType(Drawer)).width, 360);
        await _back(t);
        expect(ws.inspector, isFalse);
        for (final i in [1, 2, 3, 0]) {
          await _tap(t, find.byIcon(const [Icons.grid_view, Icons.timeline, Icons.public, Icons.more_horiz][i]).last);
          expect(t.takeException(), isNull, reason: '$lang tab $i');
        }
        await _done(t);
      }
    });
  }
}
