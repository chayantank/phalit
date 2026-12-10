// Phone polish of the chart and analysis views: the chart header at large text, the Inspector
// sheet over the navigation bar, matching in two slots (वर / वधू) with swap, the panchang's place and date, and the
// report screen (headline, type descriptions, share in the full-page viewer). A 360×740 Android phone in Hindi, the
// real engine. SHOTS=1 also saves each screen to POL2_SHOTS (default build/pol2_shots), at 3× pixels.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/chart_database.dart' show ChartDatabase;
import 'package:app/shell/chart_header.dart';
import 'package:app/shell/hosted.dart';
import 'package:app/shell/inspector.dart' show Inspector;
import 'package:app/shell/panels.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/api/kundli.dart' show initEphemeris;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:app/ui/ui.dart' show NowMark, PanelFrame;
import 'package:app/views/rules/matchmaking_view.dart' show MatchmakingView;
import 'package:app/views/time/time_common.dart' show liveCursor;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

final _shots = Platform.environment['SHOTS'] == '1';
final _dir = Platform.environment['POL2_SHOTS'] ?? 'build/pol2_shots';

ChartRecord person(String name, String sex, DateTime local, String place, String placeHi, double lat, double lon) =>
    ChartRecord(
      name: name,
      sex: sex,
      birthLocal: local.toIso8601String().substring(0, 19),
      placeName: place,
      placeNameHi: placeHi,
      lat: lat,
      lon: lon,
      country: 'IN',
      tzZone: 'Asia/Kolkata',
      tzChoice: {'label': 'Asia/Kolkata (IST)', 'offset': 19800},
      utcOffsetS: 19800,
      jdUt: jdFromUtc(
        DateTime.utc(local.year, local.month, local.day, local.hour, local.minute).subtract(const Duration(seconds: 19800)),
      ),
      accuracy: 'A',
      uncertaintyMin: 5,
      profileId: 'parashari_lahiri',
    );

// made-up people at real places (IST)
final meera = person('Meera Saxena', 'f', DateTime(1990, 8, 9, 16, 40), 'Gwalior, Madhya Pradesh, IN',
    'ग्वालियर, मध्य प्रदेश', 26.2183, 78.1828);
final rahul = person('Rahul Mishra', 'm', DateTime(1992, 2, 2, 11, 10), 'Jabalpur, Madhya Pradesh, IN',
    'जबलपुर, मध्य प्रदेश', 23.1815, 79.9864);
final suresh = person('Suresh Patidar', 'm', DateTime(1978, 7, 14, 5, 45), 'Indore, Madhya Pradesh, IN',
    'इन्दौर, मध्य प्रदेश', 22.7196, 75.8577);
final kavya = person('Kavya Jain', 'f', DateTime(1996, 5, 30, 8, 35), 'Ujjain, Madhya Pradesh, IN',
    'उज्जैन, मध्य प्रदेश', 23.1765, 75.7885);
// a long place name: at the largest text it must move to its own line whole, never be cut
final long = person('Pooja Agrawal', 'f', DateTime(1988, 3, 21, 23, 55), 'Chhatrapati Sambhajinagar, Maharashtra, IN',
    'छत्रपति संभाजीनगर, महाराष्ट्र', 19.8762, 75.3433);
final cursor = DateTime.utc(2026, 12, 10, 14, 34); // 20:04 IST

late Engine engine;

/// A 360×740 Android phone; [nav] the navigation bar's height (48: 3 buttons; 24: the gesture bar).
void phone(WidgetTester t, {Size size = const Size(360, 740), double nav = 48}) {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = FakeViewPadding(top: 24, bottom: nav);
  t.view.viewPadding = FakeViewPadding(top: 24, bottom: nav);
  addTearDown(() {
    t.view.reset();
    debugDefaultTargetPlatformOverride = null;
  });
}

/// The app's Hindi phone theme around [body] under an app bar, at text scale [text] (1.5: बहुत बड़ा).
Widget host(Widget body, {bool dark = false, String title = '', Widget? bottom, double text = 1}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildTheme(dark ? Brightness.dark : Brightness.light, hindi: true, touch: true),
  locale: const Locale('hi'),
  localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
  supportedLocales: L.supportedLocales,
  builder: (context, child) =>
      MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
  home: Scaffold(appBar: AppBar(title: Text(title)), body: body, bottomNavigationBar: bottom),
);

L hi(WidgetTester t) => L.of(t.element(find.byType(Scaffold).first));

/// The engine calls, including futures not run through Slow (matching, the report preview): until nothing spins.
Future<void> ready(WidgetTester t) async {
  await settleAll(t);
  for (var i = 0; i < 400 && find.byWidgetPredicate((w) => w is ProgressIndicator).evaluate().isNotEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 16));
  }
  await settleAll(t);
}

Future<void> shot(WidgetTester t, String name) async {
  await ready(t);
  if (!_shots) return;
  // the page images decode on the real event loop
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump();
  }
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 3);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// The phone chart page's top: the header, then the pager (mobile_shell wires [ChartHeader] there).
Widget chartTop(Focused f, {bool dark = false, double text = 1}) => host(
  dark: dark,
  text: text,
  title: f.rec.name,
  ListView(children: [
    ChartHeader(f, onSettings: () {}, onNatal: () {}, onTransit: () {}),
    Padding(padding: const EdgeInsets.only(top: Space.s), child: ChartPager(f)),
  ]),
);

/// Every text in [of] drawn whole: none faded or cut at its edge.
void noneCut(WidgetTester t, Finder of) {
  for (final e in find.descendant(of: of, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    expect(p.debugHasOverflowShader, isFalse, reason: '${p.text.toPlainText()} ${p.size}');
    expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
  }
}

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    final tmp = Directory.systemTemp.createTempSync('pol2');
    initEphemeris(dir: tmp.path);
    final db = File('${tmp.path}/places.sqlite');
    File('assets/atlas/places_ship.sqlite').copySync(db.path); // a copy: never touch the shipped asset
    atlas.atlasOpen(path: db.path);
    engine = Engine()..atlasReady = true;
  });
  setUp(() => liveCursor.value = null);

  group('#1 chart header', () {
    for (final (text, name) in [(1.0, 'normal'), (1.2, 'large'), (1.5, 'huge')]) {
      for (final c in [meera, long]) {
        testWidgets('${c.name} at $name text: the place whole, the dasha chain in one piece', (t) async {
          phone(t);
          final f = Focused(OpenChart(c), engine, cursor, onSelect: (_) {});
          await t.pumpWidget(chartTop(f, text: text));
          await settleAll(t);
          final header = find.byKey(const ValueKey('chartHeader'));
          final city = c.placeNameHi!.split(',').first;
          // the place is one text of its own, drawn whole inside the header
          final place = find.descendant(of: header, matching: find.text(city));
          expect(place, findsOneWidget);
          expect(t.getRect(place).right, lessThanOrEqualTo(t.getRect(header).right));
          noneCut(t, header);
          // the running dasha: its chain and date one text, never split at a dash
          final dasha = RunningDashaLine.text(t.element(header), f);
          expect(find.descendant(of: header, matching: find.text(dasha)), findsOneWidget);
          // the text lines: the parts' tops, those within a few dp one line
          final tops = [
            for (final k in ['headerWhen', 'headerFacts'])
              for (final e in find.descendant(of: find.byKey(ValueKey(k)), matching: find.byType(RichText)).evaluate())
                (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy,
          ]..sort();
          var rows = 1;
          for (var i = 1; i < tops.length; i++) {
            if (tops[i] - tops[i - 1] > 8) rows++;
          }
          // at most three lines at normal text, four at the largest; nothing cut (it was three with the place cut)
          expect(rows, lessThanOrEqualTo(c == long || text == 1.5 ? 4 : 3), reason: '$tops');
          if (text == 1) expect(t.getRect(header).height, lessThanOrEqualTo(120));
          if (text > 1) {
            // the chips are icons, so the facts keep the width
            expect(find.descendant(of: header, matching: find.byType(ActionChip)), findsNothing);
            expect(find.byTooltip(hi(t).uxvTransitNow), findsOneWidget);
          }
          expect(t.takeException(), isNull);
          if (c == meera) await shot(t, 'header_${name}_light');
        });
      }
    }

    testWidgets('huge text, dark; the transit view: the icon toggle on, the zone dropped before the place', (t) async {
      phone(t);
      final natal = OpenChart(meera);
      await t.pumpWidget(chartTop(Focused(natal, engine, cursor, onSelect: (_) {}), dark: true, text: 1.5));
      await shot(t, 'header_huge_dark');
      await t.pumpWidget(
        chartTop(Focused(OpenChart(meera, parent: natal), engine, cursor, onSelect: (_) {}), dark: true, text: 1.5),
      );
      await settleAll(t);
      final toggle = t.widget<IconButton>(find.byKey(const ValueKey('transitChip')));
      expect(toggle.isSelected, isTrue);
      expect(find.text('ग्वालियर'), findsOneWidget);
      noneCut(t, find.byKey(const ValueKey('chartHeader')));
      await shot(t, 'header_huge_transit_dark');
    });
  });

  for (final (nav, kind) in [(48.0, '3button'), (24.0, 'gesture')]) {
    testWidgets('#2 Inspector sheet ($kind navigation): its footer above the bar, as the phone shell opens it', (t) async {
      phone(t, nav: nav);
      final f = Focused(OpenChart(meera), engine, cursor, selected: (planet: null, house: 1, dasha: null, varga: null));
      // the phone shell's sheet: a draggable sheet drawn to the screen's edge, the Inspector filling it
      await t.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                builder: (ctx) => DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: .6,
                  builder: (ctx, sc) => Inspector(f, onClose: () => Navigator.pop(ctx)),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await settleAll(t);
      final footer = find.descendant(of: find.byType(Inspector), matching: find.textContaining('BPHS'));
      expect(footer, findsWidgets);
      expect(t.getRect(footer.last).bottom, lessThanOrEqualTo(740 - nav));
      await shot(t, 'inspector_$kind');
      // the other way in (hosted.dart's sheet, already in a SafeArea): no double gap
      expect(t.takeException(), isNull);
    });
  }

  group('#3 matching: two slots', () {
    late ChartDb db;
    setUp(() {
      db = ChartDb.memory()
        ..save(rahul)
        ..save(suresh)
        ..save(kavya)
        ..save(meera);
    });

    Widget pane(ChartDb db, ChartRecord me, {bool dark = false}) => host(
      dark: dark,
      title: 'कुंडली मिलान',
      MatchPane(Focused(OpenChart(db.list().firstWhere((c) => c.name == me.name)), engine, cursor), db),
    );

    testWidgets('the open chart in its slot, the other to choose: the opposite sex first; swap in one tap', (t) async {
      phone(t);
      await t.pumpWidget(pane(db, rahul));
      await ready(t);
      final l = hi(t);
      final slots = find.byKey(const ValueKey('matchSlots'));
      // वर: Rahul (a man), वधू to choose
      expect(find.descendant(of: slots, matching: find.text(l.rulesGroom)), findsOneWidget);
      expect(find.descendant(of: slots, matching: find.text('वधू')), findsOneWidget);
      expect(find.descendant(of: slots, matching: find.text('Rahul Mishra')), findsOneWidget);
      expect(find.text('वधू चुनें'), findsOneWidget);
      // suggestions: the women first, Suresh (a man) still offered after them
      final chips = [for (final e in find.byType(ActionChip).evaluate()) ((e.widget as ActionChip).label as Text).data];
      expect(chips.take(2).toSet(), {'Kavya Jain', 'Meera Saxena'});
      expect(chips, contains('Suresh Patidar'));
      await shot(t, 'match_slots_light');
      // the picker sheet: the same order, each with its sex
      await t.tap(find.byKey(const ValueKey('matchChoose')));
      await settleAll(t);
      expect(find.text('वधू चुनें'), findsWidgets);
      final names = [
        for (final e in find.byWidgetPredicate((w) => w is ListTile && '${w.key}'.contains('partner')).evaluate())
          ((e.widget as ListTile).title as Text).data,
      ];
      expect(names.take(2).toSet(), {'Kavya Jain', 'Meera Saxena'});
      expect(names.last, 'Suresh Patidar');
      await shot(t, 'match_picker_light');
      await t.tap(find.text('Kavya Jain').last);
      await ready(t);
      expect(find.descendant(of: slots, matching: find.text('Kavya Jain')), findsOneWidget);
      expect(find.byType(MatchmakingView), findsOneWidget);
      expect(t.widget<MatchmakingView>(find.byType(MatchmakingView)).groomName, 'Rahul Mishra');
      // the slots name both: the result does not repeat "वर: … · वधू: …" with its own swap
      expect(find.textContaining('वर: Rahul'), findsNothing);
      await shot(t, 'match_both_light');
      // one tap swaps them
      await t.tap(find.byKey(const ValueKey('matchSwap')));
      await ready(t);
      expect(t.widget<MatchmakingView>(find.byType(MatchmakingView)).groomName, 'Kavya Jain');
      expect(t.widget<MatchmakingView>(find.byType(MatchmakingView)).brideName, 'Rahul Mishra');
      await shot(t, 'match_swapped_light');
      expect(t.takeException(), isNull);
    });

    testWidgets('a woman\'s chart: she is वधू, men suggested first (dark)', (t) async {
      phone(t);
      await t.pumpWidget(pane(db, kavya, dark: true));
      await ready(t);
      expect(find.text('वर चुनें'), findsOneWidget);
      final chips = [for (final e in find.byType(ActionChip).evaluate()) ((e.widget as ActionChip).label as Text).data];
      expect(chips.take(2).toSet(), {'Rahul Mishra', 'Suresh Patidar'});
      await shot(t, 'match_slots_dark');
    });
  });

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('#5 panchang: the place and date first; the running limbs say अभी ($theme)', (t) async {
      phone(t);
      await t.pumpWidget(
        host(dark: dark, title: 'पंचांग', Builder(builder: (_) => panchangView(Focused(OpenChart(meera), engine, cursor)))),
      );
      await settleAll(t);
      final top = find.byKey(const ValueKey('panchangFor'));
      expect(top, findsOneWidget);
      expect(find.descendant(of: top, matching: find.textContaining('ग्वालियर · 10-12-2026')), findsOneWidget);
      expect(t.getRect(top).top, lessThan(120));
      expect(t.getRect(top).bottom, lessThan(t.getRect(find.text(hi(t).timeLimbs)).top));
      // the running tithi, nakshatra, yoga and karana marked, and the limbs still without a sideways scroll
      final limbs = find.ancestor(of: find.text(hi(t).timeLimbs), matching: find.byType(PanelFrame));
      expect(find.descendant(of: limbs, matching: find.byType(NowMark)), findsWidgets);
      expect(find.descendant(of: limbs, matching: find.byWidgetPredicate((w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal)), findsNothing);
      await shot(t, 'panchang_top_$theme');
      expect(t.takeException(), isNull);
    });
  }

  group('#6 report screen', () {
    Future<void> open(WidgetTester t, {bool dark = false}) async {
      phone(t);
      final s = AppSettings(ChartDb.memory())..language = 'hi';
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(dark ? Brightness.dark : Brightness.light, hindi: true, touch: true),
          locale: const Locale('hi'),
          localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: L.supportedLocales,
          home: ReportBuilder(chart: meera, engine: engine, settings: s),
        ),
      );
      for (var i = 0; i < 400 && find.byKey(const ValueKey('reportHeadline')).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await ready(t);
    }

    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      testWidgets('headline: the client and the type; pages and size small ($theme)', (t) async {
        await open(t, dark: dark);
        final head = t.widget<Text>(find.byKey(const ValueKey('reportHeadline')));
        expect(head.data, 'Meera Saxena · ग्राहक सारांश');
        final info = find.textContaining('KB ·');
        expect(info, findsOneWidget);
        expect(t.widget<Text>(info).style!.fontSize, lessThan(head.style!.fontSize!));
        await shot(t, 'report_$theme');
      });
    }

    testWidgets('the type list: each type with a line on what it holds; the pick changes the report', (t) async {
      await open(t);
      await t.tap(find.text(hi(t).flowReportOptions));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('reportType')));
      await t.pumpAndSettle();
      final l = hi(t);
      for (final id in ['brief', 'technical', 'kp', 'match', 'traditional']) {
        expect(find.text(l.pol2ReportTypeInfo(id)), findsOneWidget, reason: id);
        expect(l.pol2ReportTypeInfo(id), isNot(endsWith('.'))); // Hindi: no Latin full stop
      }
      await shot(t, 'report_types_light');
      await t.tap(find.byKey(const ValueKey('type traditional')));
      await t.pump(const Duration(milliseconds: 500)); // the sheet closes; the report renders again
      await ready(t);
      expect(find.textContaining('पारंपरिक कुंडली ▾'), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('reportHeadline'))).data, 'Meera Saxena · पारंपरिक कुंडली');
    });

    testWidgets('the full-page view has Share: it opens the send sheet', (t) async {
      await open(t);
      await t.tap(find.byType(PageView));
      await t.pumpAndSettle();
      expect(find.byType(ReportPageViewer), findsOneWidget);
      final share = find.byKey(const ValueKey('viewerShare'));
      expect(share, findsOneWidget);
      await shot(t, 'report_viewer_light');
      await t.tap(share);
      await t.pumpAndSettle();
      expect(find.text(hi(t).sendTitle), findsOneWidget);
      await shot(t, 'report_viewer_share_light');
    });
  });

  testWidgets('the chart picker with no charts: says so in words, one New chart, no "1 कुंडली"', (t) async {
    phone(t);
    await t.pumpWidget(
      host(ChartDatabase(db: ChartDb.memory(), engine: engine, profileId: 'parashari_lahiri', title: 'मिलान')),
    );
    await t.pumpAndSettle();
    expect(find.text('1 कुंडली'), findsNothing);
    expect(find.text('1 कुंडली'), findsNothing);
    expect(find.text(hi(t).pol1EmptyDb), findsOneWidget);
    expect(find.text(hi(t).newChart), findsOneWidget); // the empty state's button, no second one as the FAB
    expect(find.byType(FloatingActionButton), findsNothing);
    await shot(t, 'picker_empty_light');
  });
}
