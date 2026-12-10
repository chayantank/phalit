// The phone home (the start page) and quick intake: every start lands on home, not a chart; the today card, the
// feature tiles and what each opens, recent clients with their running dasha, search in the app bar, the empty
// state, large text and dark mode at 360 dp, Back from a chart, the launcher shortcuts and a shared message.
// SHOTS=<dir> also writes screenshots there (home in Hindi and English, empty and with 6 clients, light and dark,
// normal and very large text, 360×740).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/clients/client_actions.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/mobile/home_today.dart' show limbEnd;
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/src/rust/api/time.dart' as rs;
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:app/views/kp/kp_view.dart';
import 'package:app/shell/hosted.dart' show MatchPane;
import 'package:app/views/time/panchang_view.dart';
import 'package:app/views/time/transit_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

/// The real chart computation: the running dasha needs its levels.
class _Dasha extends FakeEngine {
  final _real = Engine();
  @override
  ChartView compute(double jdUt, double lat, double lon,
          {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) =>
      _real.compute(jdUt, lat, lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
}

const phone = Size(412, 915), small = Size(360, 640), shotSize = Size(360, 740), tablet = Size(1280, 800);

const _six = ['Ramesh Kumar', 'सुनीता वर्मा', 'Anita Verma', 'राहुल मिश्रा', 'Kavya Jain', 'Suresh Patidar'];

Future<WorkspaceState> _app(WidgetTester t,
    {Size size = phone, String lang = 'en', List<String> clients = const ['Ramesh Kumar', 'सुनीता वर्मा'],
    bool opened = false, AppTheme theme = AppTheme.light, double zoom = 1, Place? home = pune}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory();
  for (final n in clients) {
    final c = sampleChart(name: n);
    db.save(c);
    if (opened) db.markOpened(c.id); // a relaunch: the last chart reopens behind home
  }
  final s = AppSettings(db)
    ..language = lang
    ..theme = theme
    ..zoom = zoom
    ..homePlace = home; // null: not chosen yet (the card asks for it)
  await t.pumpWidget(KundliApp(settings: s, engine: _Dasha(), dbPath: ':memory:'));
  await settleAll(t);
  await _today(t);
  return t.state<WorkspaceState>(find.byType(Workspace, skipOffstage: false));
}

/// The today card computes off the UI thread.
Future<void> _today(WidgetTester t) async {
  for (var i = 0; i < 40 && !_onHome(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  }
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await settleAll(t);
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await settleAll(t);
  await _today(t);
}

bool _onHome() =>
    find.byKey(const ValueKey('todayStrip')).evaluate().isNotEmpty ||
    find.byKey(const ValueKey('todayPrompt')).evaluate().isNotEmpty;

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('a cold start lands on home, the last chart open behind it; today card, tiles, recent clients', (t) async {
    final ws = await _app(t, opened: true);
    expect(_onHome(), isTrue);
    expect(find.byType(NavigationBar), findsNothing);
    expect(ws.current!.rec.kind, 'natal'); // still open: the chart switcher has it
    expect(find.textContaining('Today · '), findsOneWidget);
    expect(find.text('Tithi  '), findsNothing);
    expect(find.textContaining('Rahu kalam'), findsOneWidget);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget);
    for (final k in ['clients', 'now', 'horary', 'match', 'panchang', 'dasha', 'transit', 'kp', 'report', 'import',
      'backup', 'settings']) {
      expect(find.byKey(ValueKey('tile_$k')), findsOneWidget, reason: k);
    }
    // one list of clients, each with its running MD–AD and when the AD ends
    expect(find.text('Recent clients'), findsOneWidget);
    expect(find.text('Open charts'), findsNothing);
    await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
    expect(find.textContaining(RegExp(r'^\w+–\w+ · to \d\d-\d\d-\d{4}$')), findsWidgets);
    expect(find.byIcon(Icons.close), findsNothing); // no × per row: long-press
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await _done(t);
  });

  testWidgets('first run ends on home', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    t.view.physicalSize = phone;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(KundliApp(settings: AppSettings(ChartDb.memory()), engine: _Dasha(), dbPath: ':memory:',
        wizard: true));
    await t.pumpAndSettle();
    // a phone has no step chips: Next to the last step
    while (find.text('Start').evaluate().isEmpty) {
      await t.tap(find.byKey(const ValueKey('wizardNext')));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Start'));
    await settleAll(t);
    await _today(t);
    expect(find.byType(MobileShell), findsOneWidget);
    expect(_onHome(), isTrue);
    expect(find.byKey(const ValueKey('homeWelcome')), findsOneWidget);
    await _done(t);
  });

  testWidgets('search in the app bar, in either script; Back closes it', (t) async {
    await _app(t);
    expect(find.byKey(const ValueKey('homeSearch')), findsNothing);
    await _tap(t, find.byKey(const ValueKey('homeSearchButton')));
    await t.enterText(find.byKey(const ValueKey('homeSearch')), 'रमेश');
    await t.pumpAndSettle();
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('सुनीता वर्मा'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('homeSearch')), 'Sunita');
    await t.pumpAndSettle();
    expect(find.text('सुनीता वर्मा'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsNothing);
    await _back(t);
    expect(find.byKey(const ValueKey('homeSearch')), findsNothing);
    expect(find.byKey(const ValueKey('tile_clients')), findsOneWidget);
    await _done(t);
  });

  testWidgets('every tile opens its screen; Back comes home', (t) async {
    final ws = await _app(t);
    Future<void> pick() async {
      expect(find.byType(ChartDatabase), findsOneWidget);
      await _tap(t, find.text('Ramesh Kumar').last);
    }

    await _tap(t, find.byKey(const ValueKey('tile_clients')));
    expect(find.byType(ChartDatabase), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_now')));
    expect(ws.current!.rec.kind, 'now');
    expect(find.byType(NavigationBar), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_horary')));
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_panchang')));
    expect(find.byType(PanchangView), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_match')));
    expect(find.text('Matching: pick the groom or the bride'), findsOneWidget);
    await pick();
    expect(find.byType(MatchPane), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_dasha')));
    expect(find.text('Dasha: pick a client'), findsOneWidget);
    await pick();
    expect(ws.current!.rec.name, 'Ramesh Kumar');
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    // from a tile: Back goes up the dasha levels, then home (not to the Chart tab)
    for (var i = 0; i < 4 && !_onHome(); i++) {
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
      await _back(t);
    }
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_transit')));
    await pick();
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    expect(find.byType(TransitView), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_kp')));
    await pick();
    expect(find.byType(KpView), findsOneWidget); // its own page while the third tab is Transit
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_report')));
    await pick();
    expect(find.byType(ReportBuilder), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    // Import starts with the system file picker (no plugin in tests: an error snack bar, still home)
    await _tap(t, find.byKey(const ValueKey('tile_import')));
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_settings')));
    expect(find.byType(SettingsScreen), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);
    await _done(t);
  });

  testWidgets('a client: tap opens the chart, Back comes home; long-press removes it from the recent list', (t) async {
    final ws = await _app(t, opened: true);
    await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
    await _tap(t, find.text('Ramesh Kumar'));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(ws.current!.rec.name, 'Ramesh Kumar');
    await _back(t);
    expect(_onHome(), isTrue);
    await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
    await t.longPress(find.text('Ramesh Kumar'));
    await t.pumpAndSettle();
    expect(find.byType(ClientActionsSheet), findsOneWidget); // the shared client sheet, with home's own row
    await _tap(t, find.text('Client details'));
    expect(find.byType(ClientPage), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('clientOpen')));
    expect(ws.current!.rec.name, 'Ramesh Kumar'); // the page's Open chart opens it
    await _back(t);
    await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
    await t.longPress(find.text('Ramesh Kumar'));
    await t.pumpAndSettle();
    await _tap(t, find.text('Remove from recent'));
    expect(_onHome(), isTrue); // closing it does not jump to the Now chart
    expect(ws.open.any((o) => o.rec.name == 'Ramesh Kumar'), isFalse);
    expect(find.text('Ramesh Kumar'), findsNothing);
    expect(ws.db.list().length, 2); // still saved
    await _done(t);
  });

  testWidgets('a new user: the welcome card, no client list', (t) async {
    await _app(t, clients: const []);
    expect(find.byKey(const ValueKey('homeWelcome')), findsOneWidget);
    expect(find.text('Make your first chart'), findsOneWidget);
    expect(find.byKey(const ValueKey('homeRestore')), findsOneWidget);
    expect(find.text('Recent clients'), findsNothing);
    await _done(t);
  });

  for (final lang in ['hi', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('360×640 very large text, $lang, ${dark ? 'dark' : 'light'}: tiles reflow, nothing overflows', (t) async {
        await _app(t, size: small, lang: lang, clients: _six, theme: dark ? AppTheme.dark : AppTheme.light, zoom: 1.5);
        expect(t.takeException(), isNull);
        // fewer columns (3 or 2): the fourth tile starts a row
        await t.scrollUntilVisible(find.byKey(const ValueKey('tile_match')), 300);
        final y = t.getTopLeft(find.byKey(const ValueKey('tile_clients'))).dy;
        expect(t.getTopLeft(find.byKey(const ValueKey('tile_match'))).dy, greaterThan(y));
        await t.scrollUntilVisible(find.byKey(const ValueKey('homeSeeAll')), -300);
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  // the clients he opens most come before the tools, on the first screen of a 360×740 phone even at the
  // largest text
  for (final zoom in [1.0, 1.5]) {
    testWidgets('360×740 at ${zoom == 1 ? 'normal' : 'very large'} text: recent clients above the tiles, on the first '
        'screen', (t) async {
      await _app(t, size: shotSize, lang: 'hi', clients: _six, opened: true, zoom: zoom);
      final avatars = find.byType(ClientAvatar);
      final today = t.getRect(find.byKey(const ValueKey('todayStrip')));
      final newChart = t.getRect(find.byKey(const ValueKey('homeNewChart')));
      final first = t.getRect(avatars.first);
      expect(today.bottom, lessThanOrEqualTo(newChart.top));
      expect(newChart.bottom, lessThan(first.top));
      expect(first.bottom, lessThan(shotSize.height), reason: 'the first client is on the first screen');
      if (zoom == 1) {
        // 3 to 5 of them, the tools after them
        final shown = avatars.evaluate().where((e) => t.getRect(find.byWidget(e.widget)).bottom < shotSize.height);
        expect(shown.length, inInclusiveRange(3, 5));
      }
      expect(find.text('हाल के ग्राहक'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('tile_clients')), 300);
      expect(t.getRect(find.byKey(const ValueKey('tile_clients'))).top, greaterThan(t.getRect(avatars.last).bottom));
      expect(find.text('सभी ग्राहक'), findsOneWidget); // not a bare "ग्राहक" beside "हाल के ग्राहक"
      expect(find.text('अभी'), findsWidgets); // one line, not "अभी की कुंडली" on two
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // the card never guesses the place from the last saved chart
  testWidgets('no home place: the card asks for the city (no panchang); choosing one shows the panchang there',
      (t) async {
    final ws = await _app(t, lang: 'hi', clients: _six, opened: true, home: null);
    expect(find.byKey(const ValueKey('todayPrompt')), findsOneWidget);
    expect(find.byKey(const ValueKey('todayStrip')), findsNothing);
    expect(find.text('आज का पंचांग देखने के लिए अपना शहर चुनें'), findsOneWidget);
    expect(find.textContaining('राहु काल', findRichText: true), findsNothing);
    await _tap(t, find.byKey(const ValueKey('pickHomePlace')));
    expect(find.text('आपका शहर'), findsOneWidget);
    expect(find.textContaining('अभी की कुंडली पर खुलता'), findsNothing); // the old "opens on the Now chart"
    await t.enterText(find.byType(TextField).last, 'Pune');
    await t.pumpAndSettle();
    expect(find.text('Pune, Maharashtra'), findsNothing); // Hindi names in Hindi
    await _tap(t, find.text('पुणे, महाराष्ट्र'));
    await _today(t);
    expect(ws.widget.settings.homePlace!.name, 'Pune');
    expect(find.byKey(const ValueKey('todayPrompt')), findsNothing);
    expect(find.byKey(const ValueKey('todayStrip')), findsOneWidget);
    expect(find.textContaining('आज · पुणे'), findsOneWidget);
    expect(find.textContaining('राहु काल', findRichText: true), findsOneWidget);
    await _done(t);
  });

  testWidgets('no home place: Now and the panchang ask for the city first; a horary over a client uses its place',
      (t) async {
    final ws = await _app(t, clients: const ['Ramesh Kumar'], opened: true, home: null);
    await _tap(t, find.byKey(const ValueKey('tile_now')));
    expect(find.text('Your city'), findsOneWidget); // asked, not guessed
    await _tap(t, find.text('Cancel'));
    expect(_onHome(), isTrue);
    expect(ws.widget.settings.homePlace, isNull);
    await _tap(t, find.byKey(const ValueKey('tile_panchang')));
    expect(find.text('Your city'), findsOneWidget);
    await _tap(t, find.text('Cancel'));
    expect(find.byType(PanchangView), findsNothing);
    // a client's chart open: its horary is judged at the client's place, without asking
    await _tap(t, find.text('Ramesh Kumar'));
    await _tap(t, find.byIcon(Icons.more_horiz));
    await _tap(t, find.byKey(const ValueKey('tile_horary')));
    expect(find.text('Your city'), findsNothing);
    expect(ws.current!.rec.kind, 'now');
    expect(ws.current!.rec.lat, sampleChart().lat);
    await _done(t);
  });

  testWidgets('no clients: a picker says none (not "1 chart") and offers New chart once', (t) async {
    await _app(t, lang: 'hi', clients: const []);
    await _tap(t, find.byKey(const ValueKey('tile_dasha')));
    expect(find.byType(ChartDatabase), findsOneWidget);
    expect(find.text('1 कुंडली'), findsNothing);
    expect(find.text('कोई कुंडली नहीं'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing); // the empty state's button is the one
    expect(find.textContaining('क्लाइंट'), findsNothing); // ग्राहक, as everywhere else
    await _done(t);
  });

  testWidgets('a client row and the client sheet show the same initials', (t) async {
    await _app(t, clients: const ['Suresh Patidar'], opened: true);
    expect(find.text('SP'), findsOneWidget);
    expect(find.text('S'), findsNothing);
    await _done(t);
  });

  testWidgets('a new chart starts with no place when none is chosen', (t) async {
    await _app(t, clients: const [], home: null);
    await _tap(t, find.byKey(const ValueKey('homeNewChart')).first);
    expect(find.textContaining('Home place'), findsNothing);
    expect(find.textContaining('Ujjain'), findsNothing);
    await _done(t);
  });

  testWidgets('landscape and tablet', (t) async {
    await _app(t, size: const Size(740, 360));
    expect(t.takeException(), isNull);
    await _done(t);
    await _app(t, size: tablet, lang: 'hi');
    expect(find.byKey(const ValueKey('todayStrip')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'home_tablet_hi');
    await _done(t);
  });

  testWidgets('screenshots: hi/en, empty/6 clients, light/dark, normal/very large', (t) async {
    if (Platform.environment['SHOTS'] == null) return;
    for (final lang in ['hi', 'en']) {
      for (final n in [0, 6]) {
        for (final dark in [false, true]) {
          for (final zoom in [1.0, 1.5]) {
            await _app(t, size: shotSize, lang: lang, clients: _six.take(n).toList(), opened: n > 0,
                theme: dark ? AppTheme.dark : AppTheme.light, zoom: zoom);
            final name = 'home_${lang}_${n == 0 ? 'empty' : 'clients'}_${dark ? 'dark' : 'light'}_'
                '${zoom == 1 ? 'normal' : 'huge'}';
            await _shot(t, name);
            await t.drag(find.byType(ListView).first, const Offset(0, -2000));
            await t.pumpAndSettle();
            await _shot(t, '${name}_end');
            expect(t.takeException(), isNull);
            await _done(t);
          }
        }
      }
    }
  });

  testWidgets('screenshots: no city yet, the ⋮ menus, the display and time sheets, the city dialog', (t) async {
    if (Platform.environment['SHOTS'] == null) return;
    for (final dark in [false, true]) {
      final d = dark ? 'dark' : 'light';
      await _app(t, size: shotSize, lang: 'hi', clients: const [], home: null, theme: dark ? AppTheme.dark : AppTheme.light);
      await _shot(t, 'pol1_home_noplace_empty_$d');
      await _done(t);
      final ws = await _app(t, size: shotSize, lang: 'hi', clients: _six, opened: true, home: null,
          theme: dark ? AppTheme.dark : AppTheme.light);
      await _shot(t, 'pol1_home_noplace_clients_$d');
      await _tap(t, find.byKey(const ValueKey('pickHomePlace')));
      await t.enterText(find.byType(TextField).last, 'pu');
      await t.pumpAndSettle();
      await _shot(t, 'pol1_city_dialog_$d');
      await _tap(t, find.text('पुणे, महाराष्ट्र'));
      await _today(t);
      await _shot(t, 'pol1_home_place_clients_$d');
      await _tap(t, find.byKey(const ValueKey('overflowMenu')));
      await _shot(t, 'pol1_home_menu_$d');
      await _tap(t, find.text('दिखावट…'));
      await _shot(t, 'pol1_display_sheet_$d');
      await _back(t);
      await _tap(t, find.byType(ClientAvatar).first);
      await _tap(t, find.byKey(const ValueKey('overflowMenu')));
      await _shot(t, 'pol1_chart_menu_$d');
      await _back(t);
      await _tap(t, find.text('दशा'));
      await _tap(t, find.byKey(const ValueKey('timePill')));
      await _shot(t, 'pol1_time_sheet_$d');
      await _tap(t, find.byKey(const ValueKey('timeStepsMore')));
      await _shot(t, 'pol1_time_sheet_more_$d');
      await _back(t);
      ws.openViewPage(ViewId.kp.index);
      await settleAll(t);
      await _shot(t, 'pol1_kp_title_$d');
      expect(t.takeException(), isNull);
      await _done(t);
    }
  });

  testWidgets('search by phone digits; no match offers a new chart with the name typed', (t) async {
    final ws = await _app(t);
    ws.db.save(sampleChart(name: 'Suresh Patidar')..phone = '+91 94250 12345');
    await _tap(t, find.byKey(const ValueKey('homeSearchButton')));
    await t.enterText(find.byKey(const ValueKey('homeSearch')), '9425');
    await t.pumpAndSettle();
    expect(find.text('Suresh Patidar'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('homeSearch')), 'Meera Joshi');
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('searchNewChart')));
    expect(find.text('New chart'), findsWidgets); // the form
    expect(find.byKey(const ValueKey('homeSearch')), findsNothing); // the search closed behind it
    expect(find.widgetWithText(TextField, 'Meera Joshi'), findsOneWidget); // the name typed fills the form
    await _done(t);
  });

  testWidgets('More on a phone: grouped icon tiles, no ▾ card switcher', (t) async {
    for (final lang in ['hi', 'en']) {
      await _app(t, size: shotSize, lang: lang);
      await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
      await _tap(t, find.text('Ramesh Kumar'));
      expect(find.text('▾ '), findsNothing); // no card switcher
      await _tap(t, find.text(lang == 'hi' ? 'अधिक' : 'More'));
      expect(find.byKey(const ValueKey('moreGrid')), findsOneWidget);
      for (final k in ['readings', 'yogas', 'kp', 'horary', 'match', 'panchang', 'report']) {
        await t.scrollUntilVisible(find.byKey(ValueKey('tile_$k')), 200, scrollable: find.byType(Scrollable).last);
      }
      await t.drag(find.byKey(const ValueKey('moreGrid')), const Offset(0, 3000));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await _shot(t, 'more_$lang');
      await _tap(t, find.byKey(const ValueKey('tile_yogas')));
      expect(find.byType(NavigationBar), findsNothing); // the view's own page
      await _back(t);
      expect(find.byKey(const ValueKey('moreGrid')), findsOneWidget);
      await _done(t);
    }
  });

  testWidgets('standalone horary from a client\'s chart: Back returns to the client', (t) async {
    final ws = await _app(t);
    await t.scrollUntilVisible(find.text('Ramesh Kumar'), 200);
    await _tap(t, find.text('Ramesh Kumar'));
    await _tap(t, find.text('More'));
    await _tap(t, find.byKey(const ValueKey('tile_horary')));
    expect(ws.current!.rec.kind, 'now');
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    await _back(t);
    expect(ws.current!.rec.name, 'Ramesh Kumar');
    expect(find.byType(NavigationBar), findsOneWidget);
    await _done(t);
  });

  test('the strip says when a limb ends after today', () {
    final l = lookupL(const Locale('hi'));
    rs.Moment at(int y, int m, int d, int h, int mi) =>
        rs.Moment(jd: 0, local: DateTime.utc(y, m, d, h, mi).millisecondsSinceEpoch ~/ 1000);
    expect(limbEnd(l, at(2026, 12, 10, 14, 22), '2026-12-10'), '14:22');
    expect(limbEnd(l, at(2026, 12, 11, 11, 23), '2026-12-10'), 'कल 11:23');
    expect(limbEnd(l, at(2026, 12, 12, 1, 5), '2026-12-10'), '12-12-2026 01:05');
    expect(limbEnd(lookupL(const Locale('en')), at(2027, 1, 1, 6, 0), '2026-12-31'), 'tomorrow 06:00');
  });

  void intake(WidgetTester t, Map<String, String> first) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('phalit/intake'),
        (c) async => c.method == 'initial' ? first : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('phalit/intake'), null));
  }

  testWidgets('a message shared to the app opens a new chart filled from it', (t) async {
    intake(t, {'kind': 'share', 'value': 'Anita Rao\n15/08/85\nसुबह 6:30\nPune'});
    await _app(t);
    expect(find.text('New chart'), findsWidgets);
    expect(find.widgetWithText(TextField, 'Anita Rao'), findsOneWidget);
    expect(find.widgetWithText(TextField, '15-08-1985'), findsOneWidget);
    expect(find.widgetWithText(TextField, '06:30'), findsOneWidget);
    await _shot(t, 'share_prefill');
    await _done(t);
  });

  testWidgets('launcher shortcuts: New chart opens the form, KP horary its page', (t) async {
    intake(t, {'kind': 'shortcut', 'value': 'new'});
    await _app(t);
    expect(find.widgetWithText(TextField, 'Anita Rao'), findsNothing);
    expect(find.text('New chart'), findsWidgets);
    expect(find.byKey(const ValueKey('todayStrip')).hitTestable(), findsNothing); // the form is over home
    await _done(t);
    intake(t, {'kind': 'shortcut', 'value': 'horary'});
    await _app(t);
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);
    await _done(t);
  });

  testWidgets('the new-chart form offers birth details on the clipboard as a chip', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async =>
        c.method == 'Clipboard.getData' ? {'text': 'Kiran Patel, 2/1/1990, शाम 7:10, Pune'} : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final ws = await _app(t);
    ws.newChart();
    await settleAll(t);
    expect(find.byKey(const ValueKey('clipFill')), findsOneWidget);
    await _shot(t, 'clipboard_chip');
    await _tap(t, find.byKey(const ValueKey('clipFill')));
    expect(find.widgetWithText(TextField, 'Kiran Patel'), findsOneWidget);
    expect(find.widgetWithText(TextField, '19:10'), findsOneWidget);
    expect(find.byKey(const ValueKey('clipFill')), findsNothing);
    await _done(t);
  });
}
