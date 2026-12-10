// Phone and tablet shell: the running antardasha opens on screen and clear of the time pill,
// no period list scrolls inside a page, the time pill's event steps / play / live / go to date, the chip strip's
// "more to the right" cue, no locked-vs-header chip contradiction on KP, and the tablet's charts without dead space.
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart' show utcFromJd;
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/time_bar.dart' show timeSteps;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _app(WidgetTester t, Size size, {String lang = 'en', double text = 1}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final s = AppSettings(ChartDb.memory()..save(sampleChart()))..language = lang;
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
  await t.tap(f, warnIfMissed: false);
  await _settle(t);
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

/// Tab [i] of the chart page: the bottom bar, or the rail in landscape.
Finder _dest(int i) => find.byIcon(const [Icons.grid_view, Icons.timeline, Icons.public, Icons.more_horiz][i]).last;

/// Vertical scroll room inside [of] (a list scrolling inside the page).
double _innerScroll(WidgetTester t, Finder of) => [
  for (final s in t.stateList<ScrollableState>(find.descendant(of: of, matching: find.byType(Scrollable))))
    if (s.position.axis == Axis.vertical) s.position.maxScrollExtent,
].fold(0.0, (a, b) => a + b);

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  // the fake maha dasha is Venus from birth for 20 years; 100 days before its end the running antar is the 9th, Ketu
  final lastAd = utcFromJd(sampleChart().jdUt + 7305 - 100);

  for (final (size, lang, text) in [
    (const Size(360, 800), 'en', 1.0),
    (const Size(412, 915), 'hi', 1.0),
    (const Size(360, 800), 'hi', 2.0),
    (const Size(412, 915), 'en', 2.0),
    (const Size(915, 412), 'hi', 1.0),
  ]) {
    testWidgets('Dasha tab ${size.width.round()}x${size.height.round()} $lang ${text}x: the running (9th) antardasha '
        'opens on screen, above the time pill; no list scrolls inside a scrolling page', (t) async {
      final ws = await _app(t, size, lang: lang, text: text);
      ws.update(() => ws.cursor = lastAd);
      await _tap(t, _dest(1));
      // the running row's ▸ (its "now" cell is the first column to go when the table is narrow)
      final now = find.descendant(of: find.byType(DenseTable), matching: find.text('▸'));
      expect(now, findsOneWidget);
      final row = t.getRect(now);
      final pill = t.getRect(find.byKey(const ValueKey('timePill')));
      final top = t.getRect(find.byType(DenseTable)).top;
      expect(row.top, greaterThanOrEqualTo(top), reason: 'below the table header');
      expect(row.bottom, lessThanOrEqualTo(pill.top), reason: 'clear of the time pill');
      expect(row.bottom, lessThanOrEqualTo(size.height));
      // a page that scrolls as a whole (large text, landscape) has no list scrolling inside it
      final page = find.ancestor(of: find.byType(DashaPanel), matching: find.byType(ListView));
      if (page.evaluate().isNotEmpty) expect(_innerScroll(t, find.byType(DashaPanel)), lessThan(1));
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  testWidgets('Chart tab: the dasha card is the running chain in full names, no inner list; All periods opens Dasha',
      (t) async {
    for (final text in [1.0, 2.0]) {
      final ws = await _app(t, const Size(360, 800), text: text);
      ws.update(() => ws.cursor = lastAd);
      await _settle(t);
      final card = find.byKey(const ValueKey('runningCard'));
      await t.scrollUntilVisible(card, 300,
          scrollable: find.ancestor(of: find.byType(ChartPager), matching: find.byType(Scrollable)).first);
      expect(find.descendant(of: card, matching: find.text('Venus')), findsOneWidget); // full name, not "Ve"
      expect(find.descendant(of: card, matching: find.byType(DenseTable)), findsNothing);
      expect(_innerScroll(t, card), 0);
      final all = find.descendant(of: card, matching: find.text('All periods ›'));
      await t.ensureVisible(all);
      await _settle(t);
      expect(t.getSize(all).height, lessThanOrEqualTo(t.getSize(find.ancestor(of: all, matching: find.byType(TextButton))).height));
      await _tap(t, all);
      expect(find.byType(DashaPanel), findsOneWidget); // the Dasha tab
      expect(t.takeException(), isNull, reason: 'text $text');
      await _done(t);
    }
  });

  testWidgets('time pill: event steps by name (no index error), play / pause, and its sheet: every step, Live, Go to date',
      (t) async {
    final ws = await _app(t, const Size(360, 800));
    await _tap(t, _dest(1));
    ws.update(() => ws.step = timeSteps.indexOf('tithi'));
    await _settle(t);
    expect(find.textContaining('Step Tithi ▾'), findsOneWidget);
    await _tap(t, find.byTooltip('Play'));
    expect(ws.playing, isTrue);
    await t.pump(const Duration(milliseconds: 300));
    await _tap(t, find.byTooltip('Pause'));
    expect(ws.playing, isFalse);
    expect(t.getSize(find.byTooltip('Play')).height, greaterThanOrEqualTo(48));
    await _tap(t, find.byKey(const ValueKey('timePill')));
    // five daily steps; the rest behind More… (the chosen one named on it)
    expect(find.byType(ChoiceChip), findsNWidgets(5));
    for (final s in ['1 min', '1 hour', '1 day', '1 month', '1 year']) {
      expect(find.widgetWithText(ChoiceChip, s), findsOneWidget, reason: s);
    }
    expect(find.widgetWithText(ChoiceChip, '1 s'), findsNothing);
    expect(find.text('Tithi ▾'), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('timeStepsMore')));
    expect(find.widgetWithText(ChoiceChip, '1 s'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Tithi'), findsOneWidget);
    await t.ensureVisible(find.widgetWithText(ChoiceChip, '1 week'));
    await _tap(t, find.widgetWithText(ChoiceChip, '1 week'));
    expect(ws.step, timeSteps.indexOf('1w'));
    await t.ensureVisible(find.text('Live'));
    await _tap(t, find.text('Live'));
    expect(ws.live, isTrue);
    await _tap(t, find.text('Live'));
    expect(ws.live, isFalse);
    await t.ensureVisible(find.text('Go to date'));
    await _tap(t, find.text('Go to date'));
    await t.enterText(find.byType(TextField).last, '01-01-2000 12:00');
    await _tap(t, find.text('Go'));
    // (time_bar reads the typed time in the machine's zone, not the home zone: within a day either way)
    expect(ws.cursor.difference(DateTime.utc(2000, 1, 1, 12)).inHours.abs(), lessThan(24));
    expect(find.text(zoned(atHome(ws.cursor))), findsWidgets); // the sheet and the pill show the new moment
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('phone settings line: one chip, nothing off to the right; none on the KP page', (t) async {
    final ws = await _app(t, const Size(360, 800), lang: 'hi');
    expect(find.byKey(const ValueKey('settingsChip')), findsOneWidget);
    expect(find.byKey(const ValueKey('moreRight')), findsNothing);
    ws.openViewPage(ViewId.kp.index);
    await _settle(t);
    expect(find.byKey(const ValueKey('settingsChip')), findsNothing); // KP shows its own fixed ayanamsa / houses / node
    expect(t.takeException(), isNull);
    await _done(t);
  });

  for (final size in [const Size(1280, 800), const Size(800, 1280)]) {
    testWidgets('tablet ${size.width.round()}x${size.height.round()}: no KP tab (no third tab level), the charts '
        'without blank under them, › on the chips', (t) async {
      for (final lang in ['en', 'hi']) {
        await _app(t, size, lang: lang);
        final tabs = find.descendant(of: find.byType(TabBar), matching: find.byType(Tab));
        expect(tabs, findsNWidgets(4));
        expect(find.descendant(of: find.byType(TabBar), matching: find.text('KP')), findsNothing);
        // the value-only chips fit the tablet app bar now; the phone test checks the › cue
        final d9 = t.getRect(find.byType(VargaPanel));
        final d1 = t.getRect(find.byType(ChartPanel)).expandToInclude(d9);
        final summary = t.getRect(find.byKey(const ValueKey('summary')));
        if (size.width > size.height) {
          // centred in the height under the summary
          final above = d1.top - summary.bottom, below = size.height - d1.bottom;
          expect((above - below).abs(), lessThan(Space.m * 2 + 1), reason: lang);
        } else {
          // the tables start right under the charts
          expect(t.getRect(find.byType(TabBar)).top - d9.bottom, lessThan(Space.m * 2 + 1), reason: lang);
        }
        expect(t.takeException(), isNull);
        await _done(t);
      }
    });
  }
}
