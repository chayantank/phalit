// Phone layout: stacked cards with ▾ / ⋮ (the chart card a pager) and the dasha card on the Chart tab, the native ⇄
// transit pills, the floating time pill and its sheet, the Inspector as a draggable bottom sheet, the dasha card's
// 48 dp buttons in a 360 dp title bar. Android touch density, the fake engine.
import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _app(WidgetTester t, {Size size = const Size(360, 800), String lang = 'en', double text = 1}) async {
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
  await t.tap(f);
  await _settle(t);
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('Chart tab: chart, dasha, planets as cards, each with a ▾ picker; ⋮ removes and ▾ swaps a card', (t) async {
    final saved = [...MobileShellState.cards];
    addTearDown(() => MobileShellState.cards
      ..clear()
      ..addAll(saved));
    await _app(t);
    final card = find.byKey(const ValueKey('runningCard')); // the running dasha, no period list
    expect(card, findsOneWidget); // the dasha card under the chart
    expect(find.byType(PanelHost), findsWidgets);
    expect(t.getRect(card).top, greaterThan(t.getRect(find.byType(ChartPager)).bottom));
    // ⋮ of the dasha card: remove it
    final menu = find.descendant(of: card, matching: find.byTooltip('Panel menu'));
    await t.ensureVisible(menu); // under the chart pager and the planet strip
    await _settle(t);
    await _tap(t, menu);
    await _tap(t, find.text('Remove pane'));
    expect(card, findsNothing);
    // ▾ of the planets card (now second): pick the running dasha back
    await t.scrollUntilVisible(find.byType(PositionsPanel), 200, scrollable: find.byType(Scrollable).first);
    await _tap(t, find.descendant(of: find.byType(PositionsPanel), matching: find.text('▾ ')));
    await t.scrollUntilVisible(find.text('Running dasha'), 100, scrollable: find.byType(Scrollable).last);
    await t.ensureVisible(find.text('Running dasha'));
    await _settle(t);
    await _tap(t, find.text('Running dasha'));
    await _settle(t);
    expect(card, findsOneWidget);
    expect(find.byType(PositionsPanel), findsNothing);
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('native ⇄ transit pills: the swap opens the transit chart, then comes back', (t) async {
    final ws = await _app(t);
    final pills = find.byKey(const ValueKey('pills'));
    expect(find.descendant(of: pills, matching: find.text('12-03-1984 06:40')), findsOneWidget);
    await _tap(t, find.byTooltip('Switch between the birth chart and its transits'));
    expect(ws.current!.rec.kind, 'transit');
    expect(find.byKey(const ValueKey('timePill')), findsOneWidget); // a transit chart follows the time cursor
    await _tap(t, find.byTooltip('Switch between the birth chart and its transits'));
    expect(ws.current!.rec.kind, 'natal');
    expect(ws.open.where((o) => o.rec.kind == 'transit'), hasLength(1)); // reused, not opened twice
    await _done(t);
  });

  testWidgets('time pill: ‹ › step the cursor; its sheet picks the step and scrubs', (t) async {
    final ws = await _app(t);
    await _tap(t, find.byType(NavigationDestination).at(1));
    final pill = t.getRect(find.byKey(const ValueKey('timePill')));
    expect(pill.bottom, lessThan(800 - 64)); // floats over the list, above the bottom bar
    expect(pill.right, greaterThan(250)); // bottom-right
    final start = ws.cursor;
    await _tap(t, find.byTooltip('Step forward').first);
    expect(ws.cursor.difference(start), const Duration(days: 1));
    await _tap(t, find.byKey(const ValueKey('timePill')));
    expect(find.byType(Slider), findsOneWidget);
    await _tap(t, find.widgetWithText(ChoiceChip, '1 hour'));
    expect(ws.step, 1);
    final before = ws.cursor;
    await t.drag(find.byType(Slider), const Offset(60, 0));
    await _settle(t);
    final moved = ws.cursor.difference(before);
    expect(moved.inMinutes % 60, 0); // whole steps of an hour
    expect(moved.inHours, greaterThan(0));
    await _tap(t, find.widgetWithText(OutlinedButton, 'Now'));
    expect(DateTime.now().toUtc().difference(ws.cursor).inMinutes.abs(), lessThan(2));
    expect(t.takeException(), isNull);
    await _done(t);
  });

  testWidgets('a selection opens the Inspector as a draggable bottom sheet; closing it clears the flag', (t) async {
    final ws = await _app(t);
    ws.select((planet: 'sun', house: null, dasha: null, varga: null));
    await settle(t);
    await t.pump(const Duration(milliseconds: 300));
    await _settle(t);
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    final h = t.getRect(find.byType(Inspector)).height;
    expect(h, inInclusiveRange(800 * 0.4, 800 * 0.6));
    await t.drag(find.text('Inspector'), const Offset(0, -300));
    await _settle(t);
    expect(t.getRect(find.byType(Inspector)).height, greaterThan(h + 100)); // dragged taller
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byType(Inspector), findsNothing);
    expect(ws.inspector, isFalse);
    await _done(t);
  });

  testWidgets('dasha card: 48 dp buttons in the title bar at 360 dp, en and hi, 100 and 200 % text', (t) async {
    for (final (lang, text) in [('en', 1.0), ('hi', 1.0), ('hi', 2.0)]) {
      await _app(t, lang: lang, text: text);
      await _tap(t, find.byType(NavigationDestination).at(1));
      expect(t.takeException(), isNull, reason: '$lang $text');
      final r = t.getRect(find.byTooltip(lang == 'en' ? 'Jump to now' : 'अभी पर जाएँ'));
      expect(r.width, greaterThanOrEqualTo(48));
      expect(r.height, greaterThanOrEqualTo(48));
      // no unlabelled level icon: pratyantars open from a row or a labelled button (dasha_panel_test.dart)
      expect(find.byIcon(Icons.unfold_more), findsNothing);
      await _done(t);
    }
  });

  testWidgets('chart and dasha tabs meet the 48 dp tap-target guideline on a 360 phone', (t) async {
    await _app(t, lang: 'hi');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _tap(t, find.byType(NavigationDestination).at(1));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _done(t);
  });
}
