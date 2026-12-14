// Phone UX of the chart screen and the analysis views (mobile_ux review, v1.2): the compact chart header, the dosha on
// the matching score card, the horary answer banner, phone tables without a sideways scroll, the dasha row menu with
// Undo, the system bars and sheet insets. A 360×740 Android phone in Hindi, the real engine.
// SHOTS=1 also saves each screen in light and dark to UXV_SHOTS (default build/uxv_shots), at 3× pixels.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/charts/kundli_chart.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/api/kundli.dart' show initEphemeris;
import 'package:app/src/rust/api/rules.dart' show matchCharts;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/shell/chart_header.dart';
import 'package:app/shell/hosted.dart';
import 'package:app/shell/inspector.dart' show Inspector;
import 'package:app/shell/panels.dart';
import 'package:app/ui/ui.dart' show PanelFrame;
import 'package:app/theme/theme.dart';
import 'package:app/views/kp/kp_view.dart';
import 'package:app/views/rules/matchmaking_view.dart';
import 'package:app/views/time/time_common.dart' show liveCursor;
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

/// The real engine and atlas (needs rust/target/release/librust_lib_app.dylib).
Future<Engine> realEngine() async {
  await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
  final tmp = Directory.systemTemp.createTempSync('uxv');
  initEphemeris(dir: tmp.path);
  final db = File('${tmp.path}/places.sqlite');
  File('assets/atlas/places_ship.sqlite').copySync(db.path); // a copy: never touch the shipped asset
  atlas.atlasOpen(path: db.path);
  return Engine()..atlasReady = true;
}

ChartRecord chart(String name, String sex, DateTime local, String place, double lat, double lon) => ChartRecord(
  name: name,
  sex: sex,
  birthLocal: local.toIso8601String().substring(0, 19),
  placeName: place,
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

final _shots = Platform.environment['SHOTS'] == '1';
final _dir = Platform.environment['UXV_SHOTS'] ?? 'build/uxv_shots';

// made-up people at real places (IST)
final suresh = chart('Suresh Patidar', 'm', DateTime(1978, 7, 14, 5, 45), 'Indore, Madhya Pradesh, IN', 22.7196, 75.8577);
final rahul = chart('Rahul Mishra', 'm', DateTime(1992, 2, 2, 11, 10), 'Jabalpur, Madhya Pradesh, IN', 23.1815, 79.9864);
final kavya = chart('Kavya Jain', 'f', DateTime(1996, 5, 30, 8, 35), 'Ujjain, Madhya Pradesh, IN', 23.1765, 75.7885);
final cursor = DateTime.utc(2026, 12, 10, 14, 34); // 20:04 IST

late Engine engine;

/// A 360×740 Android phone (3-button navigation: a 48 dp bar at the bottom).
void phone(WidgetTester t, {Size size = const Size(360, 740)}) {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 24, bottom: 48);
  addTearDown(() {
    t.view.reset();
    debugDefaultTargetPlatformOverride = null;
  });
}

/// The app's Hindi phone theme around [body] under an app bar.
Widget host(Widget body, {bool dark = false, String title = '', Widget? bottom}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildTheme(dark ? Brightness.dark : Brightness.light, hindi: true, touch: true),
  locale: const Locale('hi'),
  localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
  supportedLocales: L.supportedLocales,
  home: Scaffold(appBar: AppBar(title: Text(title)), body: body, bottomNavigationBar: bottom),
);

L hi(WidgetTester t) => L.of(t.element(find.byType(Scaffold).first));

/// The engine calls, including the futures not run through Slow (matching): until no progress indicator spins.
Future<void> ready(WidgetTester t) async {
  await settleAll(t);
  for (var i = 0; i < 400 && find.byType(ProgressIndicator).evaluate().isNotEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 16));
  }
  await settleAll(t);
}

Future<void> shot(WidgetTester t, String name) async {
  await ready(t);
  if (!_shots) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 3);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// No table inside [of] scrolls sideways.
void noSideways(Finder of) => expect(
  find.descendant(
    of: of,
    matching: find.byWidgetPredicate((w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
  ),
  findsNothing,
);

/// The phone chart page as the shell lays it out with the new header (mobile_shell wires [ChartHeader] there).
Widget chartPage(Focused f, {required bool dark}) => host(
  dark: dark,
  title: f.rec.name,
  bottom: NavigationBar(
    height: 64,
    destinations: const [
      NavigationDestination(icon: Icon(Icons.grid_view), label: 'कुंडली'),
      NavigationDestination(icon: Icon(Icons.timeline), label: 'दशा'),
      NavigationDestination(icon: Icon(Icons.public), label: 'गोचर'),
      NavigationDestination(icon: Icon(Icons.more_horiz), label: 'अधिक'),
    ],
  ),
  Builder(
    builder: (context) => CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: ChartHeader(f, onSettings: () {}, onNatal: () {}, onTransit: () {})),
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.only(top: Space.s), child: ChartPager(f)),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: PlanetStrip.extent(context), child: PlanetStrip(f)),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 360, child: DashaPanel(f))),
      ],
    ),
  ),
);

void main() {
  setUpAll(() async => engine = await realEngine());
  setUp(() => liveCursor.value = null);

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';

    testWidgets('#4 one compact header: chart, then the planet strip ($theme)', (t) async {
      phone(t, size: const Size(412, 915));
      final f = Focused(OpenChart(suresh), engine, cursor, onSelect: (_) {});
      await t.pumpWidget(chartPage(f, dark: dark));
      await settleAll(t);
      final header = t.getRect(find.byKey(const ValueKey('chartHeader')));
      expect(header.height, lessThanOrEqualTo(112), reason: 'was about 215 dp (settings line, pills, two lines)');
      expect(find.byKey(const ValueKey('settingsChip')), findsOneWidget);
      expect(find.byKey(const ValueKey('transitChip')), findsOneWidget);
      expect(find.text(hi(t).uxvTransitNow), findsOneWidget);
      // no settings caption under the pager's chart: the header has it
      expect(find.descendant(of: find.byType(ChartPager), matching: find.textContaining('उत्तर भारतीय')), findsNothing);
      // the chart and the whole planet strip above the bottom bar on a 915 dp phone
      final strip = t.getRect(find.byKey(const ValueKey('planetStrip')));
      expect(strip.bottom, lessThanOrEqualTo(t.getRect(find.byType(NavigationBar)).top));
      expect(t.takeException(), isNull);
    });

    testWidgets('#4 shots: natal and transit header ($theme)', (t) async {
      phone(t);
      final natal = OpenChart(suresh);
      await t.pumpWidget(chartPage(Focused(natal, engine, cursor, onSelect: (_) {}), dark: dark));
      await shot(t, 'chart_header_$theme');
      // the transit chart: the chip checked, the header tinted and saying so (Q15)
      await t.pumpWidget(
        chartPage(Focused(OpenChart(suresh, parent: natal), engine, cursor, onSelect: (_) {}), dark: dark),
      );
      await settleAll(t);
      final chip = t.widget<FilterChip>(find.byKey(const ValueKey('transitChip')));
      expect(chip.selected, isTrue);
      expect(find.textContaining(hi(t).uxvTransitShown), findsOneWidget);
      await shot(t, 'chart_header_transit_$theme');
      expect(t.takeException(), isNull);
    });

    testWidgets('#5 matching: the standing dosha on the score card, never a plain green auspicious ($theme)', (t) async {
      phone(t);
      // the result as the screen shows it (its FutureBuilder's engine call, run here outside the fake clock)
      final m = (await t.runAsync(() => matchCharts(groom: birthOf(rahul), bride: birthOf(kavya), ayanamsa: 'lahiri')))!;
      await t.pumpWidget(
        host(
          dark: dark,
          title: 'कुंडली मिलान',
          MatchmakingView(
            match: m,
            groomName: rahul.name,
            brideName: kavya.name,
            groomChart: const SizedBox(height: 300),
            brideChart: const SizedBox(height: 300),
          ),
        ),
      );
      await shot(t, 'match_card_$theme');
      final l = hi(t);
      final hero = find.byKey(const ValueKey('matchHero'));
      final nadi = '${l.rulesDoshaOf(l.rulesKoota('nadi'))}: ${l.uxCFaultStands}';
      expect(find.descendant(of: hero, matching: find.text(nadi)), findsOneWidget);
      expect(find.descendant(of: hero, matching: find.textContaining('पर दोष बना है')), findsOneWidget);
      expect(find.descendant(of: hero, matching: find.textContaining('शुभ ·')), findsNothing);
      // the koota rows: every column on the phone, none sideways
      expect(find.byKey(const ValueKey('kootaRows')), findsOneWidget);
      noSideways(find.byKey(const ValueKey('kootaRows')));
      await t.drag(find.byType(ListView).first, const Offset(0, -600));
      await shot(t, 'match_kootas_$theme');
      expect(t.takeException(), isNull);
    });

    testWidgets('#6 horary: the answer banner on the प्रश्न tab once the event is picked ($theme)', (t) async {
      phone(t);
      final jd = jdFromUtc(cursor);
      await t.pumpWidget(
        host(
          dark: dark,
          title: 'प्रश्न (अभी, नई दिल्ली)',
          KpView(jdUt: jd, lat: 28.6139, lon: 77.2090, cursorJd: jd, initialTab: 3, clock: () => cursor),
        ),
      );
      await settleAll(t);
      final l = hi(t);
      // short tab labels: all five whole (Q16)
      for (final s in [l.uxvKpTabChart, l.uxvKpTabCusps, l.uxvKpTabPromise, l.kpHorary, l.uxvKpTabTable]) {
        expect(find.text(s), findsWidgets);
      }
      expect(find.byKey(const ValueKey('horaryAnswer')), findsNothing);
      await t.enterText(find.byType(TextField).first, '108');
      await settleAll(t);
      // the common events as chips under the number (Q18)
      await t.tap(find.byKey(const ValueKey('event marriage')));
      await settleAll(t);
      final answer = find.byKey(const ValueKey('horaryAnswer'));
      expect(answer, findsOneWidget);
      expect(find.descendant(of: answer, matching: find.textContaining('${l.kpEventName('marriage')}: ')), findsOneWidget);
      // above the fold: under the number and the chips
      expect(t.getRect(answer).top, lessThan(500));
      await shot(t, 'horary_answer_$theme');
      // "More…" opens the full list as a bottom sheet
      await t.tap(find.byKey(const ValueKey('horaryEvent')));
      await settleAll(t);
      expect(find.byType(BottomSheet), findsOneWidget);
      await shot(t, 'horary_events_$theme');
      expect(t.takeException(), isNull);
    });

    testWidgets('#7 panchang: horas and kalas in one time column, nothing sideways ($theme)', (t) async {
      phone(t);
      await t.pumpWidget(
        host(
          dark: dark,
          title: 'पंचांग',
          Builder(
            builder: (context) => panchangView(Focused(OpenChart(suresh), engine, cursor)),
          ),
        ),
      );
      await settleAll(t);
      noSideways(find.byType(ListView).first);
      // the five limbs lead; the methods moved under the day's facts
      expect(t.getRect(find.text(hi(t).timeLimbs)).top, lessThan(t.getRect(find.text(hi(t).timeKalas)).top));
      await shot(t, 'panchang_top_$theme');
      await t.scrollUntilVisible(find.text(hi(t).timeHoras), 300, scrollable: find.byType(Scrollable).first);
      await shot(t, 'panchang_horas_$theme');
      expect(t.takeException(), isNull);
    });

    testWidgets('#7 KP cusps: the degree under the sign, the three lords without a sideways scroll ($theme)', (t) async {
      phone(t);
      final jd = suresh.jdUt;
      await t.pumpWidget(
        host(dark: dark, title: 'के.पी.', KpView(jdUt: jd, lat: suresh.lat, lon: suresh.lon, cursorJd: jdFromUtc(cursor))),
      );
      await settleAll(t);
      final cusps = find.ancestor(of: find.text(hi(t).kpCuspsPlacidus), matching: find.byType(PanelFrame));
      await t.scrollUntilVisible(cusps, 300, scrollable: find.byType(Scrollable).at(1));
      await shot(t, 'kp_cusps_$theme');
      noSideways(cusps);
      expect(t.takeException(), isNull);
    });

    testWidgets('#7 / W10 gochar: chart first, one row a planet with every column, nothing sideways ($theme)', (t) async {
      phone(t);
      await t.pumpWidget(
        host(dark: dark, title: 'गोचर', Builder(builder: (_) => transitView(Focused(OpenChart(suresh), engine, cursor)))),
      );
      await settleAll(t);
      final l = hi(t);
      expect(find.textContaining('+5'), findsNothing);
      expect(t.getRect(find.text(l.timeNatalTransit).first).top, lessThan(200)); // the chart leads
      await shot(t, 'gochar_chart_$theme');
      final rows = find.byKey(const ValueKey('gocharRows'));
      await t.scrollUntilVisible(rows, 400, scrollable: find.byType(Scrollable).first);
      noSideways(rows);
      expect(find.descendant(of: rows, matching: find.textContaining(l.timeVedha)), findsWidgets);
      await shot(t, 'gochar_rows_$theme');
      expect(t.takeException(), isNull);
    });

    testWidgets('#9 dasha: no icon on the rows; the row menu sets the period start, with Undo ($theme)', (t) async {
      phone(t);
      final moves = <DateTime>[];
      final f = Focused(OpenChart(suresh), engine, cursor, onCursor: moves.add, onSelect: (_) {});
      await t.pumpWidget(host(dark: dark, title: suresh.name, DashaPanel(f)));
      await settleAll(t);
      final l = hi(t);
      expect(find.byIcon(Icons.event_available_outlined), findsNothing);
      await shot(t, 'dasha_rows_$theme');
      // the running antar row: its long-press menu
      final row = find.textContaining('▸');
      await t.longPress(row.first);
      await settleAll(t);
      final go = find.textContaining('समय इस अवधि की शुरुआत पर करें');
      expect(go, findsOneWidget);
      await shot(t, 'dasha_menu_$theme');
      await t.tap(go);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(moves, hasLength(1));
      expect(find.textContaining('पर रोका गया'), findsOneWidget);
      await shot(t, 'dasha_snackbar_$theme');
      await t.tap(find.text(l.uxvUndo));
      await t.pump();
      expect(moves.last, cursor); // back where it was
      expect(t.takeException(), isNull);
    });

    testWidgets('system bars and sheets: the theme\'s icons, no scrim; the sheet footer above the bar ($theme)', (t) async {
      phone(t);
      final s = AppSettings(ChartDb.memory())..theme = dark ? AppTheme.dark : AppTheme.light;
      await t.pumpWidget(KundliApp(settings: s, engine: engine, dbPath: ':memory:'));
      await settleAll(t);
      final icons = dark ? Brightness.light : Brightness.dark;
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is AnnotatedRegion<SystemUiOverlayStyle> &&
              w.value.systemNavigationBarIconBrightness == icons &&
              w.value.systemNavigationBarContrastEnforced == false,
        ),
        findsWidgets,
      );
      await t.pumpWidget(const SizedBox());
      // the Inspector sheet (a tap on a house): its footer clears the 48 dp navigation bar
      final f = Focused(OpenChart(suresh), engine, cursor);
      await t.pumpWidget(
        host(
          dark: dark,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showRulesFor(context, f, const ChartHit(house: 1, sign: 2)),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await settleAll(t);
      expect(t.getRect(find.byType(BottomSheet)).bottom, 740);
      expect(t.getRect(find.byType(Inspector)).bottom, lessThanOrEqualTo(740 - 48));
      await shot(t, 'inspector_sheet_$theme');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Q21 transit labels: the legend names them in Hindi, no Latin "t"', (t) async {
    phone(t);
    await t.pumpWidget(
      host(
        const ChartLegend(
          data: ChartData(ascendantSign: 0, bodies: [], overlay: [ChartBody(abbr: 'Ma', sign: 4)]),
        ),
      ),
    );
    expect(find.text('गोचर'), findsOneWidget);
  });
}
