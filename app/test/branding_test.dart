// Your practice: settings migration from the Astrologer group, build-time defaults, the monogram, and the practice mark
// on the rail, start screen, phone home and More page, present mode and About, with and without a practice, in English
// and Hindi at 1280x800, 1920x1080, 360x800 and 200 % text, with no overflow. The practice is the invented placeholder.
// With both images (a square mark and a wide logo with the name): small places show the mark, the letterhead preview
// the wide one without the name printed again. The images are drawn here (BRANDING_MARK / BRANDING_WORDMARK: PNG
// files to use instead, for local screenshots only).
// SHOTS=1 also writes screenshots to build/shots/branding (or BRANDING_SHOTS).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/monogram.dart';
import 'package:app/settings/practice.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/present.dart';
import 'package:app/shell/shortcuts.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

const _name = 'Acharya Demo Jyotish', _title = 'Jyotish Acharya';
const _nameHi = 'आचार्य डेमो ज्योतिष', _titleHi = 'ज्योतिषाचार्य';
final _dir = Platform.environment['BRANDING_SHOTS'] ?? 'build/shots/branding';
final _shots = Platform.environment['SHOTS'] == '1';

Future<void> _shot(WidgetTester t, String name) async {
  if (!_shots) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Placeholder images (no name in them): a square mark and a wide (5:1) logo-with-name, as PNG.
late final Uint8List _mark, _wordmark;
Future<Uint8List> _png(int w, int h) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..drawRect(Rect.fromLTWH(0, 0, w * 1.0, h * 1.0), Paint()..color = const Color(0xff7a1f1f));
  c.drawCircle(Offset(h / 2, h / 2), h / 3, Paint()..color = const Color(0xfff3e6e6));
  final img = await rec.endRecording().toImage(w, h);
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Uint8List? _file(String env) => switch (Platform.environment[env]) { final p? => File(p).readAsBytesSync(), _ => null };

/// The Image widgets showing [bytes].
Finder _showing(Uint8List bytes) =>
    find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage && listEquals((w.image as MemoryImage).bytes, bytes));

/// Decode the images on screen (they decode in real time), so screenshots show them.
Future<void> _decode(WidgetTester t) async {
  for (final e in find.byType(Image).evaluate()) {
    await t.runAsync(() => precacheImage((e.widget as Image).image, e));
  }
  await t.pump();
}

AppSettings _settings(String lang, bool practice, {bool marks = false}) {
  final s = AppSettings(ChartDb.memory()..save(sampleChart()))..language = lang;
  if (marks) {
    s
      ..practiceLogo = _mark
      ..practiceWordmark = _wordmark;
  }
  if (practice) {
    s
      ..practiceName = _name
      ..practiceTitle = _title
      ..practiceNameHi = _nameHi
      ..practiceTitleHi = _titleHi
      ..practicePhone = '+91 00000 00000';
  }
  return s;
}

Future<AppSettings> _app(WidgetTester t, Size size, String lang, bool practice,
    {double text = 1, bool wizard = false, bool marks = false}) async {
  // a phone is Android; the wider sizes are the Windows desktop (flutter test would otherwise lay them out as tablets)
  debugDefaultTargetPlatformOverride = size.width < 600 ? TargetPlatform.android : TargetPlatform.windows;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final s = _settings(lang, practice, marks: marks);
  if (wizard) s.mode = AppMode.pro; // an astrologer's first run: the practice step is ज्योतिषी only
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:', wizard: wizard));
  await settle(t);
  await t.pumpAndSettle();
  return s;
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    _mark = _file('BRANDING_MARK') ?? await _png(64, 64);
    _wordmark = _file('BRANDING_WORDMARK') ?? await _png(500, 100);
  });

  test('the logo with the name is saved like the logo, apart from it', () {
    final db = ChartDb.memory();
    AppSettings(db)
      ..practiceLogo = Uint8List.fromList([1])
      ..practiceWordmark = Uint8List.fromList([2, 3]);
    final s = AppSettings(db);
    expect(s.practiceLogo, [1]);
    expect(s.practiceWordmark, [2, 3]);
    s.practiceWordmark = Uint8List(0);
    expect(AppSettings(db).practiceWordmark, isEmpty);
    expect(AppSettings(db).practiceLogo.toList(), [1]);
  });

  test('the Astrologer group\'s settings still load; its contact becomes the phone, once', () {
    final db = ChartDb.memory()
      ..setSetting('astrologer_name', _name)
      ..setSetting('astrologer_contact', '+91 00000 00000 · Demo Nagar')
      ..setSetting('astrologer_logo', base64Encode([1, 2, 3]));
    final s = AppSettings(db);
    expect((s.practiceName, s.practicePhone), (_name, '+91 00000 00000 · Demo Nagar'));
    expect(s.practiceLogo, [1, 2, 3]);
    s.practicePhone = '';
    expect(AppSettings(db).practicePhone, '', reason: 'a cleared phone is not migrated again');
    s.reloaded(); // a restored backup migrates too
    expect(s.practicePhone, '');
  });

  test('build-time defaults fill blank fields on the first run only and never overwrite', () {
    final db = ChartDb.memory()..setSetting('practice_phone', '+91 11111 11111'); // saved by the user
    final s = AppSettings(db);
    const defaults = {
      'astrologer_name': _name, 'practice_title': _title, 'practice_phone': '+91 00000 00000', 'practice_address': '',
    };
    s.applyPracticeDefaults(defaults);
    expect((s.practiceName, s.practiceTitle, s.practicePhone, s.practiceAddress),
        (_name, _title, '+91 11111 11111', ''));
    s
      ..practiceName = 'Demo Changed'
      ..practiceTitle = '';
    s.applyPracticeDefaults(defaults);
    AppSettings(db); // the next start
    expect((s.practiceName, s.practiceTitle), ('Demo Changed', ''));
    // no defaults compiled in (as in tests): nothing is written
    final fresh = ChartDb.memory();
    AppSettings(fresh);
    expect(fresh.setting('practice_defaults_applied'), isNull);
    expect(AppSettings.buildDefaults.keys,
        containsAll(['astrologer_name', 'practice_title', 'practice_name_hi', 'practice_title_hi', 'practice_phone', 'practice_address']));
  });

  test('monogram initials and SVG', () {
    expect(latinInitials(_name), 'DJ');
    expect(latinInitials('Dr. Demo Kumar'), 'DK');
    expect(latinInitials('Pt. R. Demo'), 'RD');
    expect((latinInitials('Demo'), latinInitials('Acharya'), latinInitials('  ')), ('D', 'A', ''));
    for (final st in MonogramStyle.values) {
      final svg = monogramSvg(st, 'DJ', 'डज');
      expect(svg, allOf(startsWith('<svg'), contains('>DJ</text>'), contains('>डज</text>'), contains('#9c4a00')), reason: '$st');
      expect(monogramSvg(st, 'DJ', ''), isNot(contains('</line>')));
      final bw = monogramSvg(st, 'DJ', '', bw: true);
      expect(bw, allOf(contains('#000000'), isNot(contains('#9c4a00'))), reason: '$st B/W');
    }
    final s = _settings('en', true);
    expect(utf8.decode(s.practiceLogoOrMonogram()), contains('>DJ</text>'));
    s.monogramStyle = MonogramStyle.disc;
    // Latin initials only, even with a Hindi name set
    expect(utf8.decode(s.practiceLogoOrMonogram()), monogramSvg(MonogramStyle.disc, 'DJ', ''));
    s.practiceLogo = Uint8List.fromList([1]);
    expect(s.practiceLogoOrMonogram().toList(), [1], reason: 'an uploaded logo wins');
    expect(_settings('en', false).practiceLogoOrMonogram(), isEmpty, reason: 'no name, no monogram');
  });

  for (final (size, text, tag) in [
    (const Size(1280, 800), 1.0, '1280'),
    (const Size(1920, 1080), 1.0, '1920'),
    (const Size(1920, 1080), 2.0, '1920_200'),
    (const Size(360, 800), 1.0, 'phone'),
    (const Size(360, 800), 2.0, 'phone_200'),
  ]) {
    for (final lang in ['en', 'hi']) {
      for (final (practice, marks) in [(true, false), (false, false), (true, true)]) {
        final hi = lang == 'hi';
        final name = practice ? (hi ? _nameHi : _name) : (hi ? 'फलित' : 'Phalit');
        final id = '${tag}_${lang}_${marks ? 'marks' : practice ? 'practice' : 'none'}';
        testWidgets('practice mark $id', (t) async {
          final phone = size.width < 600;
          await _app(t, size, lang, practice, text: text, marks: marks);
          if (marks) await _decode(t);
          // small places: the square mark, never the wide logo with the name
          if (!phone) expect(_showing(_mark), marks ? findsWidgets : findsNothing); // the rail
          expect(_showing(_wordmark), findsNothing);
          expect(t.widget<Title>(find.byType(Title)).title,
              practice ? (hi ? 'फलित — $_nameHi' : 'Phalit — $_name') : name, reason: 'window title');
          if (!phone) {
            final wide = size.width >= 1400; // the full rail; the 48 px icon rail below
            if (wide) {
              expect(find.text(name), findsWidgets);
              expect(find.text(hi ? '$_nameHi · $_titleHi' : '$_name · $_title'), practice ? findsOneWidget : findsNothing,
                  reason: 'the quiet line at the foot of the rail');
            }
            expect(find.byType(PracticeLogo), practice ? findsWidgets : findsNothing);
            await _shot(t, 'rail_$id');
            // present mode shows the mark small in a corner
            t.state<WorkspaceState>(find.byType(Workspace)).act(Act.present);
            await settle(t);
            await t.pumpAndSettle();
            if (marks) await _decode(t);
            expect(find.descendant(of: find.byType(PresentView), matching: find.byType(PracticeMark)),
                practice ? findsOneWidget : findsNothing);
            expect(_showing(_wordmark), findsNothing);
            await _shot(t, 'present_$id');
          } else {
            // starts on home: the app's name in its bar for anyone, the practice in Settings and on the reports
            expect(find.byType(MobileShell), findsOneWidget);
            if (marks) await _decode(t);
            expect(find.descendant(of: find.byType(AppBar), matching: find.text(hi ? 'फलित' : 'Phalit')), findsOneWidget);
            if (practice) expect(find.text(name), findsNothing);
            expect(find.descendant(of: find.byType(AppBar), matching: _showing(_mark)), findsNothing);
            expect(_showing(_wordmark), findsNothing);
            await _shot(t, 'home_$id');
          }
          expect(t.takeException(), isNull);
          await _done(t);
        });
      }
    }
  }

  for (final lang in ['en', 'hi']) {
    for (final (size, text) in [(const Size(1280, 800), 1.0), (const Size(360, 800), 2.0)]) {
      testWidgets('start screen greets the practice, and asks for it: $lang ${size.width} ${text}x', (t) async {
        final s = await _app(t, size, lang, true, text: text, wizard: true);
        expect(find.text(lang == 'hi' ? 'स्वागत है, $_nameHi' : 'Welcome, $_name'), findsOneWidget);
        await _shot(t, 'start_${lang}_${size.width.toInt()}');
        // the Your practice step: the fields hold the saved values and save as typed
        final step = find.text(lang == 'hi' ? 'आपकी प्रैक्टिस' : 'Your practice');
        if (step.evaluate().isNotEmpty) {
          await t.ensureVisible(step.first);
          await t.pumpAndSettle();
          await t.tap(step.first);
        } else {
          // a phone has no step chips: Next to the practice step (the sixth, after आप कौन हैं)
          for (var i = 0; i < 5; i++) {
            await t.tap(find.byKey(const ValueKey('wizardNext')));
            await t.pumpAndSettle();
          }
        }
        await t.pumpAndSettle();
        expect(find.text(skipOffstage: false, lang == 'hi' ? 'यह आपकी रिपोर्ट पर छपता है और ऐप में दिखता है। इसे बाद में सेटिंग्स में बदल सकते हैं।'
            : 'Printed on your reports and shown in the app. You can change this later in Settings.'), findsOneWidget);
        await _shot(t, 'wizard_practice_${lang}_${size.width.toInt()}');
        final phoneField = find.byKey(ValueKey('practice ${lang == 'hi' ? 'फ़ोन / व्हाट्सऐप' : 'Phone / WhatsApp'}'));
        await t.ensureVisible(phoneField);
        await t.pumpAndSettle();
        await t.enterText(find.byKey(ValueKey('practice ${lang == 'hi' ? 'फ़ोन / व्हाट्सऐप' : 'Phone / WhatsApp'}')), ' +91 22222 22222 ');
        expect(s.practicePhone, '+91 22222 22222');
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }

  testWidgets('no practice: the start screen is the plain welcome', (t) async {
    await _app(t, const Size(1280, 800), 'en', false, wizard: true);
    expect(find.text('Welcome to Phalit'), findsOneWidget);
    expect(find.byType(PracticeLogo), findsNothing);
    await _done(t);
  });

  for (final lang in ['en', 'hi']) {
    for (final (size, text, marks) in [
      (const Size(1440, 4000), 1.0, false),
      (const Size(360, 6000), 1.0, false),
      (const Size(1440, 4000), 1.0, true),
      (const Size(360, 6000), 2.0, true),
    ]) {
      final id = '$lang ${size.width.toInt()}${marks ? ' marks ${text}x' : ''}';
      testWidgets('settings: Your practice with its letterhead preview, About made for the practice: $id', (t) async {
        await _app(t, size, lang, true, text: text, marks: marks);
        t.state<WorkspaceState>(find.byType(Workspace)).openSettings();
        await settle(t);
        await t.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        final phone = size.width < 600; // a list of pages: About, then Your practice, each on its own
        Future<void> open(String page) async {
          if (!phone) return;
          if (find.byKey(ValueKey('settings_$page')).evaluate().isEmpty) {
            Navigator.of(t.element(find.byType(SettingsScreen).last)).pop();
            await t.pumpAndSettle();
          }
          await t.tap(find.byKey(ValueKey('settings_$page')));
          await t.pumpAndSettle();
        }
        await open('about');
        expect(find.text(lang == 'hi' ? '$_nameHi के लिए बनाया गया' : 'Made for $_name'), findsOneWidget);
        expect(find.textContaining('Chayan Tank'), findsWidgets, reason: 'the open-source copyright stays');
        await open('practice');
        expect(find.byType(LetterheadPreview), findsOneWidget);
        // the preview follows the fields
        await t.enterText(find.widgetWithText(TextFormField, '+91 00000 00000'), '+91 33333 33333');
        await t.pumpAndSettle();
        expect(find.descendant(of: find.byType(LetterheadPreview), matching: find.text('+91 33333 33333')), findsOneWidget);
        // the logo with the name heads the preview in place of logo and name; the title stays
        final hi = lang == 'hi';
        Finder inPreview(Finder f) => find.descendant(of: find.byType(LetterheadPreview), matching: f);
        expect(inPreview(_showing(_wordmark)), marks ? findsOneWidget : findsNothing);
        expect(inPreview(find.text(hi ? _nameHi : _name)), marks ? findsNothing : findsOneWidget);
        expect(inPreview(find.byType(PracticeLogo)), marks ? findsNothing : findsOneWidget);
        expect(inPreview(find.text(hi ? _titleHi : _title)), findsOneWidget);
        if (marks) {
          await open('report'); // a phone: the logos are on the Reports page
          await _decode(t);
          expect(find.text(hi ? 'नाम सहित लोगो (चौड़ा)' : 'Logo with name (wide)'), findsOneWidget);
          expect(_showing(_mark), findsWidgets, reason: 'the square mark beside its picker');
        }
        await _shot(t, 'settings_${lang}_${size.width.toInt()}${marks ? '_marks' : ''}');
        expect(t.takeException(), isNull);
        await _done(t);
      });
    }
  }
}
