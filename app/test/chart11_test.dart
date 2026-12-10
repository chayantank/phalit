// v1.1 phone chart screen: the settings in one chip (a sheet with all of them), D1 / D9 / Chalit and pinned vargas as
// swipeable pages, the pinned planet strip, pinch-zoom; KP as the optional third tab; text size and dark mode in ⋮;
// the time pill docked on the readings. Android touch, the fake engine.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _app(WidgetTester t,
    {String lang = 'en', double text = 1, double width = 360, void Function(ChartDb)? db}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = Size(width, 800);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final d = ChartDb.memory()..save(sampleChart());
  db?.call(d);
  final s = AppSettings(d)..language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(ws.db.list().first);
  await _settle(t);
  return ws;
}

Future<void> _settle(WidgetTester t) async {
  await settle(t);
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await _settle(t);
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  for (final (lang, text) in [('en', 1.0), ('hi', 1.0), ('hi', 2.0)]) {
    testWidgets('above the fold $lang ${text}x: one settings chip, the chart pager and the planet strip', (t) async {
      await _app(t, lang: lang, text: text);
      final chip = find.byKey(const ValueKey('settingsChip'));
      expect(chip, findsOneWidget);
      expect(t.getSize(chip).height, lessThanOrEqualTo(48 * text + 1)); // one line
      expect(find.byKey(const ValueKey('moreRight')), findsNothing); // nothing off to the right
      expect(find.byType(ChartPager), findsOneWidget);
      expect(find.byKey(const ValueKey('chartZoom')), findsOneWidget);
      // at 200 % the chart fills the screen: the strip is under it
      if (text > 1) await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await _settle(t);
      expect(find.byKey(const ValueKey('planetStrip')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  testWidgets('the chip opens every setting in a sheet; a row opens its picker', (t) async {
    await _app(t);
    expect(find.widgetWithText(ActionChip, 'Lahiri ▾'), findsOneWidget); // the compact header's settings chip
    await _tap(t, find.byKey(const ValueKey('settingsChip')));
    for (final s in ['Ayanamsa', 'Node', 'Houses', 'Profile']) {
      expect(find.text(s), findsOneWidget);
    }
    await _tap(t, find.text('Node'));
    expect(find.text('true'), findsWidgets); // the node picker
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('pager: tabs name the pages; a swipe or a tab moves between D1, D9 and Chalit; + pins a varga',
      (t) async {
    final ws = await _app(t);
    final pager = find.byType(ChartPager);
    for (final s in ['D1', 'D9']) {
      expect(find.descendant(of: pager, matching: find.text(s)), findsOneWidget);
    }
    expect(ws.current!.focusVarga, 1);
    await t.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await _settle(t);
    expect(ws.current!.focusVarga, 9);
    await _tap(t, find.descendant(of: pager, matching: find.text('D1')));
    expect(ws.current!.focusVarga, 1);
    // pin D10: a fourth page, kept in the database
    await _tap(t, find.byTooltip('Pin vargas'));
    await _tap(t, find.text('Dasamsa (D10)'));
    await _tap(t, find.text('OK'));
    expect(ws.db.setting('mobile_chart_pages'), '10');
    expect(find.descendant(of: pager, matching: find.text('D10')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  // the tab row gets the whole width the ▾ and + leave it: D1 / D9 / चलित unclipped at 340 dp. SHOTS=<dir> writes
  // the screens.
  for (final lang in ['en', 'hi']) {
    for (final width in [340.0, 360.0, 412.0]) {
      testWidgets('pager tabs fit $lang $width', (t) async {
        await _app(t, lang: lang, width: width);
        final pager = find.byType(ChartPager);
        final plus = t.getRect(find.byTooltip(lang == 'hi' ? 'वर्ग जोड़ें या हटाएं' : 'Pin vargas'));
        for (final s in ['D1', 'D9', lang == 'hi' ? 'चलित' : 'Chalit']) {
          final r = t.getRect(find.descendant(of: pager, matching: find.text(s)));
          expect(r.right, lessThanOrEqualTo(plus.left), reason: '$s $r, + at $plus');
        }
        final dir = Platform.environment['SHOTS'];
        if (dir != null) {
          await t.runAsync(() async {
            final root = t.binding.renderViews.first;
            final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 2);
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/pager_${lang}_${width.round()}.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  testWidgets('planet strip: stays pinned while the page scrolls; a tap opens the planet in the Inspector', (t) async {
    final ws = await _app(t);
    final strip = find.byKey(const ValueKey('planetStrip'));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await _settle(t);
    expect(strip, findsOneWidget);
    expect(t.getRect(strip).top, lessThan(200)); // under the app bar and the settings line
    await t.tap(find.descendant(of: strip, matching: find.textContaining('Su')).first);
    await settle(t);
    await t.pump(const Duration(milliseconds: 300));
    await _settle(t); // the Inspector's engine calls run off the UI thread
    expect(ws.selected?.planet, 'sun');
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('KP as the third tab: long-press swaps it, the setting keeps it; the first run can set it', (t) async {
    final ws = await _app(t);
    expect(find.text('Transit'), findsWidgets);
    await t.longPress(find.byKey(const ValueKey('thirdTab')));
    await _settle(t);
    expect(kpTabOn(ws.db), isTrue);
    await _tap(t, find.byType(NavigationDestination).at(2));
    expect(find.byKey(const ValueKey('rpLine')), findsOneWidget); // the phone KP page
    expect(find.byKey(const ValueKey('settingsChip')), findsNothing); // KP shows its own fixed settings
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('⋮ › Display: a titled sheet; text size, one theme row, language; it stays open', (t) async {
    final ws = await _app(t);
    final s = ws.widget.settings;
    await _tap(t, find.byType(PopupMenuButton<VoidCallback>).last);
    await _tap(t, find.text('Display…'));
    expect(find.text('Display'), findsOneWidget); // titled
    expect(find.text('Dark mode'), findsNothing); // one theme row, not a toggle and a cycle
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Set home place…'), findsNothing); // the city is on home, not a display setting
    await _tap(t, find.text('Very large'));
    expect(s.zoom, closeTo(1.5, 1e-9));
    await _tap(t, find.text('Normal'));
    expect(s.zoom, closeTo(1.0, 1e-9));
    await _tap(t, find.text('Dark'));
    expect(s.theme, AppTheme.dark);
    await _tap(t, find.text('Light'));
    expect(s.theme, AppTheme.light);
    expect(find.byKey(const ValueKey('displaySheet')), findsOneWidget); // still open to compare
    await _done(t);
  });

  testWidgets('chart ⋮: short, grouped, no item that is on the page already', (t) async {
    await _app(t);
    await _tap(t, find.byType(PopupMenuButton<VoidCallback>).last);
    final items = [for (final e in find.byType(PopupMenuItem<VoidCallback>).evaluate()) e.widget];
    expect(items.length, lessThanOrEqualTo(7));
    expect(find.byType(PopupMenuDivider), findsWidgets);
    for (final gone in ['Report', 'Open transit chart (derived)', 'Client details', 'Settings', 'Change profile of this chart']) {
      expect(find.descendant(of: find.byType(PopupMenuItem<VoidCallback>), matching: find.text(gone)), findsNothing,
          reason: gone);
    }
    expect(find.text('Display…'), findsOneWidget);
    await _done(t);
  });

  testWidgets('readings: the time pill sits in its own bar under the text, never over it', (t) async {
    final ws = await _app(t);
    ws.openViewPage(MobileShellState.readingsView);
    await _settle(t);
    final dock = find.byKey(const ValueKey('pillDock'));
    expect(dock, findsOneWidget);
    final list = find.byType(ListView).first;
    expect(t.getRect(dock).top, greaterThanOrEqualTo(t.getRect(list).bottom));
    await _done(t);
  });
}
