// Hindi UI on the workspace (every preset, Inspector, settings strip): no English left beyond proper names and
// technical codes; the command palette finds Roman, Hindi and short codes.
import 'package:app/data/db.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/command_palette.dart';
import 'package:app/shell/layout.dart' show Preset;
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

/// Latin words on screen, beyond proper names (people, places, books), technical names and codes that stay as
/// they are.
Set<String> latinWords(WidgetTester t) => {
      for (final e in find.byWidgetPredicate((w) => w is Text || w is SelectableText || w is RichText).evaluate())
        for (final m in RegExp(r'[A-Za-z]{2,}').allMatches(switch (e.widget) {
          Text(:final data, :final textSpan) => data ?? textSpan?.toPlainText() ?? '',
          SelectableText(:final data) => data ?? '',
          RichText(:final text) => text.toPlainText(),
          _ => '',
        }))
          m[0]!,
    }.difference(const {
      'Ramesh', 'Kumar', 'Pune', 'Maharashtra', 'New', 'Delhi', // the chart's own data; New Delhi is the default Now place
      'RK', // the chart's initials on its avatar (the matching slot)
      'IST', 'UT', 'UTC', 'JD', 'KP', 'KSK', 'AK', 'BPHS', 'PD', 'MC', 'SD', 'PVR', 'Swiss', 'Ephemeris', 'Ctrl', 'Shift',
      'Alt', 'Esc', 'Tab', 'Enter', 'Space', 'EN', 'English', 'Hindi', // keys and the language switch
      'AL', 'UL', // Jaimini pada codes (A1 = AL), shown beside their Hindi names
      'Adawal', 'CRC', 'PDF', 'pp', // a source author, book code and page references
    });

Future<void> _ctrl(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await t.sendKeyEvent(k);
  await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await t.pumpAndSettle();
}

Future<void> _app(WidgetTester t, {String lang = 'hi'}) async {
  t.view.physicalSize = const Size(1600, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final s = AppSettings(ChartDb.memory()..save(sampleChart()))
    ..language = lang
    ..homePlace = pune; // chosen: the Now chart is never at a guessed place
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await t.pumpAndSettle();
}

Future<void> _palette(WidgetTester t, String q) async {
  await _ctrl(t, LogicalKeyboardKey.keyK);
  await t.enterText(find.byType(TextField), q);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('Hindi: every preset of an open chart without English', (t) async {
    await _app(t);
    await _palette(t, 'ramesh');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    await t.pumpAndSettle();
    final seen = <String, Set<String>>{};
    for (final p in Preset.values.where((p) => p != Preset.compare)) {
      await t.tap(find.byType(Tab).at(p.index));
      await settle(t);
      await t.pumpAndSettle();
      final w = latinWords(t);
      if (w.isNotEmpty) seen[p.name] = w;
    }
    await t.tap(find.byType(Tab).first); // Natal, then the Inspector on a planet and on the running dasha
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.keyI);
    await t.pumpAndSettle();
    for (final row in ['सू', 'महादशा']) {
      await t.tap(find.text(row).first);
      await settle(t);
      await t.pumpAndSettle();
      final w = latinWords(t);
      if (w.isNotEmpty) seen['inspector $row'] = w;
    }
    expect(seen, isEmpty);
  });

  testWidgets('palette: Roman, Hindi, transliterated and short codes, any case and diacritics', (t) async {
    final c = [
      Command('दृश्य: दशा', () {}, alias: 'View: Dasha Vimshottari Viṃśottarī'),
      Command('वर्ग: D9 नवांश', () {}, alias: 'Navamsa Navāṃśa नवांश'),
      Command('दृश्य: KP', () {}, alias: 'View: KP'),
    ];
    List<String> hits(String q) => [for (final h in paletteMatches(c, q)) h.label];
    expect(hits('dasha'), ['दृश्य: दशा']);
    expect(hits('DASA'), ['दृश्य: दशा']);
    expect(hits('दशा'), ['दृश्य: दशा']);
    expect(hits('vim'), ['दृश्य: दशा']);
    expect(hits('d9'), ['वर्ग: D9 नवांश']);
    expect(hits('navamsha'), ['वर्ग: D9 नवांश']);
    expect(hits('navāṃśa'), ['वर्ग: D9 नवांश']);
    expect(hits('kp'), ['दृश्य: KP']);
    expect(hits('view dasha'), ['दृश्य: दशा']);

    await _app(t); // the real commands in the Hindi UI answer to English
    for (final q in ['dasha', 'दशा', 'navamsa', 'D9', 'vim', 'kp']) {
      await _palette(t, q);
      expect(find.text('कुछ नहीं मिला'), findsNothing, reason: q);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
    }
  });
}
