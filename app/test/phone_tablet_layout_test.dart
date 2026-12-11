// Phone and tablet: landscape phone,
// a tablet at 200 % text, the chart page summary and tap sheet, the dasha hero, the report preview and Share, the
// birth form, 48 dp targets. Android touch density, the fake engine.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/data/db.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shell/dasha_hero.dart';
import 'package:app/shell/hosted.dart';
import 'package:app/shell/inspector.dart';
import 'package:app/shell/panels.dart' show VargaPanel;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

Future<WorkspaceState> _app(WidgetTester t, Size size, {String lang = 'en', double text = 1, bool open = true}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final s = AppSettings(ChartDb.memory()..save(sampleChart()))
    ..language = lang
    ..homePlace = pune;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  if (open) {
    ws.openChart(ws.db.list().first);
    await _settle(t);
  }
  return ws;
}

Future<void> _settle(WidgetTester t) async {
  await settle(t);
  await t.pumpAndSettle();
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _tab(WidgetTester t, int i) async {
  final rail = find.byType(NavigationRail);
  await t.tap(rail.evaluate().isEmpty
      ? find.byType(NavigationDestination).at(const [0, 2, 3, 4][i]) // समझें is second on the bar
      : find.descendant(
          of: rail, matching: find.byIcon(const [Icons.grid_view, Icons.timeline, Icons.public, Icons.more_horiz][i])));
  await _settle(t);
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('landscape phone: the chart beside its tables wide enough for degrees, tabs on a rail, dasha periods show',
      (t) async {
    for (final text in [1.0, 2.0]) {
      await _app(t, const Size(915, 412), lang: 'hi', text: text);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      if (text == 1) {
        final chart = t.getRect(find.byType(KundliChart).first);
        // as wide as portrait needs for degrees; taller than the screen, it scrolls in its column
        expect(chart.width, greaterThanOrEqualTo(ChartLayout.degreeMinSide));
      }
      expect(find.byKey(const ValueKey('chartHeader')), findsOneWidget);
      await _tab(t, 1);
      expect(find.byType(DashaPanel), findsOneWidget);
      // the first period row is on screen (the fake engine has no running antardasha)
      final dates = find.descendant(
          of: find.byType(DashaPanel), matching: find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d\d-\d\d-\d{4}$').hasMatch(w.data ?? '')));
      expect(t.getRect(dates.first).bottom, lessThan(412));
      for (final i in [2, 3, 0]) {
        await _tab(t, i);
      }
      expect(t.takeException(), isNull, reason: 'text $text');
      await _done(t);
    }
  });

  testWidgets('tablet portrait at 200 % text takes the phone layout; no overflow on any tab, en and hi', (t) async {
    for (final lang in ['en', 'hi']) {
      await _app(t, const Size(800, 1280), lang: lang, text: 2);
      expect(find.byType(MobileShell), findsOneWidget);
      for (final i in [1, 2, 3, 0]) {
        await _tab(t, i);
        expect(t.takeException(), isNull, reason: '$lang tab $i');
      }
      await _done(t);
    }
    await _app(t, const Size(800, 1280), text: 1);
    expect(find.byType(VargaPanel), findsOneWidget); // at 100 % the tablet layout: D1 and D9 side by side
    await _done(t);
  });

  testWidgets('chart page: a compact header (birth, lagna, Moon, dasha; the Now chart its moment); a tap gives a sheet',
      (t) async {
    final ws = await _app(t, const Size(412, 915), open: false);
    // home's ⋮ starts it: the Now chart's page
    await t.tap(find.byKey(const ValueKey('overflowMenu')));
    await _settle(t);
    await t.tap(find.text('Chart for this moment'));
    await _settle(t);
    final now = find.byKey(const ValueKey('chartHeader'));
    expect(find.descendant(of: now, matching: find.textContaining('Now ')), findsOneWidget);
    ws.openChart(ws.db.list().first);
    await _settle(t);
    final s = find.byKey(const ValueKey('chartHeader'));
    expect(find.descendant(of: s, matching: find.textContaining('12-03-1984')), findsOneWidget);
    expect(find.descendant(of: s, matching: find.textContaining('Pune')), findsOneWidget);
    expect(find.descendant(of: s, matching: find.textContaining('Ascendant')), findsOneWidget);
    expect(find.descendant(of: s, matching: find.textContaining('Moon')), findsOneWidget);

    showRulesFor(t.element(s), ws.focused(ws.current!), const ChartHit(house: 1, sign: 0));
    await _settle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    final sheet = t.getRect(find.byType(Inspector));
    expect(sheet.height, lessThanOrEqualTo(915 * 0.9));
    expect(find.textContaining('House 1'), findsWidgets); // the house's facts, not only its rules
    await _done(t);
  });

  testWidgets('dasha tab: the MD/AD/PD hero first, then at least 6 periods on screen at 360x800', (t) async {
    await _app(t, const Size(360, 800));
    await _tab(t, 1);
    final hero = t.getRect(find.byType(LinearProgressIndicator).first);
    final bar = t.getRect(find.byTooltip('Step back')).top; // the time pill over the bottom of the list
    // whole period rows on screen between the hero and the time bar: the distinct rows of their end dates
    final rows = {
      for (final e in find.descendant(of: find.byType(DashaPanel), matching: find.byType(Text)).evaluate())
        if (RegExp(r'^\d\d-\d\d-\d{4}$').hasMatch((e.widget as Text).data ?? ''))
          if (t.getRect(find.byWidget(e.widget)) case final r when r.top > hero.bottom && r.bottom <= bar) r.top.round(),
    };
    expect(rows.length, greaterThanOrEqualTo(6));
    // every dasha system stays one tap away under More
    await _tab(t, 3);
    await t.scrollUntilVisible(find.text('Dasha · periods'), 100);
    expect(find.text('Dasha · periods'), findsOneWidget);
    await _done(t);
  });

  testWidgets('settings at 200 % on a 360 phone: no overflow on the list or any page; profiles as cards', (t) async {
    final ws = await _app(t, const Size(360, 800), lang: 'hi', text: 2);
    ws.openSettings();
    await _settle(t);
    expect(t.takeException(), isNull);
    for (final page in ['practice', 'display', 'calculation', 'report', 'data', 'about']) {
      // below the mode row the last pages are under the fold at 200 %
      await t.scrollUntilVisible(find.byKey(ValueKey('settings_$page')), 100);
      await t.tap(find.byKey(ValueKey('settings_$page')));
      await _settle(t);
      expect(t.takeException(), isNull, reason: page);
      if (page == 'calculation') expect(find.byKey(const ValueKey('profile_raman')), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await _settle(t);
    }
    await _done(t);
  });

  testWidgets('touch targets on the chart page are 48 dp (panel ‹ ›, ▾, +N)', (t) async {
    await _app(t, const Size(412, 915), lang: 'hi');
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _done(t);
  });

  testWidgets('phone birth form: ✕ closes, examples in full, place feedback, link gone once picked', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ChartRecord? out = sampleChart();
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light, touch: true),
      localizationsDelegates: L.localizationsDelegates,
      home: Builder(
        builder: (c) => TextButton(
            onPressed: () async => out = await showBirthEntry(c, FakeEngine(), profileId: 'parashari_lahiri'),
            child: const Text('go')),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    // the example is helper text and wraps rather than being cut
    final eg = find.text('e.g. DD-MM-YYYY or 12 Mar 1984');
    expect(eg, findsOneWidget);
    expect(t.renderObject<RenderParagraph>(eg).didExceedMaxLines, isFalse);
    final field = find.widgetWithText(TextField, 'Type a city (offline atlas)');
    await t.ensureVisible(field);
    await t.enterText(field, 'Xyzzy');
    await t.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    expect(find.text('Place not in list: enter coordinates'), findsOneWidget);
    await t.enterText(field, 'Pun');
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Pune, Maharashtra').first);
    await t.pumpAndSettle();
    expect(find.text('No matches'), findsNothing);
    expect(find.text('Place not in list: enter coordinates'), findsNothing);
    await t.tap(find.byTooltip('Cancel'));
    await t.pumpAndSettle();
    await t.tap(find.text('Discard')); // a place was picked: it asks first
    await t.pumpAndSettle();
    expect(find.byType(BirthEntry), findsNothing);
    expect(out, isNull);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('phone report builder: the preview swipes page by page; WhatsApp is the main action', (t) async {
    final ws = await _app(t, const Size(412, 915), lang: 'hi');
    await t.runAsync(() async {
      Navigator.of(ws.context).push(MaterialPageRoute<void>(
          builder: (_) => ReportBuilder(chart: ws.current!.rec, engine: FakeEngine(), settings: ws.widget.settings)));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await _settle(t);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await _settle(t);
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'WhatsApp पर भेजें'), findsOneWidget);
    await t.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await _settle(t);
    expect(find.text('2 / 2'), findsOneWidget);
    t.takeException(); // the fake engine's pages do not decode under the test clock
    await _done(t);
  });
}
