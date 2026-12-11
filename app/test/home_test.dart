// The phone home (the start page) and quick intake: every start lands on home, not a chart; the one-line today card,
// the two big actions and three small ones, the charts viewed last (no dasha: a pro detail), everything that left home
// still in reach, search in the app bar, the empty state, large text and dark mode at 360 dp, the nav-bar inset, Back
// from a chart, the launcher shortcuts and a shared message.
// SHOTS=<dir> also writes screenshots there (home in Hindi and English, empty and with 6 clients, light and dark,
// normal and very large text, 360×740).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/clients/client_actions.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:app/views/explain/explain_view.dart' show ExplainView;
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
    bool opened = false, AppTheme theme = AppTheme.light, double zoom = 1, Place? home = pune, AppMode? mode}) async {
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
  if (mode != null) s.mode = mode;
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

  testWidgets('a cold start lands on home, the last chart open behind it; today in a line, two big actions, three '
      'small ones, the charts viewed last', (t) async {
    final ws = await _app(t, clients: _six, opened: true);
    expect(_onHome(), isTrue);
    expect(find.byType(NavigationBar), findsNothing);
    expect(ws.current!.rec.kind, 'natal'); // still open: the chart switcher has it
    // the app's name, search and Settings in the bar
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Phalit')), findsOneWidget);
    expect(find.byKey(const ValueKey('homeSearchButton')), findsOneWidget);
    expect(find.byKey(const ValueKey('homeSettings')), findsOneWidget);
    // today: one friendly line, not a table
    expect(find.textContaining(RegExp(r'^Today: .+ Nakshatra · Rahu\skalam \d\d:\d\d\u2060–\u2060\d\d:\d\d'), findRichText: true),
        findsOneWidget);
    expect(find.text('Tithi  '), findsNothing);
    expect(find.textContaining('Sunrise'), findsNothing);
    expect(find.text('Make a new chart'), findsOneWidget);
    expect(find.text('From birth date, time and place'), findsOneWidget);
    expect(find.text('My charts'), findsOneWidget);
    expect(find.text('6'), findsOneWidget); // how many are saved
    // three small actions, no feature grid
    for (final k in ['match', 'panchang', 'horary']) {
      expect(find.byKey(ValueKey('tile_$k')), findsOneWidget, reason: k);
    }
    for (final k in ['clients', 'now', 'dasha', 'transit', 'kp', 'report', 'import', 'backup', 'settings']) {
      expect(find.byKey(ValueKey('tile_$k')), findsNothing, reason: k);
    }
    // three charts viewed last, in neutral words; name, birth date and place; the running dasha only in ज्योतिषी mode
    expect(find.text('Recently viewed'), findsOneWidget);
    expect(find.textContaining('client'), findsNothing);
    await t.scrollUntilVisible(find.byKey(const ValueKey('homeSeeAll')), 200);
    await t.pumpAndSettle();
    expect(find.byType(ClientAvatar), findsNWidgets(3));
    expect(find.textContaining(RegExp(r'^12-03-1984 · Pune')), findsNWidgets(3));
    // unset = ज्योतिषी; the planets by name, not as two-letter codes
    expect(find.textContaining(RegExp(r'^[A-Z][a-z]+–[A-Z][a-z]+ · to \d\d-\d\d-\d{4}$')), findsNWidgets(3));
    ws.widget.settings.mode = AppMode.basic;
    await t.pumpAndSettle();
    expect(find.textContaining(RegExp(r' · to \d\d-\d\d-\d{4}$')), findsNothing);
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
    expect(find.byKey(const ValueKey('homeMyCharts')), findsOneWidget);
    await _done(t);
  });

  // the old home's 12 tiles: each still in reach, from the big and small actions, the ⋮ menu, Settings or a chart
  testWidgets('everything that left home is still in reach; Back comes home', (t) async {
    final ws = await _app(t, opened: true);
    Future<void> menu(String item) async {
      await _tap(t, find.byKey(const ValueKey('overflowMenu')));
      await _tap(t, find.text(item));
    }

    // all charts (was ग्राहक): the My charts card
    await _tap(t, find.byKey(const ValueKey('homeMyCharts')));
    expect(find.byType(ChartDatabase), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    // the Now chart (was अभी): ⋮
    await menu('Chart for this moment');
    expect(ws.current!.rec.kind, 'now');
    expect(find.byType(NavigationBar), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    await _tap(t, find.byKey(const ValueKey('tile_horary')));
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    // the panchang: its small action, and the today line
    for (final k in ['tile_panchang', 'todayStrip']) {
      await _tap(t, find.byKey(ValueKey(k)));
      expect(find.byType(PanchangView), findsOneWidget, reason: k);
      await _back(t);
      expect(_onHome(), isTrue);
    }

    await _tap(t, find.byKey(const ValueKey('tile_match')));
    expect(find.text('Matching: pick the groom or the bride'), findsOneWidget);
    await _tap(t, find.text('Ramesh Kumar').last);
    expect(find.byType(MatchPane), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);

    // dasha, transit, KP and the report: inside a chart (its tabs, More and the bar's Report)
    await _tap(t, find.text('Ramesh Kumar'));
    await _tap(t, find.text('Dasha'));
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    await _tap(t, find.text('Transit'));
    expect(find.byType(TransitView), findsOneWidget);
    await _tap(t, find.text('More'));
    await _tap(t, find.byKey(const ValueKey('tile_kp')));
    expect(find.byType(KpView), findsOneWidget);
    await _back(t);
    await _tap(t, find.byKey(const ValueKey('reportAction')));
    expect(find.byType(ReportBuilder), findsOneWidget);
    await _back(t);
    for (var i = 0; i < 3 && !_onHome(); i++) {
      await _back(t);
    }
    expect(_onHome(), isTrue);

    // import and backups: ⋮ (import starts with the system file picker: no plugin in tests, still home)
    await menu('Import charts');
    expect(_onHome(), isTrue);
    await _tap(t, find.byKey(const ValueKey('overflowMenu')));
    for (final item in ['Back up now', 'Restore from backup…', 'Change city…', 'Display…']) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
    await _back(t);

    await _tap(t, find.byKey(const ValueKey('homeSettings')));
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

  testWidgets('a new user: a warm welcome with one big button, restore as a small link, no list', (t) async {
    await _app(t, clients: const []);
    expect(find.byKey(const ValueKey('homeWelcome')), findsOneWidget);
    expect(find.text('Welcome to Phalit'), findsOneWidget);
    expect(find.byKey(const ValueKey('homeNewChart')), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Make your first chart'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Restore from backup'), findsOneWidget);
    expect(find.byKey(const ValueKey('homeMyCharts')), findsNothing); // nothing to see yet
    expect(find.text('Recently viewed'), findsNothing);
    await _tap(t, find.byKey(const ValueKey('homeNewChart')));
    expect(find.text('New chart'), findsWidgets); // the form
    await _done(t);
  });

  for (final lang in ['hi', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('360×640 very large text, $lang, ${dark ? 'dark' : 'light'}: the big actions stack, nothing overflows',
          (t) async {
        await _app(t, size: small, lang: lang, clients: _six, theme: dark ? AppTheme.dark : AppTheme.light, zoom: 1.5);
        expect(t.takeException(), isNull);
        // too wide for two side by side at this size: one under the other, full width
        final mine = t.getRect(find.byKey(const ValueKey('homeMyCharts')));
        expect(mine.top, greaterThan(t.getRect(find.byKey(const ValueKey('homeNewChart'))).bottom));
        expect(mine.width, greaterThan(small.width * 0.8));
        await t.scrollUntilVisible(find.byKey(const ValueKey('homeSeeAll')), 300);
        await t.drag(find.byType(ListView).first, const Offset(0, -3000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await _done(t);
        await _app(t, size: small, lang: lang, clients: const [], home: null,
            theme: dark ? AppTheme.dark : AppTheme.light, zoom: 1.5);
        await t.drag(find.byType(ListView).first, const Offset(0, -3000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  // the first screen of a 360×740 phone: what to do is above the fold, at normal and at the largest text
  for (final zoom in [1.0, 1.5]) {
    testWidgets('360×740 at ${zoom == 1 ? 'normal' : 'very large'} text: the main action on the first screen', (t) async {
      await _app(t, size: shotSize, lang: 'hi', clients: _six, opened: true, zoom: zoom);
      final today = t.getRect(find.byKey(const ValueKey('todayStrip')));
      final newChart = t.getRect(find.byKey(const ValueKey('homeNewChart')));
      expect(today.bottom, lessThanOrEqualTo(newChart.top));
      expect(newChart.bottom, lessThan(shotSize.height));
      if (zoom == 1) {
        // the two side by side, the small actions and the first chart viewed last all in view
        expect(t.getRect(find.byKey(const ValueKey('homeMyCharts'))).top, newChart.top);
        expect(t.getRect(find.byKey(const ValueKey('tile_horary'))).bottom, lessThan(shotSize.height));
        expect(t.getRect(find.byType(ClientAvatar).first).bottom, lessThan(shotSize.height));
      }
      expect(find.text('हाल में देखी गई कुंडलियाँ'), findsOneWidget);
      expect(find.text('हाल के ग्राहक'), findsNothing);
      expect(find.text('नई कुंडली बनाएँ'), findsOneWidget);
      expect(find.text('मेरी कुंडलियाँ'), findsOneWidget);
      expect(find.text('कुंडली मिलान'), findsOneWidget);
      expect(find.text('आज का पंचांग'), findsOneWidget);
      expect(find.text('प्रश्न पूछें'), findsOneWidget);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text('फलित')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // the 3-button navigation bar draws over the page's foot: the last row stops above it
  testWidgets('the last row clears the navigation bar', (t) async {
    await _app(t, size: shotSize, clients: _six, opened: true);
    t.view.padding = const FakeViewPadding(bottom: 48);
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).first, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(ClientAvatar).last).bottom, lessThan(shotSize.height - 48));
    await _done(t);
  });

  // the card never guesses the place from the last saved chart
  testWidgets('no home place: the card asks for the city (no panchang); choosing one shows the panchang there',
      (t) async {
    final ws = await _app(t, lang: 'hi', clients: _six, opened: true, home: null);
    expect(find.byKey(const ValueKey('todayPrompt')), findsOneWidget);
    expect(find.byKey(const ValueKey('todayStrip')), findsNothing);
    expect(find.text('आज का पंचांग देखने के लिए अपना शहर चुनें'), findsOneWidget);
    expect(find.textContaining(RegExp(r'राहु\sकाल'), findRichText: true), findsNothing);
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
    expect(find.textContaining('पुणे · '), findsOneWidget);
    expect(find.textContaining(RegExp(r'राहु\sकाल'), findRichText: true), findsOneWidget);
    await _done(t);
  });

  testWidgets('no home place: Now and the panchang ask for the city first; a horary over a client uses its place',
      (t) async {
    final ws = await _app(t, clients: const ['Ramesh Kumar'], opened: true, home: null);
    await _tap(t, find.byKey(const ValueKey('overflowMenu')));
    await _tap(t, find.text('Chart for this moment'));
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
    await _tap(t, find.byKey(const ValueKey('tile_match')));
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

  testWidgets('सामान्य: the KP shortcut opens home and says where KP is', (t) async {
    intake(t, {'kind': 'shortcut', 'value': 'horary'});
    await _app(t, mode: AppMode.basic);
    expect(find.text('Horary number (1-249)'), findsNothing);
    expect(_onHome(), isTrue);
    expect(find.text('KP questions are in Astrologer mode'), findsOneWidget);
    await _done(t);
  });

  testWidgets('सामान्य: Back from समझें, where a kundli opens, goes home; no समझें on the Now chart', (t) async {
    final ws = await _app(t, mode: AppMode.basic);
    await _tap(t, find.text('Ramesh Kumar').first);
    expect(find.byType(ExplainView), findsOneWidget);
    await _back(t);
    expect(_onHome(), isTrue);
    await _tap(t, find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)));
    await _tap(t, find.text('Chart for this moment'));
    expect(ws.current!.rec.kind, 'now');
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Explain')), findsNothing);
    await _shot(t, 'rf_now_basic_bar');
    await _done(t);
  });

  for (final lang in ['hi', 'en']) {
    testWidgets('ज्योतिषी home rows, $lang: the dasha by planet names at 360 dp with large text', (t) async {
      await _app(t, size: small, lang: lang, zoom: 1.5, clients: _six, opened: true);
      await t.scrollUntilVisible(find.byKey(const ValueKey('homeSeeAll')), 200);
      await t.pumpAndSettle();
      final tag = lang == 'hi' ? RegExp(r'^\S+–\S+ · \d\d-\d\d-\d{4} तक$') : RegExp(r'^[A-Z][a-z]+–[A-Z][a-z]+ · to \d\d-\d\d-\d{4}$');
      expect(find.textContaining(tag), findsWidgets);
      expect(t.takeException(), isNull);
      await _shot(t, 'rf_home_dasha_$lang');
      await _done(t);
    });
  }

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
