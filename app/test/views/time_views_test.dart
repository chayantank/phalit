// Dasha, Transit and Panchang views on the real Rust engine. Host build first, in app/rust:
//   CARGO_PROFILE_RELEASE_STRIP=false cargo build --release   (Xcode 27 strip corrupts the dylib)
// Expected values come from an independent reference implementation for
// 2000-01-01 12:00 UT, 13.0 N 77.58 E, Lahiri, Asia/Kolkata, time cursor 2026-12-07 12:00 IST.
// Renders: `flutter test --update-goldens test/views` writes test/goldens/views_time_*.png.
import 'dart:io';

import 'package:app/l10n/app_localizations.dart';
import 'package:app/views/time/dasha_timeline.dart';
import 'package:app/views/time/dasha_view.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:app/views/time/time_common.dart';
import 'package:app/views/time/transit_view.dart';
import 'package:app/src/rust/api/time.dart' as rs;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settle.dart';

final chart = rs.TimeChart(jdUt: 2451545.0, lat: 13.0, lon: 77.58, ayanamsa: 'lahiri', trueNode: false, tz: 'Asia/Kolkata');
final cursor = DateTime.utc(2026, 12, 7, 6, 30);

Future<void> show(WidgetTester t, Widget view, {Size size = const Size(1280, 900), bool hindi = false}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.light, hindi: hindi),
      locale: Locale(hindi ? 'hi' : 'en'), localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales, home: Scaffold(body: view)));
  await settle(t); // engine calls that run off the UI thread
}

Finder text(String s) => find.textContaining(s, findRichText: true);

/// A panchang limb's row by its label; the running one also says "now".
Finder limb(String s) => find.bySemanticsLabel(RegExp('^${RegExp.escape(s)}(, now)?\$'));

/// Latin words left on screen in the Hindi UI, beyond technical names that stay as they are.
Set<String> latinWords(WidgetTester t) => {
      for (final e in find.byWidgetPredicate((w) => w is Text || w is SelectableText).evaluate())
        for (final m in RegExp(r'[A-Za-z]{2,}').allMatches(switch (e.widget) {
          Text(:final data, :final textSpan) => data ?? textSpan?.toPlainText() ?? '',
          SelectableText(:final data) => data ?? '',
          _ => '',
        }))
          m[0]!,
    }.difference(const {'IST', 'Asia', 'Kolkata', 'BPHS', 'CRC', 'Raman'});

Future<void> initAll() async {
  final lib = Platform.isMacOS ? 'librust_lib_app.dylib' : Platform.isWindows ? 'rust_lib_app.dll' : 'librust_lib_app.so';
  await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/$lib'));
}

void main() {
  setUpAll(initAll);

  testWidgets('dasha: Vimshottari tree, now path and balance', (t) async {
    DateTime? jumped;
    await show(t, DashaView(chart: chart, cursor: cursor, onCursor: (d) => jumped = d), size: const Size(1400, 900));
    // one line over the tree; running rows on the now background with "now"; one length format;
    // the jump buttons on the running and the hovered rows only; Saura named, its days in the tooltip
    expect(find.text('Balance at birth: Rahu 0 y 8 m 17 d · Time zone IST'), findsOneWidget);
    expect(find.text('Sa › Su › Ra › Sa › Ju'), findsNothing);
    expect(text('Saura (solar)'), findsOneWidget);
    expect(find.byTooltip('Saura 365.2422'), findsOneWidget);
    final running = find.descendant(of: find.byType(DenseTable), matching: find.byType(NowMark));
    expect(running, findsWidgets);
    expect(find.byTooltip('Set time to start'), findsNWidgets(running.evaluate().length));
    expect(find.textContaining(RegExp(r'^\d+\.\d+ d$')), findsNothing);
    expect(find.textContaining(RegExp(r'^\d+ d \d+ h$')), findsWidgets);
    expect(find.textContaining(RegExp(r'^\d+ y \d+ m \d+ d$')), findsWidgets);
    expect(find.bySemanticsLabel('Mahadasha Rahu, 19-09-1982 10:32 to 18-09-2000 19:10, collapsed'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Mahadasha Saturn, 18-09-2016 16:11 to 19-09-2035 06:37, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Mahadasha Saturn, .* running now, expanded$')), findsOneWidget);
    await expectLater(find.byType(DashaView), matchesGoldenFile('../goldens/views_time_dasha.png'));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(find.bySemanticsLabel(RegExp('^Mahadasha Rahu, 19-09-1982'))));
    await t.pump();
    expect(find.byTooltip('Set time to start'), findsNWidgets(running.evaluate().length + 1));
    await t.tap(find.byTooltip('Set time to start').first);
    expect(jdOf(jumped!), closeTo(rs.dasha(chart: chart, system: 'vimshottari', year: 'saura', balance: 'longitude',
        path: Uint32List(0), atJd: 0).rows.first.start.jd + 1 / 1440, 1e-6)); // a minute in: the period runs
    await t.scrollUntilVisible(find.text('07-12-2026 08:36').first, 300, // prana Jupiter
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    expect(find.bySemanticsLabel('Prana Jupiter, 07-12-2026 08:36 to 08-12-2026 10:58, running now'), findsOneWidget);
  });

  testWidgets('dasha timeline: a row per lord, now line, events, a click moves the cursor', (t) async {
    DateTime? picked;
    await show(t, DashaView(chart: chart, cursor: cursor, onCursor: (d) => picked = d,
        events: [(DateTime.utc(2015, 2, 14), 'Marriage')]), size: const Size(1400, 900));
    final tl = find.byType(DashaTimeline);
    expect(tl, findsOneWidget);
    // nine Vimshottari lords, Saturn running at the cursor
    expect(find.descendant(of: tl, matching: find.bySemanticsLabel(RegExp(r'^Saturn, 18-09-2016 to 19-09-2035, running now$'))),
        findsOneWidget);
    expect(find.descendant(of: tl, matching: find.bySemanticsLabel(RegExp(r'^Rahu, 19-09-1982 to 18-09-2000$'))),
        findsOneWidget);
    expect(find.descendant(of: tl, matching: find.byType(NowMark)), findsOneWidget);
    // the decade axis over the bars, the lord inside a wide bar
    expect(t.getTopLeft(find.descendant(of: tl, matching: find.text('2000'))).dy,
        lessThan(t.getTopLeft(find.descendant(of: tl, matching: find.text('Ra')).first).dy));
    expect(find.descendant(of: find.byTooltip(RegExp(r'^Rahu: 19-09-1982')), matching: find.text('Ra')), findsOneWidget);
    expect(find.text('Antardasha · Saturn Mahadasha'), findsOneWidget);
    expect(find.byTooltip('Marriage · 14-02-2015'), findsOneWidget);
    // a click on the antardasha strip at its middle picks the middle of the Saturn maha dasha
    final strip = t.getRect(find.descendant(of: tl, matching: find.byType(GestureDetector)).last);
    await t.tapAt(strip.center);
    final sa = rs.dasha(chart: chart, system: 'vimshottari', year: 'saura', balance: 'longitude', path: Uint32List(0),
        atJd: 0).rows.firstWhere((r) => r.lord == 'saturn');
    expect(jdOf(picked!), closeTo((sa.start.jd + sa.end.jd) / 2, 30));
  });

  testWidgets('dasha: second system card (Yogini by default, any other on its chip)', (t) async {
    await show(t, DashaView(chart: chart, cursor: cursor), size: const Size(1400, 900));
    expect(find.text('Second system'), findsOneWidget);
    expect(text('Yogini'), findsWidgets);
    await t.tap(find.byTooltip('System').last); // the second card's chip
    await t.pumpAndSettle();
    await t.tap(text('(Jaimini)').last);
    await settle(t);
    await t.pumpAndSettle();
    expect(text('(Jaimini)'), findsWidgets);
    expect(find.text('Until'), findsOneWidget); // the second system's (the main one's is in the tree)
  });

  testWidgets('dasha: keyboard expands a period', (t) async {
    await show(t, DashaView(chart: chart, cursor: cursor));
    expect(find.bySemanticsLabel(RegExp(r'^Mahadasha Rahu, .*, collapsed$')), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab); // three option chips, then the Rahu maha row
    }
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(find.bySemanticsLabel(RegExp(r'^Mahadasha Rahu, .*, expanded$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Antardasha Rahu, 19-09-1982 10:32 to ')), findsOneWidget);
  });

  testWidgets('dasha: other systems and compact phone table', (t) async {
    await show(t, DashaView(chart: chart, cursor: cursor, system: 'yogini'), size: const Size(400, 800));
    expect(text('30-01-1998 – 30-01-2000'), findsOneWidget); // Yogini: Sun first (reference: 1998-01-30 06:01 IST)
    await expectLater(find.byType(DashaView), matchesGoldenFile('../goldens/views_time_dasha_phone.png'));
    await show(t, DashaView(key: const ValueKey('kc'), chart: chart, cursor: cursor, system: 'kalachakra'));
    expect(text('Ashwini group, pada 4, full span 86 years'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Mahadasha Cancer, ')), findsOneWidget); // a sign as the lord
    await show(t, DashaView(key: const ValueKey('kala'), chart: chart, cursor: cursor, system: 'kala'));
    expect(text('Born in the sudha part'), findsOneWidget);
    for (final s in rs.dashaSystems()) {
      rs.dasha(chart: chart, system: s, year: 'saura', balance: 'longitude', path: Uint32List(0), atJd: jdOf(cursor));
    }
  });

  testWidgets('transits: positions, verdicts, Saturn, ingresses', (t) async {
    await show(t, TransitView(chart: chart, cursor: cursor));
    expect(find.bySemanticsLabel(RegExp(r'^Saturn Retrograde, Pisces 13°42′,')), findsOneWidget); // Saturn 343.7078
    expect(find.text('Sa ℞'), findsOneWidget); // ℞ in the planet cell
    expect(find.byType(StatusTag), findsNWidgets(3)); // verdicts are words, only the Saturn card has tags
    expect(find.bySemanticsLabel(RegExp(r'^Mars, Leo 9°54′,')), findsOneWidget); // Mars 129.9048
    expect(find.text('Vishakha 4'), findsOneWidget); // Moon 211.404; glossary label, not the engine's "Visakha"
    expect(find.text('house 5, clear'), findsNWidgets(2)); // Mars and Mercury: vedha place 5, nobody there
    expect(find.text('house 7, clear'), findsOneWidget); // Moon
    expect(find.text('Favourable'), findsNWidgets(6));
    expect(find.text('Unfavourable'), findsNWidgets(3));
    expect(find.text('22-10-2038'), findsOneWidget); // Sade Sati: no; next begins
    expect(find.bySemanticsLabel(RegExp('^Jupiter enters Cancer 25-01-2027 01:31 ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Saturn enters Aries 03-06-2027 05:28 ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Mars enters Cancer 10-03-2027 00:13 ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Rahu enters Sagittarius 24-06-2028 01:29 ')), findsOneWidget);
    final v = (await t.runAsync(() => rs.transits(chart: chart, atJd: jdOf(cursor), table: 'bphs', vedha: 'pd')))!;
    expect([for (final r in v.rows) r.houseFromMoon], [2, 2, 11, 2, 11, 1, 6, 4, 10]);
    expect([for (final r in v.rows) r.sav], [30, 30, 34, 30, 34, 29, 29, 21, 26]);
    expect([for (final r in v.rows) r.bindus], [4, 3, 3, 8, 6, 5, 4, null, null]);
    expect(v.rows[6].houseFromLagna, 10);
    await expectLater(find.byType(TransitView), matchesGoldenFile('../goldens/views_time_transits.png'));
  });

  testWidgets('panchang: limbs, sunrise and kalas in local time', (t) async {
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: cursor));
    expect(text('07-12-2026, Monday'), findsWidgets);
    expect(find.text('06:30'), findsWidgets); // sunrise
    expect(find.text('17:51'), findsWidgets); // sunset
    expect(limb('Tithi: Chaturdashi, Krishna paksha (waning) – 08-12-2026 04:13'), findsOneWidget);
    expect(limb('Tithi: Amavasya, Krishna paksha (waning) – 09-12-2026 06:21'), findsOneWidget);
    expect(limb('Nakshatra: Vishakha – 15:48'), findsOneWidget);
    expect(limb('Nakshatra: Anuradha – 08-12-2026 18:16'), findsOneWidget);
    expect(limb('Yoga: Atiganda – 07:46'), findsOneWidget);
    expect(limb('Yoga: Sukarma – 08-12-2026 08:06'), findsOneWidget);
    expect(limb('Karana: Vishti (Bhadra) – 15:15'), findsOneWidget);
    expect(limb('Karana: Shakuni – 08-12-2026 04:13'), findsOneWidget);
    expect(limb('Karana: Chatushpada – 08-12-2026 17:15'), findsOneWidget);
    expect(text('Karttika, Amanta'), findsOneWidget);
    expect(text('Parabhava, Saka 1948 expired'), findsOneWidget);
    expect(find.bySemanticsLabel('Rahu kalam: 07:55 – 09:20'), findsOneWidget);
    // the reference time 12:10:59.6 truncates to 12:10; the engine's wall clock rounds to the second
    expect(find.bySemanticsLabel('Yamagandam: 10:45 – 12:11, now'), findsOneWidget); // running at the cursor: marked
    expect(find.bySemanticsLabel('Gulika kalam: 13:36 – 15:01'), findsOneWidget);
    await expectLater(find.byType(PanchangView), matchesGoldenFile('../goldens/views_time_panchang.png'));
  });

  testWidgets('Hindi: names from the glossary, no English left', (t) async {
    await show(t, PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: cursor), hindi: true);
    expect(text('सोमवार'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('^तिथि: चतुर्दशी, कृष्ण पक्ष – 08-12-2026 04:13')), findsOneWidget);
    expect(text('कार्तिक'), findsOneWidget);
    expect(latinWords(t), isEmpty);
    await expectLater(find.byType(PanchangView), matchesGoldenFile('../goldens/views_time_panchang_hi.png'));
    await show(t, DashaView(chart: chart, cursor: cursor), hindi: true);
    expect(latinWords(t), isEmpty);
    await show(t, DashaView(key: const ValueKey('kc'), chart: chart, cursor: cursor, system: 'kalachakra'), hindi: true);
    expect(latinWords(t), isEmpty);
    await show(t, TransitView(chart: chart, cursor: cursor), hindi: true);
    expect(latinWords(t), isEmpty);
  });
}
