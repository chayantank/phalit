// Polish round 3: the time field formats itself as the date does, a year typed
// first in the date, Settings as pages on a phone (B2), the profile cards without day counts (B4), one avatar rule,
// the home-place dialog and a new chart starting from a searched name.
// SHOTS=1 writes 360×740 Hindi screenshots to POL3_SHOTS (default build/pol3_shots).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/clients/client_actions.dart';
import 'package:app/data/db.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/onboarding/first_run.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/profiles.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/settings/practice.dart' show LetterheadPreview;
import 'package:app/ui/ui.dart';
import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

const _phone = Size(360, 740);
final _shots = Platform.environment['SHOTS'] == '1';
final _dir = Platform.environment['POL3_SHOTS'] ?? 'build/pol3_shots';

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

Future<void> _host(WidgetTester t, Widget Function(BuildContext) child,
    {Size size = _phone, String lang = 'hi', bool touch = true}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light, hindi: lang == 'hi', touch: touch),
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    locale: Locale(lang),
    home: Builder(builder: child),
  ));
  await t.pumpAndSettle();
}

TextEditingValue _v(String s) => TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));

/// [keys] typed one at a time into [f], starting from [from].
String _type(TextInputFormatter f, String keys, {String from = ''}) {
  var cur = _v(from);
  for (final k in keys.split('')) {
    cur = f.formatEditUpdate(cur, _v(cur.text + k));
  }
  return cur.text;
}

void main() {
  test('time field: digits get their colons as typed; a first pair that is no hour starts a one-digit hour', () {
    const f = TimeColons();
    expect(_type(f, '0545'), '05:45');
    expect(_type(f, '545'), '05:45');
    expect(_type(f, '1730'), '17:30');
    expect(_type(f, '2359'), '23:59');
    expect(_type(f, '054530'), '05:45:30'); // seconds
    expect(_type(f, '05'), '05'); // no colon before the minutes start
    expect(f.formatEditUpdate(_v(''), _v('545')).text, '05:45'); // pasted
    expect(f.formatEditUpdate(_v(''), _v('130')).text, '01:30'); // three pasted digits are h:mm
    expect(f.formatEditUpdate(_v(''), _v('1730')).text, '17:30');
    // the user's own colon, am/pm and edits are left alone, and each still reads right
    expect(_type(f, '5:45'), '5:45');
    expect(_type(f, '545 pm'), '05:45 pm');
    expect(parseTime(_type(f, '545 pm')), (17, 45, 0));
    expect(_type(f, '6:40am'), '6:40am');
    expect(f.formatEditUpdate(_v('05:45'), _v('05:4')).text, '05:4'); // a backspace
    for (final typed in ['0545', '545', '1730', '054530']) {
      expect(parseTime(_type(f, typed)), isNotNull, reason: typed);
    }
  });

  test('date field: a year typed first is dashed year-first; day first stays as it was', () {
    const f = DateDashes();
    expect(_type(f, '12031984'), '12-03-1984');
    expect(_type(f, '19840312'), '1984-03-12');
    expect(_type(f, '1984'), '1984'); // "84" is no month: no dash in the year
    expect(_type(f, '20120512'), '2012-05-12'); // seen at the eighth digit (0512 is no birth year)
    expect(_type(f, '01022012'), '01-02-2012');
    expect(f.formatEditUpdate(_v(''), _v('19840312')).text, '1984-03-12'); // pasted
    expect(parseDate(_type(f, '19840312')), DateTime.utc(1984, 3, 12));
    expect(parseDate(_type(f, '20120512')), DateTime.utc(2012, 5, 12));
  });

  testWidgets('the phone form: "0545" typed shows 05:45 and is a valid time; a shared 5:10 still asks सुबह या शाम',
      (t) async {
    await _host(
        t,
        (c) => TextButton(
            onPressed: () => showBirthEntry(c, FakeEngine(), profileId: defaultProfileId, name: 'Meera Saxena'),
            child: const Text('go')));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('Meera Saxena'), findsOneWidget); // a searched name starts the new chart
    Finder editable(String label) => find.descendant(
        of: find.ancestor(of: find.text(label).first, matching: find.byType(Column)).first,
        matching: find.byType(EditableText));
    Future<void> typeInto(Finder f, String keys) async {
      await t.showKeyboard(f);
      for (final k in keys.split('')) {
        final now = t.widget<EditableText>(f).controller.text;
        t.testTextInput.updateEditingValue(_v(now + k));
        await t.pump();
      }
      await t.pumpAndSettle();
    }

    await typeInto(editable('दिनांक'), '14071978');
    await typeInto(editable('स्थानीय समय'), '0545');
    expect(t.widget<EditableText>(editable('स्थानीय समय')).controller.text, '05:45');
    expect(find.text('मान्य समय नहीं'), findsNothing);
    await _shot(t, 'form_time_0545');
    t.widget<EditableText>(editable('स्थानीय समय')).controller.clear();
    await typeInto(editable('स्थानीय समय'), '1730');
    expect(t.widget<EditableText>(editable('स्थानीय समय')).controller.text, '17:30');
    await typeInto(editable('दिनांक'), '');
    t.widget<EditableText>(editable('स्थानीय समय')).controller.clear();
    await typeInto(editable('स्थानीय समय'), '545');
    expect(t.widget<EditableText>(editable('स्थानीय समय')).controller.text, '05:45');
    expect(find.text('मान्य समय नहीं'), findsNothing);
    await _shot(t, 'form_time_545');

    // a shared message without morning or evening: the note, under the time as it was written
    await t.pumpWidget(const SizedBox());
    await _host(
        t,
        (c) => TextButton(
            onPressed: () =>
                showBirthEntry(c, FakeEngine(), profileId: defaultProfileId, prefill: 'Asha 21.6.1993 5:10 Pune'),
            child: const Text('go')));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('05:10'), findsOneWidget);
    expect(find.byKey(const ValueKey('ampmCheck')), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('ampmCheck')));
    await t.pumpAndSettle();
    await _shot(t, 'form_time_ampm');
  });

  testWidgets('settings on a phone: a list of six pages with icons; each opens under its own title', (t) async {
    final s = AppSettings(ChartDb.memory())..practiceName = 'Demo Jyotish';
    await _host(t, (_) => SettingsScreen(settings: s, dbPath: ':memory:'));
    final l = lookupL(const Locale('hi'));
    final pages = {
      'practice': l.brandYourPractice,
      'display': l.pol3Appearance,
      'calculation': l.pol3Calculation,
      'report': l.pol3Reports,
      'data': l.pol3DataBackup,
      'about': l.pol3AboutApp,
    };
    expect(find.byType(ListTile), findsNWidgets(pages.length + 1)); // and the mode row first (modes.dart)
    expect(find.byKey(const ValueKey('settings_keyboard')), findsNothing);
    expect(find.byType(DenseTable), findsNothing); // the profiles table is gone from the phone
    expect(find.text('Demo Jyotish'), findsOneWidget); // the practice row says whose practice it is
    expect(find.text(l.pol3CalculationSub('पाराशरी (लाहिड़ी)')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'settings_0_list');
    var i = 1;
    for (final MapEntry(key: id, value: title) in pages.entries) {
      await t.tap(find.byKey(ValueKey('settings_$id')));
      await t.pumpAndSettle();
      expect(find.descendant(of: find.byType(AppBar), matching: find.text(title)), findsOneWidget, reason: id);
      expect(t.takeException(), isNull, reason: id);
      await _shot(t, 'settings_${i++}_$id');
      if (id == 'calculation') {
        // cards, as the first run: no day counts; a tap makes the default
        expect(find.textContaining('365'), findsNothing);
        await t.tap(find.byKey(const ValueKey('profile_kp')));
        await t.pumpAndSettle();
        expect(s.profileId, 'kp');
        await _shot(t, 'settings_${i - 1}_${id}_kp');
      }
      if (id == 'report') expect(find.byType(LetterheadPreview), findsOneWidget);
      Navigator.of(t.element(find.byType(SettingsScreen).last)).pop();
      await t.pumpAndSettle();
    }
    expect(find.text(l.pol3CalculationSub('के.पी.')), findsOneWidget); // the list follows the choice
  });

  testWidgets('settings on a computer: every page as a panel on one scroll, the profiles table and the keys',
      (t) async {
    final s = AppSettings(ChartDb.memory());
    await _host(t, (_) => SettingsScreen(settings: s, dbPath: ':memory:'),
        size: const Size(1366, 3000), lang: 'en', touch: false);
    final l = lookupL(const Locale('en'));
    expect(find.byKey(const ValueKey('settings_display')), findsNothing); // no list of pages
    for (final title in [l.brandYourPractice, l.pol3Appearance, l.pol3Calculation, l.pol3DataBackup, l.keyboard,
      l.pol3AboutApp]) {
      expect(find.text(title), findsWidgets, reason: title); // a panel's title (Keyboard shortcuts is an action too)
    }
    expect(find.text(l.pol3Reports), findsNothing); // the logos stay in Your practice, beside one preview
    expect(find.byType(LetterheadPreview), findsOneWidget);
    expect(find.byType(DenseTable), findsNWidgets(2));
    expect(t.takeException(), isNull);
  });

  test('profile cards: the options without the year\'s day count', () {
    final l = lookupL(const Locale('hi'));
    expect(profileSummary(l, profileById('parashari_lahiri')), 'लाहिड़ी · मध्यम · राशि-भाव (पूर्ण राशि) · सौर वर्ष');
    expect(profileSummary(lookupL(const Locale('en')), profileById('jh_compatible')), isNot(contains('365')));
  });

  test('one avatar rule: first and last words, as the desktop rail', () {
    expect(ClientAvatar.initials('Suresh Patidar'), 'SP');
    expect(ClientAvatar.initials('Ram Kumar Sharma'), 'RS');
    expect(ClientAvatar.initials('Cher'), 'C');
    expect(ClientAvatar.initials('  '), '?');
  });

  testWidgets('home place dialog: says what the place is for now; places in Hindi', (t) async {
    await _host(t, (c) => HomePlaceDialog(engine: FakeEngine()));
    expect(find.textContaining('आज का पंचांग, राहु काल, होरा और अभी की कुंडली इसी शहर'), findsOneWidget);
    expect(find.textContaining('अभी की कुंडली पर खुलता है'), findsNothing);
  });
}
