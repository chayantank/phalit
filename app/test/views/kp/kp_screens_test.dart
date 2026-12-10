// KP screens: cusp sub lords, the ayanamsa choice, the KP ephemeris and the horary log, against the real Rust core
// (`cargo build --release` in app/rust). Test chart as kp_view_test: 2000-01-01 12:00 UT, 13.0 N 77.58 E, cursor
// 2026-12-07 06:00 UT. Layout: 1280x800, 1920x1080, 360x800 (and 200 % text), English and Hindi, no overflow.
// KP_SHOTS=<dir> writes screenshots there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart' show DenseTable;
import 'package:app/views/kp/kp_cusps.dart';
import 'package:app/views/kp/kp_ephemeris.dart';
import 'package:app/views/kp/kp_panels.dart' show PlanetToken, utDate;
import 'package:app/views/time/time_common.dart' show jdOf;
import 'package:app/views/kp/kp_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../settle.dart';
import '../rules/host.dart';

const cursor = 2461381.75;

/// The clock the horary tab reads (the time of asking); the cursor's moment unless a test moves it.
var _now = DateTime.utc(2026, 12, 7, 6);
final _out = Platform.environment['KP_SHOTS'];

/// A horary chart at the test place (the shell builds it at the home place).
ChartRecord _horary(double jd) => ChartRecord(name: '', kind: 'horary', birthLocal: '2026-12-07T11:30:00',
    placeName: 'Testpur, IN', lat: 13.0, lon: 77.58, tzZone: 'Asia/Kolkata', utcOffsetS: 19800, jdUt: jd, profileId: 'kp');

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
  });

  Future<void> pump(WidgetTester t, int tab, {bool hindi = false, Size s = const Size(1366, 1800), double text = 1,
      ChartDb? db, Brightness b = Brightness.light, String client = 'client-1'}) async {
    size(t, s);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    debugDefaultTargetPlatformOverride = s.width < 600 ? TargetPlatform.android : null; // reset at each test's end
    await t.pumpWidget(host(
      KpView(key: UniqueKey(), jdUt: 2451545.0, lat: 13.0, lon: 77.58, cursorJd: cursor, initialTab: tab, db: db,
          clientId: db == null ? null : client, horaryRecord: db == null ? null : _horary, clock: () => _now),
      hindi: hindi,
      b: b,
    ));
    await settleAll(t);
  }

  String txt(Object c) => switch (c) {
        String s => s,
        Text(:final data?) => data,
        PlanetToken(:final id) => id,
        Container(:final child?) || SizedBox(:final child?) || Padding(:final child?) => txt(child),
        Wrap(:final children) => children.map(txt).where((s) => s.isNotEmpty).join(' '),
        _ => '',
      };
  List<String> row(WidgetTester t, int i, int r) => [for (final c in cells(t, i, r)) txt(c)];

  testWidgets('cusp sub lords: lords to the sub-sub, houses the sub lord signifies, the chain with sources', (t) async {
    await pump(t, 1);
    expect(find.byType(KpCuspSubLords), findsOneWidget);
    // cusp 1: Gemini 9°41'44", Ra / Ju / Ve; Jupiter signifies (engine); cusp 7: Saturn, as the marriage promise says
    expect(row(t, 0, 0).sublist(0, 6), ['1', 'Ge', '9°41′44″', 'rahu', 'jupiter', 'venus']);
    expect(row(t, 0, 6)[4], 'saturn');
    expect(row(t, 0, 6)[6], '5 8 9 11 12'); // = the promise panel's "signifies" for cusp 7's sub lord
    expect(find.text("Cusp 1: the sub lord's chain"), findsOneWidget);
    t.widget<DenseTable>(find.byType(DenseTable)).rows[6].onTap!(); // select cusp 7
    await settleAll(t);
    expect(find.text("Cusp 7: the sub lord's chain"), findsOneWidget);
    if (_out != null) await _shot(t, 'kp_cusp7_chain_en');
    expect(find.text('Saturn is in the star of'), findsOneWidget);
    expect(find.text('Through its star lord Venus'), findsOneWidget);
    expect(find.text('Saturn itself'), findsOneWidget);
    expect(find.textContaining('KSK, Reader III'), findsOneWidget);
    expect(find.textContaining('p. 182'), findsOneWidget);
    for (final w in ['4-step', 'CIL', 'Nadi']) {
      expect(find.textContaining(w), findsNothing, reason: 'no unsourced method names');
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('ayanamsa: KP New by default, KP Old and Lahiri on request; node locked to the profile', (t) async {
    await pump(t, 0);
    expect(find.textContaining(RegExp(r'^KP New 23°46′.* · Placidus · Node mean')), findsOneWidget);
    final kpNew = row(t, 0, 0)[2];
    expect(kpNew, '9°41′44″');
    await t.tap(find.byIcon(Icons.settings_outlined));
    await settleAll(t);
    await t.tap(find.textContaining('Ayanamsa 23°46′'));
    await settleAll(t);
    if (_out != null) await _shot(t, 'kp_ayanamsa_menu_en');
    await t.tap(find.text('KP Old').last);
    await settleAll(t);
    await t.tap(find.text('Close'));
    await settleAll(t);
    expect(find.textContaining(RegExp(r'^KP Old 23°45′')), findsOneWidget);
    expect(row(t, 0, 0)[2], isNot(kpNew)); // the cusps move by the ~16" between KP New and KP Old
  });

  testWidgets('KP ephemeris: lagna and Moon changes for the cursor day, sorted; planets and sub-subs on request', (t) async {
    await pump(t, 4);
    final table = t.widget<DenseTable>(find.descendant(of: find.byType(KpEphemeris), matching: find.byType(DenseTable)));
    final n = table.rows.length;
    expect(n, greaterThan(249)); // the lagna passes every sub in a day, the Moon some
    expect({for (final r in table.rows) txt(r.cells[1])}, {'lagna', 'moon'});
    await t.tap(find.text('Other planets'));
    await settleAll(t);
    final more = t.widget<DenseTable>(find.descendant(of: find.byType(KpEphemeris), matching: find.byType(DenseTable)));
    expect(more.rows.length, greaterThanOrEqualTo(n));
    await t.tap(find.text('Lagna'));
    await settleAll(t);
    final noLagna = t.widget<DenseTable>(find.descendant(of: find.byType(KpEphemeris), matching: find.byType(DenseTable)));
    expect(noLagna.rows.every((r) => txt(r.cells[1]) != 'lagna'), isTrue);
    expect(noLagna.rows.map((r) => txt(r.cells[0])).toList(), [...noLagna.rows.map((r) => txt(r.cells[0]))]..sort());
    await t.tap(find.byTooltip('Later'));
    await settleAll(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('horary: number, question, save into the log, reopen', (t) async {
    final db = ChartDb.memory();
    _now = DateTime.utc(2026, 12, 7, 6);
    addTearDown(() => _now = DateTime.utc(2026, 12, 7, 6));
    await pump(t, 3, db: db);
    expect(find.text('No horary questions saved for this chart yet.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Horary number (1-249)'), '100');
    await t.enterText(find.widgetWithText(TextField, 'Question'), 'Will the test job come?');
    await settleAll(t);
    // no event yet: no verdict, the form asks for one
    expect(find.text('Choose the event this question is about to see its verdict.'), findsOneWidget);
    expect(find.text('Verdict'), findsNothing);
    // the event picker: common events first, search narrows it
    await t.tap(find.byKey(const ValueKey('horaryEvent')));
    await settleAll(t);
    expect(find.text('Common questions'), findsOneWidget);
    expect(t.widget<Text>(find.descendant(of: find.byType(ListTile).first, matching: find.byType(Text))).data, 'Service');
    await t.enterText(find.widgetWithText(TextField, 'Search events'), 'serv');
    await settleAll(t);
    expect(find.descendant(of: find.byType(ListTile), matching: find.text('Marriage')), findsNothing);
    await t.tap(find.descendant(of: find.byType(ListTile), matching: find.text('Service')));
    await settleAll(t);
    expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('event service'))).selected, isTrue);
    expect(find.text('Promise: Service'), findsOneWidget); // judged for the question's event, not marriage
    _now = _now.add(const Duration(minutes: 4)); // asked, then saved four minutes later: the moment is the save's
    await t.tap(find.text('Save question'));
    await settleAll(t);
    final log = db.horaryFor('client-1');
    expect(log.single.jdUt, closeTo(cursor + 4 / 1440, 1e-6));
    expect(log.single.number, 100);
    expect((log.single.question, log.single.event), ('Will the test job come?', 'service'));
    expect(log.single.verdict, isNotNull);
    expect(db.get(log.single.chartId)!.kind, 'horary');
    expect(db.get(log.single.chartId)!.folder, 'Horary');
    expect(db.get(log.single.chartId)!.name, 'Horary 100: Will the test job come?');
    expect(find.textContaining('Saved question of'), findsOneWidget);
    final serviceVerdict = find.textContaining(RegExp(r'^Service: (yes|qualified|no|unknown)$'));
    expect(serviceVerdict, findsNWidgets(2)); // the answer by the question, and in the log: "Service: <its verdict>"
    // a question saved without an event asks for one in the log
    await t.tap(find.text('New question'));
    await settleAll(t);
    await t.enterText(find.widgetWithText(TextField, 'Horary number (1-249)'), '37');
    await t.enterText(find.widgetWithText(TextField, 'Question'), 'Test question two');
    await settleAll(t);
    await t.tap(find.text('Save question'));
    await settleAll(t);
    expect(db.horaryFor('client-1').length, 2);
    expect(find.text('Choose event'), findsNWidgets(2)); // the form's button and the log's row
    // choosing it for the saved question judges it and keeps it
    await t.tap(find.byKey(const ValueKey('horaryEvent')));
    await settleAll(t);
    await t.tap(find.descendant(of: find.byType(ListTile), matching: find.text('Marriage')));
    await settleAll(t);
    final two = db.horaryFor('client-1').firstWhere((h) => h.number == 37);
    expect(two.event, 'marriage');
    expect(two.verdict, isNotNull);
    expect(find.textContaining(RegExp(r'^Marriage: ')), findsNWidgets(2)); // the answer and the log row
    await t.tap(find.text('New question'));
    await settleAll(t);
    expect(find.text('Save question'), findsOneWidget);
    await t.tap(find.text('Will the test job come?'));
    await settleAll(t);
    expect(find.widgetWithText(TextField, '100'), findsOneWidget);
    expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('event service'))).selected, isTrue);
    expect(find.text('Promise: Service'), findsOneWidget);
    if (_out != null) {
      await t.pump(const Duration(seconds: 6)); // the snack bar gone
      await t.ensureVisible(find.text('Horary questions for this chart'));
      await settleAll(t);
      await _shot(t, 'kp_horary_log_en');
    }
    expect(db.horaryFor('another-chart'), isEmpty);
  });

  testWidgets('horary: the moment is the time of asking, not the time cursor; standalone questions are logged', (t) async {
    final db = ChartDb.memory();
    _now = DateTime.utc(2026, 12, 9, 10, 43); // two days after the cursor
    addTearDown(() => _now = DateTime.utc(2026, 12, 7, 6));
    await pump(t, 3, db: db, client: standaloneQuestions);
    await t.enterText(find.widgetWithText(TextField, 'Horary number (1-249)'), '12');
    await settleAll(t);
    final asked = utDate(jdOf(_now));
    expect(find.textContaining('Moment and place: $asked'), findsOneWidget); // stamped when entered
    expect(find.textContaining('Ruling planets at $asked'), findsOneWidget); // and judged then
    // the user sets it back to now (unchanged here), then saves: the moment stays the one set
    await t.tap(find.text('Set to now'));
    await settleAll(t);
    _now = _now.add(const Duration(minutes: 10));
    await t.tap(find.text('Save question'));
    await settleAll(t);
    final log = db.horaryFor(standaloneQuestions);
    expect(log.single.number, 12);
    expect(utDate(log.single.jdUt), asked);
  });

  // every new panel at the three window sizes, phones at 200 % text too, English and Hindi: nothing overflows
  for (final s in [const Size(1280, 800), const Size(1920, 1080), const Size(360, 800)]) {
    for (final hindi in [false, true]) {
      for (final text in [1.0, if (s.width < 600) 2.0]) {
        final name = '${s.width.round()}x${s.height.round()}_${hindi ? 'hi' : 'en'}${text > 1 ? '_200' : ''}';
        testWidgets('no overflow $name', (t) async {
          for (final tab in [0, 1, 2, 3, 4]) {
            await pump(t, tab, hindi: hindi, s: s, text: text, db: ChartDb.memory());
            if (tab == 3) {
              await t.enterText(find.byType(TextField).first, '100');
              await settleAll(t);
              // the event picker, then its first common event: the question's promise
              await t.tap(find.byKey(const ValueKey('horaryEvent')));
              await settleAll(t);
              await t.tap(find.byType(ListTile).first);
              await settleAll(t);
            }
            final e = t.takeException();
            if (_out != null) await _shot(t, 'kp_tab${tab}_$name');
            expect(e, isNull, reason: 'tab $tab');
          }
          debugDefaultTargetPlatformOverride = null;
        });
      }
    }
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
