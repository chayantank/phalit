// Phone UX round (mobile_ux/review.md): the client actions sheet and the client page (W4), the chart list's selection
// bar (W7), trash wording (Q20), the new-chart form's keyboards and layout (Q10, Q22, W8), the send sheet (Q19) and
// Settings' text size (Q24). SHOTS=1 writes 360×740 Hindi screenshots to UXC_SHOTS (default build/uxc_shots).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/clients/client_actions.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/reports/sharing.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

const _phone = Size(360, 740);
final _shots = Platform.environment['SHOTS'] == '1';
final _dir = Platform.environment['UXC_SHOTS'] ?? 'build/uxc_shots';

Future<void> _shot(WidgetTester t, String name) async {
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

/// Two dasha levels, so a client has a running MD–AD.
class _Dasha extends FakeEngine {
  @override
  ChartView compute(double jdUt, double lat, double lon,
      {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) {
    final v = super.compute(jdUt, lat, lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
    return ChartView(jdUt: v.jdUt, ayanamsa: v.ayanamsa, asc: v.asc, planets: v.planets, madhyas: v.madhyas,
        sandhis: v.sandhis, dasha: [
          ChartDashaRow(lord: 'mercury', startJd: nowJd - 3000, endJd: nowJd + 3000),
          ChartDashaRow(lord: 'ketu', startJd: nowJd - 100, endJd: nowJd + 400),
        ]);
  }
}

ChartRecord _suresh() => sampleChart(name: 'Suresh Patidar', tags: ['नियमित'])
  ..phone = '+919425012345'
  ..notes = 'नौकरी बदलने का प्रश्न'
  ..placeNameHi = 'पुणे, महाराष्ट्र';

Future<void> _host(WidgetTester t, Widget Function(BuildContext) child, {Size size = _phone, String lang = 'hi'})
    async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light, hindi: lang == 'hi', touch: true),
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    locale: Locale(lang),
    home: Scaffold(body: Builder(builder: child)),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('client sheet: contact actions only with the data for them; pin; trash says कूड़ेदान, with Undo',
      (t) async {
    final db = ChartDb.memory();
    final withPhone = _suresh();
    final bare = sampleChart(name: 'Anita Verma')..sex = 'f';
    db.saveAll([withPhone, bare]);
    var changed = 0;
    ChartRecord? opened;
    await _host(t, (c) => Column(children: [
          for (final r in [withPhone, bare])
            TextButton(
              onPressed: () => showClientActions(c, r,
                  db: db, engine: _Dasha(), onOpen: (x) => opened = x, onChanged: () => changed++),
              child: Text('sheet ${r.name}'),
            ),
        ]));

    await t.tap(find.text('sheet Suresh Patidar'));
    await t.pumpAndSettle();
    for (final a in ['call', 'whatsapp', 'report', 'open', 'page', 'edit', 'pin', 'trash']) {
      expect(find.byKey(ValueKey('clientAction $a')), findsOneWidget, reason: a);
    }
    expect(find.byKey(const ValueKey('clientAction addPhone')), findsNothing);
    expect(find.byKey(const ValueKey('clientAction email')), findsNothing); // no e-mail saved
    expect(find.byKey(const ValueKey('clientAction resend')), findsNothing); // nothing sent yet
    expect(find.text('कॉल करें'), findsOneWidget);
    expect(find.textContaining('बुध–केतु'), findsOneWidget); // the running dasha in the header
    await _shot(t, 'client_sheet');
    await t.tap(find.byKey(const ValueKey('clientAction pin')));
    await t.pumpAndSettle();
    expect(db.pinnedIds(), {withPhone.id});
    expect(changed, 1);

    // no phone: no call, no WhatsApp; a report sent: resend is offered
    db.logReport(ReportSent(chartId: bare.id, model: 'brief', fileName: 'a.pdf', via: 'whatsapp'));
    await t.tap(find.text('sheet Anita Verma'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('clientAction call')), findsNothing);
    expect(find.byKey(const ValueKey('clientAction whatsapp')), findsNothing);
    expect(find.byKey(const ValueKey('clientAction resend')), findsOneWidget);
    expect(find.byKey(const ValueKey('clientAction addPhone')), findsOneWidget);
    await _shot(t, 'client_sheet_nophone');
    await t.tap(find.byKey(const ValueKey('clientAction trash')));
    await t.pumpAndSettle();
    expect(db.get(bare.id), isNull);
    expect(find.text('1 कुंडली कूड़ेदान में भेजी गई'), findsOneWidget);
    await t.tap(find.text('पूर्ववत करें'));
    await t.pumpAndSettle();
    expect(db.get(bare.id), isNotNull);

    await t.tap(find.text('sheet Anita Verma'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('clientAction open')));
    await t.pumpAndSettle();
    expect(opened?.id, bare.id);
  });

  test('trash wording: one chart singular, more plural, the same noun as the button', () async {
    final hi = await L.delegate.load(const Locale('hi'));
    expect(hi.uxcTrashed(1), '1 कुंडली कूड़ेदान में भेजी गई');
    expect(hi.uxcTrashed(3), '3 कुंडलियाँ कूड़ेदान में भेजी गईं');
    expect(hi.moveToTrash, contains('कूड़ेदान'));
    expect(ClientAvatar.initials('सुनीता वर्मा'), 'सु'); // one Devanagari syllable
    expect(ClientAvatar.initials('suresh patidar'), 'SP');
  });

  testWidgets('client page: who, contact, running dasha, charts with horary questions, reports with resend',
      (t) async {
    final db = ChartDb.memory();
    final c = _suresh();
    db.save(c);
    final q = ChartRecord.fromJson(sampleChart(name: 'प्रश्न 108: नौकरी कब बदलेगी').toJson()
      ..['id'] = 'q1'
      ..['kind'] = 'horary'
      ..['folder'] = 'Horary');
    db.saveHorary(q, HoraryEntry(clientId: c.id, number: 108, question: 'नौकरी कब बदलेगी', event: 'service',
        verdict: 'qualified'));
    db.logReport(ReportSent(chartId: c.id, model: 'brief', fileName: 'Suresh.pdf', via: 'whatsapp',
        sent: '2026-12-01T10:00:00Z'));
    ChartRecord? open;
    await _host(t, (ctx) => TextButton(
          onPressed: () async => open = await openClientPage(ctx, c, db: db, engine: _Dasha()),
          child: const Text('page'),
        ));
    await t.tap(find.text('page'));
    await t.pumpAndSettle();
    expect(find.text('ग्राहक विवरण'), findsOneWidget);
    expect(find.text('Suresh Patidar'), findsOneWidget);
    expect(find.textContaining('पुरुष ·'), findsOneWidget); // sex and age
    expect(find.text('+91 94250 12345'), findsOneWidget);
    expect(find.byKey(const ValueKey('clientWhatsApp')), findsOneWidget);
    expect(find.byKey(const ValueKey('clientAddPhone')), findsNothing);
    expect(find.textContaining('बुध–केतु'), findsOneWidget);
    expect(find.text('जन्म कुंडली'), findsOneWidget);
    expect(find.textContaining('प्रश्न 108: नौकरी कब बदलेगी'), findsOneWidget);
    expect(find.textContaining('नौकरी: सशर्त'), findsOneWidget);
    expect(find.textContaining('01-12-2026 · ग्राहक सारांश'), findsOneWidget);
    expect(find.byKey(const ValueKey('clientResend')), findsOneWidget);
    await _shot(t, 'client_page');
    await t.drag(find.byType(ListView), const Offset(0, -600));
    await t.pumpAndSettle();
    await _shot(t, 'client_page_scrolled');
    // a question opens its horary chart
    await t.tap(find.textContaining('प्रश्न 108'));
    await t.pumpAndSettle();
    expect(open?.id, 'q1');

    // no phone: an "Add mobile number" row, no call
    db.save(c..phone = null);
    await t.tap(find.text('page'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('clientAddPhone')), findsOneWidget);
    expect(find.byKey(const ValueKey('clientPhone')), findsNothing);
    await t.tap(find.byKey(const ValueKey('clientOpen')));
    await t.pumpAndSettle();
    expect(open?.id, c.id);
  });

  testWidgets('chart list on a phone: long-press opens the client sheet; the initials select; the selection bar has '
      'icons; Back clears it', (t) async {
    final db = ChartDb.memory()..saveAll([_suresh(), sampleChart(name: 'Anita Verma'), sampleChart(name: 'Kavya Jain')]);
    t.view.physicalSize = _phone;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, hindi: true, touch: true),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      locale: const Locale('hi'),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => Navigator.push(c,
              MaterialPageRoute<void>(builder: (_) => ChartDatabase(db: db, engine: _Dasha(), profileId: 'kp'))),
          child: const Text('db'),
        ),
      ),
    ));
    await t.tap(find.text('db'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(FloatingActionButton, 'नई कुंडली'), findsOneWidget); // thumb reach; the title has room
    await _shot(t, 'db_list');

    await t.longPress(find.text('Kavya Jain'));
    await t.pumpAndSettle();
    expect(find.byType(ClientActionsSheet), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();

    await t.tap(find.byKey(ValueKey('pick ${db.list().firstWhere((c) => c.name == 'Kavya Jain').id}')));
    await t.pumpAndSettle();
    expect(find.text('1 चयनित'), findsOneWidget);
    expect(find.byKey(const ValueKey('selTrash')), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, 'नई कुंडली'), findsNothing);
    await t.tap(find.text('Anita Verma')); // in selection mode a row tap selects too
    await t.pumpAndSettle();
    expect(find.text('2 चयनित'), findsOneWidget);
    await _shot(t, 'db_selection');
    await t.tap(find.byKey(const ValueKey('selPin')));
    await t.pumpAndSettle();
    expect(db.pinnedIds(), hasLength(2));
    // Back: the selection goes, the page stays
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('2 चयनित'), findsNothing);
    expect(find.byType(ChartDatabase), findsOneWidget);
    await t.tap(find.byKey(ValueKey('pick ${db.list().firstWhere((c) => c.name == 'Kavya Jain').id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('selTrash')));
    await t.pumpAndSettle();
    expect(find.text('1 कुंडली कूड़ेदान में भेजी गई'), findsOneWidget);
  });

  testWidgets('new chart form on a phone: keyboards, mobile under the name, date dashes, one full-width Save, the '
      'profile in Hindi, folders a tap away', (t) async {
    final db = ChartDb.memory()..save(sampleChart()..folder = 'परिवार');
    await _host(t, (c) => TextButton(
          onPressed: () => showBirthEntry(c, FakeEngine(), profileId: 'parashari_lahiri', db: db),
          child: const Text('go'),
        ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    TextField field(String label) => t.widget<TextField>(find
        .descendant(of: find.ancestor(of: find.text(label).first, matching: find.byType(Column)).first,
            matching: find.byType(TextField))
        .first);
    final name = field('नाम'), phone = field('मोबाइल'), date = field('दिनांक'), time = field('स्थानीय समय');
    expect((name.keyboardType, name.textCapitalization, name.textInputAction),
        (TextInputType.name, TextCapitalization.words, TextInputAction.next));
    expect(name.autofillHints, isEmpty); // a client's name, not the astrologer's own
    expect((phone.keyboardType, phone.textInputAction), (TextInputType.phone, TextInputAction.next));
    expect(date.keyboardType, TextInputType.datetime);
    expect(time.decoration!.suffixIcon, isNotNull); // the clock and Now inside the field
    expect(t.getTopLeft(find.text('मोबाइल')).dy, lessThan(t.getTopLeft(find.text('लिंग')).dy));
    expect(find.text('रद्द करें'), findsNothing); // the ✕ cancels
    expect(t.getSize(find.byKey(const ValueKey('entrySave'))).width, greaterThan(300));
    await _shot(t, 'form_top');

    await t.enterText(find.byType(TextField).at(1), '9425012345'); // mobile
    final dateField = find.descendant(
        of: find.ancestor(of: find.text('दिनांक').first, matching: find.byType(Column)).first,
        matching: find.byType(EditableText));
    await t.showKeyboard(dateField);
    for (final d in '12031984'.split('')) {
      final now = t.widget<EditableText>(dateField).controller.text;
      t.testTextInput.updateEditingValue(TextEditingValue(text: now + d, selection: TextSelection.collapsed(offset: now.length + 1)));
      await t.pump();
    }
    expect(t.widget<EditableText>(dateField).controller.text, '12-03-1984');
    await t.pumpAndSettle();
    expect(find.text('सोमवार'), findsOneWidget); // the weekday as the date's helper
    await t.scrollUntilVisible(find.textContaining('और:'), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.textContaining('और:'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('टिप्पणी'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('पाराशरी (लाहिड़ी)'), findsOneWidget);
    expect(find.text('Parashari-Lahiri'), findsNothing);
    await t.tap(find.widgetWithText(ActionChip, 'परिवार'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'परिवार'), findsOneWidget);
    await _shot(t, 'form_more');
  });

  test('date dashes: typed digits only; separators, edits and pastes of other forms are left alone', () {
    const f = DateDashes();
    TextEditingValue v(String s) => TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
    var cur = v('');
    for (final d in '12031984'.split('')) {
      cur = f.formatEditUpdate(cur, v(cur.text + d));
    }
    expect(cur.text, '12-03-1984');
    expect(f.formatEditUpdate(v(''), v('12031984')).text, '12-03-1984'); // pasted
    expect(f.formatEditUpdate(v('12/'), v('12/0')).text, '12/0'); // the user's own separator
    expect(f.formatEditUpdate(v('12-03-1984'), v('12-03-19845')).text, '12-03-19845'); // too long: not ours
    expect(f.formatEditUpdate(v('12-03'), v('12-0')).text, '12-0'); // a backspace
  });

  testWidgets('send sheet: no e-mail says so; WhatsApp help is one line', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _host(t, (c) => TextButton(onPressed: () => pickSendWay(c, sampleChart()), child: const Text('send')));
    await t.tap(find.text('send'));
    await t.pumpAndSettle();
    expect(find.text('पता सहेजा नहीं है: ई-मेल ऐप में लिखें'), findsOneWidget);
    expect(find.text('WhatsApp में ग्राहक की चैट आपको चुननी होगी'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('settings on a phone: text size as three named steps, the same words as the first run; theme '
      '"follow the phone" first and the default', (t) async {
    final s = AppSettings(ChartDb.memory());
    expect(s.theme, AppTheme.system);
    await _host(t, (_) => SettingsScreen(settings: s, dbPath: ':memory:', page: SettingsPage.display));
    expect(find.text('अक्षर का आकार'), findsOneWidget);
    expect(find.text('ज़ूम'), findsNothing);
    await t.ensureVisible(find.text('बड़ा'));
    await t.pumpAndSettle();
    await t.tap(find.text('बड़ा'));
    await t.pumpAndSettle();
    expect(s.zoom, closeTo(1.2, 1e-9));
    final segs = t.widget<SegmentedButton<AppTheme>>(find.byType(SegmentedButton<AppTheme>)).segments;
    expect(segs.first.value, AppTheme.system);
  });

  test('first run starts in Hindi whatever the device; never over a choice or after onboarding', () {
    final fresh = AppSettings(ChartDb.memory())..preferHindiOnFirstRun();
    expect(fresh.language, 'hi');
    final chose = AppSettings(ChartDb.memory())
      ..language = 'en'
      ..preferHindiOnFirstRun();
    expect(chose.language, 'en');
    final old = AppSettings(ChartDb.memory())
      ..onboarded = true
      ..preferHindiOnFirstRun();
    expect(old.language, isNull);
  });

  testWidgets('first run on a phone: one step line with a progress bar; each step opens at its top; the practice '
      'phone on the phone pad', (t) async {
    t.view.physicalSize = const Size(360, 440); // a short window (split screen): the steps scroll
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppSettings(ChartDb.memory())
      ..preferHindiOnFirstRun()
      ..mode = AppMode.pro // the profile and practice steps are ज्योतिषी only
      ..zoom = 1.5; // very large text: the steps scroll
    await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:', wizard: true));
    await t.pumpAndSettle();
    expect(find.text('चरण 1 / 7 · भाषा'), findsOneWidget); // Hindi preselected
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Welcome to Phalit'), findsOneWidget); // the greeting in both scripts
    final next = find.byKey(const ValueKey('wizardNext'));
    for (var i = 0; i < 4; i++) {
      await t.tap(next);
      await t.pumpAndSettle();
    }
    expect(find.textContaining('चरण 5 / 7'), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -400)); // down to the KP switch
    await t.pumpAndSettle();
    expect(t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, greaterThan(100));
    await t.tap(next);
    await t.pumpAndSettle();
    final pos = t.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(pos.maxScrollExtent, greaterThan(100)); // it could have opened scrolled
    expect(pos.pixels, 0); // step 6 opens at its top
    expect(find.textContaining('चरण 6 / 7'), findsOneWidget);
    final phone = t.widget<TextField>(find.descendant(
        of: find.byKey(const ValueKey('practice फ़ोन / व्हाट्सऐप')), matching: find.byType(TextField)));
    expect((phone.keyboardType, phone.textInputAction), (TextInputType.phone, TextInputAction.done));
    expect(phone.autofillHints, [AutofillHints.telephoneNumber]); // the astrologer's own number
    final name = t.widget<TextField>(
        find.descendant(of: find.byKey(const ValueKey('practice नाम')), matching: find.byType(TextField)));
    expect((name.textCapitalization, name.textInputAction), (TextCapitalization.words, TextInputAction.next));
  });
}
