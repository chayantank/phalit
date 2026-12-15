// User journeys through the whole app (KundliApp) with the real engine, so a change cannot silently break the basics:
// first run → mode → a new chart → home → its chart, dasha, explain and panchang pages; edit, trash and Undo; the
// client page and the ज्योतिषी-only client actions; matching two charts; a PDF report with and without the Explain
// page; a backup restored identical; switching mode and language keeps the data; phone and desktop build cleanly.
// Values, not pixels. Invented people at real places. Needs rust/target/release/librust_lib_app.dylib.
import 'dart:convert';
import 'dart:io';

import 'package:app/clients/client_page.dart' show ClientPage;
import 'package:app/data/backup.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/hosted.dart' show MatchPane;
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/api/kundli.dart' show initEphemeris;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/charts/chart_data.dart' show ChartStyle;
import 'package:app/theme/theme.dart';
import 'package:app/views/explain/explain_view.dart' show ExplainView;
import 'package:app/views/time/panchang_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

const _phone = Size(412, 915), _small = Size(360, 740), _desktop = Size(1440, 900);

late _Recording _engine;

/// The real engine; keeps the report builder's last preview and its spec.
class _Recording extends Engine {
  ReportSpec? spec;
  ReportPreview? preview;
  @override
  Future<ReportPreview> renderReportPreview(ReportSpec spec, {double ppi = 110}) async {
    final p = await super.renderReportPreview(spec, ppi: ppi);
    this.spec = spec;
    preview = p;
    return p;
  }
}

/// The real engine and atlas (a copy of the shipped atlas: never touch the asset).
Future<_Recording> _realEngine() async {
  await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
  final tmp = Directory.systemTemp.createTempSync('journeys');
  initEphemeris(dir: tmp.path);
  final db = File('${tmp.path}/places.sqlite');
  File('assets/atlas/places_ship.sqlite').copySync(db.path);
  atlas.atlasOpen(path: db.path);
  return _Recording()..atlasReady = true;
}

/// An invented person at a real place (IST).
ChartRecord _person(String name, String sex, DateTime local, String place, double lat, double lon) => ChartRecord(
  name: name,
  sex: sex,
  birthLocal: local.toIso8601String().substring(0, 19),
  placeName: place,
  lat: lat,
  lon: lon,
  country: 'IN',
  tzZone: 'Asia/Kolkata',
  tzChoice: {'label': 'Asia/Kolkata (IST)', 'source_rule': 'iana:Asia/Kolkata', 'offset': 19800},
  utcOffsetS: 19800,
  jdUt: jdFromUtc(DateTime.utc(local.year, local.month, local.day, local.hour, local.minute)
      .subtract(const Duration(seconds: 19800))),
  profileId: 'parashari_lahiri',
);

ChartRecord _groom() => _person('Arjun Sampleson', 'm', DateTime(1988, 4, 3, 7, 20), 'Nagpur, Maharashtra, IN', 21.1458, 79.0882);
ChartRecord _bride() => _person('Meera Testwali', 'f', DateTime(1991, 11, 17, 19, 5), 'Surat, Gujarat, IN', 21.1702, 72.8311);

/// The app on a phone (Android) or a desktop (Windows) over [db]; the first-run wizard when [wizard].
Future<(AppSettings, WorkspaceState?)> _boot(WidgetTester t, ChartDb db,
    {Size size = _phone, bool desktop = false, bool wizard = false, AppMode? mode, String? lang}) async {
  debugDefaultTargetPlatformOverride = desktop ? TargetPlatform.windows : TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final s = AppSettings(db);
  if (mode != null) s.mode = mode;
  if (lang != null) s.language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: _engine, dbPath: ':memory:', wizard: wizard));
  await _ready(t);
  final ws = find.byType(Workspace, skipOffstage: false);
  return (s, ws.evaluate().isEmpty ? null : t.state<WorkspaceState>(ws));
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

/// The engine calls, including the futures not run through Slow (matching, the home card): until nothing spins.
Future<void> _ready(WidgetTester t) async {
  await settleAll(t);
  for (var i = 0; i < 400 && find.byType(ProgressIndicator).evaluate().isNotEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 16));
  }
  await settleAll(t);
}

/// The match: a plain future with its own "Computing" line.
Future<void> _match(WidgetTester t) async {
  for (var i = 0; i < 400 && find.byKey(const ValueKey('matchHero')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 16));
  }
  await _ready(t);
}

/// The report builder's next preview (after its 300 ms pause), rendered by the real engine.
Future<ReportPreview> _rendered(WidgetTester t) async {
  _engine.preview = null;
  for (var i = 0; i < 600 && _engine.preview == null; i++) {
    await t.pump(const Duration(milliseconds: 100));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
  }
  await t.pump();
  return _engine.preview!;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await _ready(t);
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await _ready(t);
}

L _l(WidgetTester t) => L.of(t.element(find.byType(Scaffold).first));

/// The phone form's text field under [label].
Finder _field(String label) => find
    .descendant(
      of: find.ancestor(of: find.text(label).first, matching: find.byType(Column)).first,
      matching: find.byType(EditableText),
    )
    .first;

/// A chart typed into the phone form and saved; the atlas's top hit for [place].
Future<void> _enterChart(WidgetTester t, {required String name, required String date, required String time,
    String place = 'Nashik', bool female = true}) async {
  final l = _l(t);
  await t.enterText(_field(l.name), name);
  await t.tap(find.text(female ? l.female : l.male));
  await t.enterText(_field(l.date), date);
  await t.enterText(_field(l.localTime), time);
  await t.enterText(_field(l.place), place);
  await t.pump();
  await t.testTextInput.receiveAction(TextInputAction.done); // Enter picks the top hit
  await t.pumpAndSettle();
  await _tap(t, find.byKey(const ValueKey('entrySave')));
}

bool _onHome() =>
    find.byKey(const ValueKey('todayStrip')).evaluate().isNotEmpty ||
    find.byKey(const ValueKey('todayPrompt')).evaluate().isNotEmpty;

/// Every row of every table a backup carries, in a fixed order.
Map<String, List<Map<String, Object?>>> _tables(ChartDb db) => {
  for (final table in ['charts', 'tags', 'chart_tags', 'events', 'horary', 'report_log', 'matches', 'profiles',
      'report_presets', 'layouts', 'settings'])
    table: [for (final r in db.db.select('SELECT * FROM $table ORDER BY 1, 2')) Map.of(r)],
};

/// An invented practice: four charts (one in the trash), tags, folders, notes, pins, contacts, a report sent, and
/// settings changed from their defaults.
ChartDb _practice() {
  final db = ChartDb.memory();
  final kiran = _person('Kiran Testwala', 'f', DateTime(1990, 9, 21, 14, 25), 'Nashik, Maharashtra, IN', 19.99727, 73.79096)
    ..phone = '+919800000002'
    ..email = 'kiran@example.invalid'
    ..folder = 'परिवार'
    ..notes = 'दूसरी बार आईं'
    ..tags = ['vip', 'मिलान'];
  final gone = _person('Old Sample', 'm', DateTime(1970, 1, 2, 3, 4), 'Nagpur, Maharashtra, IN', 21.1458, 79.0882);
  db
    ..save(kiran)
    ..save(_groom()..tags = ['मिलान'])
    ..save(_bride()..folder = 'परिवार')
    ..save(gone)
    ..trash(gone.id)
    ..setPinned(kiran.id, true)
    ..logReport(ReportSent(chartId: kiran.id, model: 'brief', fileName: 'kiran.pdf', via: 'whatsapp',
        options: {'lang': 'hi'}));
  AppSettings(db)
    ..mode = AppMode.basic
    ..language = 'hi'
    ..theme = AppTheme.dark
    ..zoom = 1.3
    ..chartStyle = ChartStyle.south
    ..profileId = 'kp'
    ..onboarded = true
    ..practiceName = 'Sample Practice'
    ..practicePhone = '+919800000003';
  return db;
}

void main() {
  setUpAll(() async => _engine = await _realEngine());

  // Kiran Testwala, 21-09-1990 14:25 IST, Nashik: lagna Sagittarius 23°44′, Moon Libra 1°34′ (Chitra 3), Sun Virgo
  // 4°23′; Vimshottari mahadashas Mars 26-05-1986, Rahu 1993, Jupiter 2011 to 26-05-2027, then Saturn.
  for (final mode in AppMode.values) {
    for (final lang in ['hi', 'en']) {
      testWidgets('${mode.name} $lang: first run → new chart → home → chart, explain, dasha, panchang', (t) async {
        final (s, _) = await _boot(t, ChartDb.memory(), wizard: true);
        // the wizard: language, then आप कौन हैं, then Next to the end
        await _tap(t, find.text(lang == 'hi' ? 'हिन्दी' : 'English'));
        await _tap(t, find.byKey(const ValueKey('wizardNext')));
        await _tap(t, find.byKey(ValueKey('mode_${mode.name}')));
        while (find.byKey(const ValueKey('wizardNext')).evaluate().isNotEmpty) {
          await _tap(t, find.byKey(const ValueKey('wizardNext')));
        }
        expect((s.onboarded, s.mode, s.language), (true, mode, lang));
        final ws = t.state<WorkspaceState>(find.byType(Workspace, skipOffstage: false));
        final l = _l(t);
        expect(find.byKey(const ValueKey('homeWelcome')), findsOneWidget);
        expect(find.byKey(const ValueKey('tile_horary')), mode == AppMode.pro ? findsOneWidget : findsNothing);

        await _tap(t, find.byKey(const ValueKey('homeNewChart')).first);
        await _enterChart(t, name: 'Kiran Testwala', date: '21-09-1990', time: '14:25');
        final saved = ws.db.list().single;
        expect((saved.name, saved.sex, saved.birthLocal, saved.utcOffsetS, saved.placeName),
            ('Kiran Testwala', 'f', '1990-09-21T14:25:00', 19800, 'Nashik, Maharashtra, IN'));
        expect(ws.current!.rec.id, saved.id); // it opens at once

        // home lists it; a tap opens it again
        await _back(t);
        expect(_onHome(), isTrue);
        expect(find.byKey(const ValueKey('homeWelcome')), findsNothing);
        expect(find.textContaining(lang == 'hi' ? '21-09-1990 · नाशीक' : '21-09-1990 · Nashik'), findsOneWidget);
        // the running dasha on the row only in ज्योतिषी
        expect(find.textContaining(RegExp(lang == 'hi' ? r' तक$' : r' · to \d\d-\d\d-\d{4}$')),
            mode == AppMode.pro ? findsOneWidget : findsNothing);
        await _tap(t, find.text('Kiran Testwala'));
        expect(ws.current!.rec.id, saved.id);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationDestination), findsNWidgets(mode == AppMode.pro ? 5 : 3));

        // the chart: lagna and Moon in the header; degrees only in ज्योतिषी
        await _tap(t, find.text(l.chart).last);
        final sg = lang == 'hi' ? 'धनु' : 'Sagittarius';
        if (mode == AppMode.pro) {
          expect(find.text(lang == 'hi' ? 'लग्न धनु 23°44′ · ' : 'Ascendant Sg 23°44′ · '), findsOneWidget);
          expect(find.text(lang == 'hi' ? 'चं तुला 1°34′' : 'Mo Li 1°34′'), findsOneWidget);
          expect(find.text(lang == 'hi' ? 'सू कन्या 4°23′' : 'Su Vi 4°23′'), findsOneWidget);
        } else {
          expect(find.text(lang == 'hi' ? 'लग्न धनु · ' : 'Ascendant Sagittarius · '), findsOneWidget);
          expect(find.text(lang == 'hi' ? 'चंद्र तुला (चित्रा 3) · ' : 'Moon Libra (Chitra 3) · '), findsOneWidget);
          expect(find.textContaining('°'), findsNothing);
        }
        expect(find.text(lang == 'hi' ? 'महादशा' : 'Mahadasha'), findsOneWidget); // the running dasha card

        // कुंडली समझें: the lagna and the Moon sign from the same chart
        await _tap(t, find.text(l.undTab).last);
        expect(find.byType(ExplainView), findsOneWidget);
        expect(find.textContaining(RegExp('^(लग्न|Lagna) +$sg\$')), findsOneWidget);
        expect(find.textContaining(RegExp('^(चंद्र राशि|Moon sign) +${lang == 'hi' ? 'तुला' : 'Libra'}\$')), findsOneWidget);

        // the dasha: every mahadasha from birth (ज्योतिषी has the tab; सामान्य the running card only)
        if (mode == AppMode.pro) {
          await _tap(t, find.text(l.dasha).last);
          await _tap(t, find.text(l.v102vAllMahas));
          for (final d in ['26-05-1986', '26-05-1993', '26-05-2011', '26-05-2027', '26-05-2046']) {
            expect(find.text(d), findsWidgets, reason: d);
          }
          await _back(t);
        }

        // the panchang at the chart's place, today
        await _tap(t, find.text(l.more).last);
        await _tap(t, find.byKey(const ValueKey('tile_panchang')));
        expect(find.byType(PanchangView), findsOneWidget);
        expect(find.textContaining(lang == 'hi' ? 'नाशीक · ' : 'Nashik · '), findsWidgets);
        for (final k in [l.timeTithi, l.nakshatra, l.yoga]) {
          expect(find.text(k), findsWidgets, reason: k);
        }
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  // the client sheet from a home row: its actions per mode, the client page, edit (the chart follows), trash and Undo
  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: client sheet, client page, edit, trash and Undo from home', (t) async {
      final c = _person('Kiran Testwala', 'f', DateTime(1990, 9, 21, 14, 25), 'Nashik, Maharashtra, IN', 19.99727, 73.79096)
        ..phone = '+919800000002'
        ..email = 'kiran@example.invalid';
      final db = ChartDb.memory()..save(c);
      db.markOpened(c.id);
      final (_, ws) = await _boot(t, db, mode: mode, lang: 'en');
      final l = _l(t);
      Future<void> sheet() async {
        await t.scrollUntilVisible(find.text('Kiran Testwala'), 200);
        await t.longPress(find.text('Kiran Testwala'));
        await t.pumpAndSettle();
      }

      await sheet();
      for (final a in ['call', 'whatsapp', 'email', 'report']) {
        expect(find.byKey(ValueKey('clientAction $a')), mode == AppMode.pro ? findsOneWidget : findsNothing,
            reason: a);
      }
      for (final a in ['page', 'edit', 'trash']) {
        expect(find.byKey(ValueKey('clientAction $a')), findsOneWidget, reason: a);
      }
      // the client page, in both modes
      await _tap(t, find.byKey(const ValueKey('clientAction page')));
      expect(find.byType(ClientPage), findsOneWidget);
      expect(find.text('Kiran Testwala'), findsWidgets);
      for (final k in ['clientWhatsApp', 'clientPhone', 'clientReport']) {
        expect(find.byKey(ValueKey(k)), mode == AppMode.pro ? findsOneWidget : findsNothing, reason: k);
      }
      expect(find.byKey(const ValueKey('clientOpen')), findsOneWidget);
      await _back(t);
      expect(_onHome(), isTrue);

      // edit: a later birth time is saved and the chart computed from it
      await sheet();
      await _tap(t, find.byKey(const ValueKey('clientAction edit')));
      await t.enterText(_field(l.localTime), '09:00');
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const ValueKey('entrySave')));
      expect(db.get(c.id)!.birthLocal, '1990-09-21T09:00:00');
      expect(db.get(c.id)!.jdUt, closeTo(c.jdUt - (5 * 60 + 25) / 1440, 1e-6));
      expect((db.get(c.id)!.phone, db.get(c.id)!.email), ('+919800000002', 'kiran@example.invalid'));
      await _tap(t, find.text('Kiran Testwala'));
      expect(ws!.current!.rec.birthLocal, '1990-09-21T09:00:00');
      await _tap(t, find.text(l.chart).last); // सामान्य opens a chart on समझें
      expect(find.textContaining('09:00 IST'), findsOneWidget);
      expect(find.textContaining(mode == AppMode.pro ? 'Ascendant Li ' : 'Ascendant Libra'), findsWidgets); // was Sagittarius
      await _back(t);

      // trash: gone from home and the list, kept in the file; Undo brings it back as it was
      final before = db.get(c.id)!.toJson();
      await sheet();
      await _tap(t, find.byKey(const ValueKey('clientAction trash')));
      expect(db.list(), isEmpty);
      expect(find.text(l.uxcTrashed(1)), findsOneWidget);
      expect(find.text('Kiran Testwala'), findsNothing);
      await _tap(t, find.text(l.flowUndo));
      expect(db.list().single.toJson(), before);
      await t.scrollUntilVisible(find.text('Kiran Testwala'), 200);
      expect(find.text('Kiran Testwala'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // Arjun (Moon Virgo, Chitra) and Meera (Moon Pisces, Uttara Bhadrapada): Bhakoot 7/7, Nadi 0/8 (both Madhya), Gana
  // dosha (Rakshasa / Manushya), neither Manglik: 12 of 36.
  for (final (mode, lang) in [(AppMode.basic, 'en'), (AppMode.pro, 'hi')]) {
    testWidgets('${mode.name} $lang: matching two saved charts from home', (t) async {
      final db = ChartDb.memory()
        ..save(_groom())
        ..save(_bride());
      await _boot(t, db, mode: mode, lang: lang);
      await _tap(t, find.byKey(const ValueKey('tile_match')));
      await _tap(t, find.text('Arjun Sampleson').last);
      await _tap(t, find.text('Meera Testwali').last);
      await _match(t);
      expect(find.byType(MatchPane), findsOneWidget);
      expect(find.text('12 / 36'), findsOneWidget);
      expect(find.text('12/36'), findsOneWidget); // the total row
      for (final k in ['0/1', '2/2', '1.5/3', '0/4', '0.5/5', '1/6', '7/7', '0/8']) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      expect(find.text(lang == 'hi' ? 'मांगलिक: किसी में नहीं' : 'Manglik: neither has it'), findsOneWidget);
      expect(find.text(lang == 'hi' ? 'नाड़ी दोष: दोष बना है, निरस्त नहीं' : 'Nadi dosha: fault stands, not cancelled'),
          findsOneWidget);
      // the classical detail (sources, dashakoota) only in ज्योतिषी
      expect(find.textContaining(lang == 'hi' ? 'दशकूट' : 'Dashakoota'), mode == AppMode.pro ? findsWidgets : findsNothing);
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // the report builder from a chart (both modes keep it): a real PDF; the Explain page adds a page when ticked
  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: a PDF report from the chart; the Explain page toggles', (t) async {
      final db = ChartDb.memory()..save(_groom());
      final (_, ws) = await _boot(t, db, size: _desktop, desktop: true, mode: mode, lang: 'en');
      ws!.openChart(db.list().single);
      await _ready(t);
      ws.openReport();
      final off = await _rendered(t), spec = _engine.spec!;
      expect(find.byType(ReportBuilder), findsOneWidget);
      expect(spec.pages, isNot(contains('explain')));
      final n = pdfPageCount(off.pdf)!;
      expect(n, greaterThan(1));
      expect(off.pages.length, n);
      expect(ascii.decode(off.pdf.sublist(0, 5)), '%PDF-');

      final tick = find.widgetWithText(CheckboxListTile, 'Understand the kundli');
      await t.scrollUntilVisible(tick, 300,
          scrollable: find.ancestor(of: find.byType(CheckboxListTile).first, matching: find.byType(Scrollable)).first);
      await t.tap(tick);
      final on = await _rendered(t);
      expect(_engine.spec!.pages.last, 'explain');
      expect(pdfPageCount(on.pdf), greaterThan(n));
      // the file it saves or sends: the same spec, rendered whole
      final pdf = await t.runAsync(() => _engine.renderReport(_engine.spec!));
      expect(pdf!.length, greaterThan(10000));
      expect(pdfPageCount(pdf), pdfPageCount(on.pdf));

      await t.tap(tick);
      expect(pdfPageCount((await _rendered(t)).pdf), n);
      expect(_engine.spec!.pages, isNot(contains('explain')));
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // a backup restored by Replace, or merged into a fresh install, gives the same charts and settings; the app opens
  // on it in the backup's mode and language
  for (final merge in [false, true]) {
    testWidgets('backup → ${merge ? 'merge into a fresh install' : 'replace'}: every chart and setting identical',
        (t) async {
      final src = _practice();
      final tmp = Directory.systemTemp.createTempSync('journeys_backup');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final file = '${tmp.path}/${backupFileName(DateTime(2026, 12, 15))}';
      writeBackup(src, file);
      expect(inspectBackup(file).charts, 3); // the trashed one is carried, not counted

      final db = ChartDb.memory();
      if (!merge) {
        db.save(_person('Someone Else', 'm', DateTime(2000, 1, 1, 12), 'Surat, Gujarat, IN', 21.1702, 72.8311));
        AppSettings(db)..language = 'en'..mode = AppMode.pro;
      }
      final (n, _) = restoreBackup(db, file, Directory('${tmp.path}/safety'), merge: merge);
      expect(n, merge ? 4 : 3); // a merge also brings the trashed chart (into the trash)
      final want = _tables(src), got = _tables(db);
      for (final table in want.keys) {
        if (merge && table == 'settings') continue; // a merge keeps this install's settings (but takes the mode)
        expect(jsonEncode(got[table]), jsonEncode(want[table]), reason: table);
      }
      expect(AppSettings(db).mode, AppMode.basic);
      if (merge) {
        // and nothing else of the fresh install's settings changed
        expect(AppSettings(db).language, isNot('hi'));
      }

      final (s, ws) = await _boot(t, db);
      expect((s.mode, s.basic), (AppMode.basic, true));
      expect(ws!.db.list().map((c) => c.name).toSet(), {'Kiran Testwala', 'Arjun Sampleson', 'Meera Testwali'});
      final kiran = ws.db.list().firstWhere((c) => c.name == 'Kiran Testwala');
      expect((kiran.phone, kiran.folder, kiran.notes), ('+919800000002', 'परिवार', 'दूसरी बार आईं'));
      expect(kiran.tags.toSet(), {'vip', 'मिलान'});
      expect(ws.db.reportsFor(kiran.id).single.fileName, 'kiran.pdf');
      ws.openChart(kiran);
      await _ready(t);
      expect(find.textContaining(merge ? 'Ascendant Sagittarius' : 'लग्न धनु'), findsWidgets);
      expect(t.takeException(), isNull);
      await _done(t);
    });
  }

  // switching mode and language, on a phone and through the app's own menus, changes no chart or setting but those two
  testWidgets('switching mode and language keeps every chart; values follow the language', (t) async {
    final db = _practice();
    final before = _tables(db);
    final (s, ws) = await _boot(t, db);
    final kiran = db.list().firstWhere((c) => c.name == 'Kiran Testwala');
    ws!.openChart(kiran);
    await _ready(t);
    await _tap(t, find.text('कुंडली').last);
    expect(find.text('लग्न धनु · '), findsOneWidget);

    Future<void> menu(String item) async {
      await _tap(t, find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.more_vert)));
      await _tap(t, find.text(item));
    }

    await menu(lookupL(const Locale('hi')).modeSwitchTo(lookupL(const Locale('hi')).modePro));
    expect(s.mode, AppMode.pro);
    expect(find.text('लग्न धनु 23°44′ · '), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));

    // the language from the display sheet (⋮ → दिखावट), at once
    await menu('${lookupL(const Locale('hi')).pol1Display}…');
    await _tap(t, find.text('English'));
    await _back(t);
    expect(s.language, 'en');
    expect(find.text('Ascendant Sg 23°44′ · '), findsOneWidget);

    await menu(lookupL(const Locale('en')).modeSwitchTo(lookupL(const Locale('en')).modeBasic));
    expect(s.mode, AppMode.basic);
    expect(find.text('Ascendant Sagittarius · '), findsOneWidget);
    expect(ws.current!.rec.toJson(), kiran.toJson()..['opened'] = ws.current!.rec.opened);

    // only 'mode', 'language' and the session (open charts) moved
    final after = _tables(db);
    for (final table in before.keys) {
      if (table == 'charts' || table == 'settings') continue;
      expect(jsonEncode(after[table]), jsonEncode(before[table]), reason: table);
    }
    String charts(Map<String, List<Map<String, Object?>>> x) =>
        jsonEncode([for (final r in x['charts']!) {...r}..remove('opened')]);
    expect(charts(after), charts(before));
    Map<String, Object?> settings(Map<String, List<Map<String, Object?>>> x) =>
        {for (final r in x['settings']!) if (!['session', 'mode', 'language'].contains(r['key'])) r['key'] as String: r['value']};
    expect(settings(after), settings(before));
    expect(t.takeException(), isNull);
    await _done(t);
  });

  // every phone tab and every desktop layout builds with a real chart, without an overflow or any other error
  for (final mode in AppMode.values) {
    for (final lang in ['hi', 'en']) {
      testWidgets('${mode.name} $lang: phone tabs and desktop layouts build cleanly', (t) async {
        final db = _practice();
        for (final desktop in [false, true]) {
          final (_, ws) = await _boot(t, db, size: desktop ? _desktop : _small, desktop: desktop, mode: mode, lang: lang);
          expect(t.takeException(), isNull, reason: 'home');
          ws!.openChart(db.list().firstWhere((c) => c.name == 'Kiran Testwala'));
          await _ready(t);
          if (desktop) {
            final tabs = find.descendant(of: find.byType(TabBar).first, matching: find.byType(Tab));
            final n = tabs.evaluate().length;
            expect(n, mode == AppMode.pro ? greaterThan(3) : 3);
            for (var i = 0; i < n; i++) {
              await t.tap(tabs.at(i));
              await _ready(t);
              expect(t.takeException(), isNull, reason: 'desktop layout ${ws.preset}');
            }
          } else {
            final tabs = find.byType(NavigationDestination);
            expect(tabs, findsNWidgets(mode == AppMode.pro ? 5 : 3));
            for (var i = 0; i < (mode == AppMode.pro ? 5 : 3); i++) {
              await t.tap(tabs.at(i));
              await _ready(t);
              expect(t.takeException(), isNull, reason: 'phone tab $i');
            }
          }
          await _done(t);
        }
      });
    }
  }
}
