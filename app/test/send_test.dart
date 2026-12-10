// v1.1 "send": the client's phone and e-mail, the report log (memory per client, resend), the send sheet, and the
// leftovers of the v1.0.2 re-test (old places in Hindi, old horary names, the folded Hindi name field).
import 'dart:io';

import 'package:app/data/backup.dart';
import 'package:app/data/db.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/platform/share.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/reports/sharing.dart';
import 'package:app/mobile/mobile_shell.dart' show kpTabSetting;
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/shell/workspace.dart' show horaryName;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<FakeEngine> _builder(WidgetTester t, AppSettings s, ChartRecord c, {bool resend = false}) async {
  t.view.physicalSize = const Size(400, 860); // a phone: the send bar at the bottom
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final e = FakeEngine();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    home: ReportBuilder(chart: c, engine: e, settings: s, resend: resend),
  ));
  await t.pumpAndSettle();
  return e;
}

void main() {
  test('phone numbers: India by default, + and 00 kept, junk refused; e-mail checked', () {
    expect(normalisePhone('98765 43210'), '+919876543210');
    expect(normalisePhone('098765-43210'), '+919876543210');
    expect(normalisePhone('91 98765 43210'), '+919876543210');
    expect(normalisePhone('+1 (415) 555-0100'), '+14155550100');
    expect(normalisePhone('0044 20 7946 0958'), '+442079460958');
    for (final bad in ['12345', 'abc', '+12', '9876543']) {
      expect(normalisePhone(bad), isNull, reason: bad);
    }
    expect(normaliseEmail(' a.b@example.invalid '), 'a.b@example.invalid');
    expect(normaliseEmail('a@b'), isNull);
    expect(waLink('+919876543210'), 'https://wa.me/919876543210');
    expect(mailtoLink('a@example.invalid', 'Client brief · Ram', 'Hi there'),
        'mailto:a@example.invalid?subject=Client%20brief%20%C2%B7%20Ram&body=Hi%20there');
  });

  test('phone and e-mail: saved, in .kundli.json both ways, and in the CSV', () {
    final db = ChartDb.memory();
    final a = sampleChart()
      ..phone = '+919876543210'
      ..email = 'ram@example.invalid';
    db.save(a);
    expect((db.get(a.id)!.phone, db.get(a.id)!.email), ('+919876543210', 'ram@example.invalid'));
    final back = ChartDb.parseJson(db.exportJson([a], (_) => {})).single;
    expect((back.phone, back.email), ('+919876543210', 'ram@example.invalid'));
    final csv = exportCsv([a]).split('\r\n');
    expect(csv[0], 'name,date,time,place,lat,lon,tz,gender,notes,tags,phone,email');
    expect(csv[1], endsWith(',vip,+919876543210,ram@example.invalid'));
  });

  test('a version 6 file: phone, e-mail and the report log added, old places get their Hindi name once', () {
    FakeEngine(); // the atlas
    final dir = Directory.systemTemp.createTempSync('kundli_send');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/v6.db';
    final a = sampleChart(), b = sampleChart(name: 'Imported'), c = sampleChart(name: 'Typed');
    final v6 = ChartDb.open(path)..saveAll([a, b, c]);
    v6.db
      ..execute('DROP TABLE report_log')
      ..execute('ALTER TABLE charts DROP COLUMN phone')
      ..execute('ALTER TABLE charts DROP COLUMN email')
      ..execute('DELETE FROM settings')
      // a Latin name saved as the Hindi one before v1.0.2; an imported chart without a place id; a Hindi name typed
      ..execute("UPDATE charts SET place_name_hi = 'Pune, Maharashtra' WHERE id = ?", [a.id])
      ..execute("UPDATE charts SET place_name_hi = '', place_id = NULL WHERE id = ?", [b.id])
      ..execute("UPDATE charts SET place_name_hi = 'पूना' WHERE id = ?", [c.id])
      ..execute('PRAGMA user_version = 6')
      ..close();
    final db = ChartDb.open(path);
    expect(db.db.select('PRAGMA user_version').first.values.first, ChartDb.schemaVersion);
    expect(db.get(a.id)!.placeNameHi, 'पुणे, महाराष्ट्र');
    expect(db.get(b.id)!.placeNameHi, 'पुणे, महाराष्ट्र'); // by name and coordinates
    expect(db.get(c.id)!.placeNameHi, 'पूना'); // a typed Hindi name stays
    expect(db.setting('places_hi_v7'), '1'); // once
    db.logReport(ReportSent(chartId: a.id, model: 'brief', fileName: 'x.pdf', via: 'whatsapp'));
    expect(db.reportsFor(a.id).single.via, 'whatsapp');
  });

  test('a Latin text stored as the Hindi place name is not shown as Hindi', () {
    FakeEngine();
    final c = ChartRecord.fromJson(sampleChart().toJson()..['place_name_hi'] = 'Pune, Maharashtra');
    expect(c.placeFor(hindi: true), 'पुणे, महाराष्ट्र');
  });

  test('report log: newest first, restored with its chart by a merge', () {
    final dir = Directory.systemTemp.createTempSync('kundli_send');
    addTearDown(() => dir.deleteSync(recursive: true));
    final src = ChartDb.memory();
    final a = sampleChart();
    src.save(a);
    src.logReport(ReportSent(chartId: a.id, sent: '2026-12-01T10:00:00Z', model: 'brief', fileName: 'a.pdf', via: 'save'));
    src.logReport(ReportSent(chartId: a.id, sent: '2026-12-08T10:00:00Z', model: 'kp', fileName: 'b.pdf', via: 'email',
        options: {'lang': 'hi'}));
    expect([for (final r in src.reportsFor(a.id)) r.fileName], ['b.pdf', 'a.pdf']);
    expect(src.reportsFor(a.id).first.options, {'lang': 'hi'});
    writeBackup(src, '${dir.path}/b.kundlidb');
    final dst = ChartDb.memory();
    restoreBackup(dst, '${dir.path}/b.kundlidb', Directory('${dir.path}/safety'), merge: true);
    expect(dst.reportsFor(a.id).length, 2);
  });

  testWidgets('old horary names are shown in the UI language; the stored name stays', (t) async {
    late L hi, en;
    await t.pumpWidget(MaterialApp(
      locale: const Locale('hi'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Builder(builder: (c) {
        hi = L.of(c);
        return const SizedBox();
      }),
    ));
    en = await L.delegate.load(const Locale('en'));
    expect(horaryName(hi, 'Horary 58: Vivah kab hoga'), 'प्रश्न 58: Vivah kab hoga');
    expect(horaryName(hi, 'Horary 10-12-2026 14:47'), 'प्रश्न 10-12-2026 14:47');
    expect(horaryName(en, 'Horary 58: Vivah kab hoga'), 'Horary 58: Vivah kab hoga');
    expect(horaryName(hi, 'Horaryman'), 'Horaryman');
  });

  testWidgets('the builder opens on the client\'s last report; sensitive readings only for a resend', (t) async {
    final s = AppSettings(ChartDb.memory());
    final c = sampleChart()..phone = '+919876543210';
    s.db.save(c);
    s.db.logReport(ReportSent(chartId: c.id, model: 'technical', fileName: 'x.pdf', via: 'whatsapp',
        options: {'model': 'technical', 'lang': 'hi', 'paper': 'a5', 'sensitive': true, 'pages': ['birth', 'kp']}));
    var e = await _builder(t, s, c);
    expect((e.specs.last.model, e.specs.last.lang, e.specs.last.paper), ('technical', 'hi', 'a5'));
    expect(e.specs.last.pages, ['birth', 'kp']);
    expect(e.specs.last.includeSensitive, isFalse);
    // the phone's send bar: WhatsApp in one tap, the other ways beside it
    expect(find.text('Send on WhatsApp'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sendMore')));
    await t.pumpAndSettle();
    for (final w in ['Send the report', 'Copy number', 'Open chat', 'Send by e-mail', 'Other apps']) {
      expect(find.text(w), findsOneWidget, reason: w);
    }
    expect(find.text("You pick the client's chat in WhatsApp"), findsOneWidget); // one line, not a paragraph
    await t.tapAt(const Offset(10, 10)); // closes the sheet
    await t.pumpAndSettle();

    await t.pumpWidget(const SizedBox());
    e = await _builder(t, s, c, resend: true);
    expect((e.specs.last.model, e.specs.last.includeSensitive), ('technical', true));
    expect(find.text('Send the report'), findsOneWidget); // the send sheet opens by itself
  });

  testWidgets('client details: phone, e-mail and the reports sent', (t) async {
    final db = ChartDb.memory();
    final c = sampleChart()
      ..phone = '+919876543210'
      ..email = 'ram@example.invalid';
    db.save(c);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: ClientDetails(c, db, onResend: () {})),
    ));
    expect(find.text('No report sent yet'), findsOneWidget);
    expect(find.text('Resend last report'), findsNothing);
    db.logReport(ReportSent(chartId: c.id, sent: '2026-12-08T10:00:00Z', model: 'brief', fileName: 'Ram_brief.pdf',
        via: 'whatsapp'));
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: ClientDetails(c, db, onResend: () {})),
    ));
    expect(find.text('+919876543210'), findsOneWidget);
    expect(find.text('ram@example.invalid'), findsOneWidget);
    expect(find.text('08-12-2026 · Client brief · Opened in WhatsApp (not confirmed)'), findsOneWidget);
    expect(find.text('Ram_brief.pdf'), findsOneWidget);
    expect(find.text('Resend last report'), findsOneWidget);
  });

  testWidgets('settings: the phone\'s third tab, Transit or KP', (t) async {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppSettings(ChartDb.memory());
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: SettingsScreen(settings: s, dbPath: ':memory:', page: SettingsPage.display), // a phone: its own page
    ));
    await t.pumpAndSettle();
    expect(find.text('Phone: third tab'), findsOneWidget);
    await t.tap(find.text('KP').last);
    await t.pumpAndSettle();
    expect(s.db.setting(kpTabSetting), 'kp');
    await t.tap(find.text('Transit').last);
    await t.pumpAndSettle();
    expect(s.db.setting(kpTabSetting), 'transit');
  });
}
