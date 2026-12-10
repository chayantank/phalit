// KP view against the real Rust core. Needs the host library: `cargo build --release` in app/rust.
// Expected values are from an independent reference implementation for 2000-01-01 12:00 UT, 13.0 N 77.58 E, KP New,
// cursor 2026-12-07 06:00 UT (JD 2461381.75). Goldens: `flutter test --update-goldens test/views/kp`.
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart' show DenseTable, Terms, Tokens;
import 'package:app/views/kp/kp_panels.dart' show KpRulingHero, LockedChip, PlanetToken, kpLords;
import 'package:app/views/kp/kp_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/tokens_test.dart' show contrast;
import '../../settle.dart';
import '../rules/host.dart';

const cursor = 2461381.75;

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
  });

  Future<void> pump(WidgetTester tester, int tab,
      {List<double>? cursorSink, Brightness b = Brightness.light, bool hindi = false, Size s = const Size(1366, 1800)}) async {
    size(tester, s);
    await tester.pumpWidget(host(
      KpView(key: UniqueKey(), jdUt: 2451545.0, lat: 13.0, lon: 77.58, cursorJd: cursor, initialTab: tab, onCursor: cursorSink?.add,
          clock: () => DateTime.utc(2026, 12, 7, 6)), // = the cursor: horary moments as before
      b: b,
      hindi: hindi,
    ));
    await settleAll(tester); // the promise and timing run off the UI thread
  }

  Future<void> shot(String name) => expectLater(find.byType(KpView), matchesGoldenFile('../../goldens/views_kp_$name.png'));

  // a cell as text: planet tokens as English abbreviations, strong ones with ●; – for an empty level
  String txt(Object c) => switch (c) {
        String s => s,
        Text(:final data?) => data,
        PlanetToken(:final id, :final strong) => '${const Terms().planetAbbr(id)}${strong ? '●' : ''}',
        Container(:final child?) || SizedBox(:final child?) || Semantics(:final child?) => txt(child),
        Wrap(:final children) => children.map(txt).where((s) => s.isNotEmpty).join(' '),
        _ => '',
      };
  // what a token draws
  String drawn(WidgetTester t, Widget w) => t
      .widget<Text>(find.descendant(of: find.byWidget(w), matching: find.byType(Text)))
      .textSpan!
      .toPlainText();
  bool semantics(String label) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label).evaluate().isNotEmpty;
  List<String> row(WidgetTester t, int i, int r) => [for (final c in cells(t, i, r)) txt(c)];

  // the first tab's tables, in order: house significators, cusps, planets, houses signified by each planet
  testWidgets('one screen: ruling planets, house significators, cusps and planets', (tester) async {
    await pump(tester, 0);
    expect(find.text('Chart, significators and ruling planets'), findsOneWidget);
    // ruling planets at the cursor, Saturn rejected as retrograde
    // the answer first, large, in full names
    expect(find.descendant(of: find.byType(KpRulingHero), matching: find.text('Mars · Jupiter · Moon · Rahu · Ketu', findRichText: true)),
        findsOneWidget);
    expect(find.text('Rejected: Sa: Retrograde'), findsOneWidget);
    expect(find.text('Day lord (sunrise: CRC)'), findsOneWidget);
    expect(find.text('Moon star lord'), findsOneWidget);
    // the settings as one line; ⚙ opens them, the fixed ones as locked chips
    expect(find.textContaining(RegExp(r'^KP New 23°46′.* · Placidus · Node mean · RP order KSK$')), findsOneWidget);
    expect(find.byType(LockedChip), findsNothing);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await settleAll(tester);
    expect(find.textContaining('Ayanamsa 23°46′'), findsOneWidget); // the ayanamsa is a choice now (KP New, KP Old, Lahiri)
    expect(find.byType(LockedChip), findsNWidgets(2));
    await tester.tap(find.text('Close'));
    await settleAll(tester);
    // house significators, all four levels: house 1 and 7
    expect(row(tester, 1, 0).sublist(1, 5), ['–', '–', '–', 'Me●']);
    expect(row(tester, 1, 6).sublist(1, 5), ['–', 'Su●', '–', 'Ju●']);
    // cusp 1: Gemini 9°41'44", Me / Ra / Ju / Ve; cusp 2: Cancer, Mo / Sa / Sa / Ju
    expect(row(tester, 0, 0), ['1', 'Ge', '9°41′44″', 'Ardra', '1', 'Me', 'Ra', 'Ju', 'Ve']);
    expect(row(tester, 0, 1).sublist(5), ['Mo', 'Sa', 'Sa', 'Ju']);
    final sa = row(tester, 2, 6);
    expect(sa.sublist(0, 3), ['Sa (R)', 'Ar', '16°37′57″']);
    expect(sa.sublist(5, 9), ['Ma', 'Ve', 'Mo', 'Ju']);
    expect(row(tester, 3, 5)[1], '5 8 9 11 12'); // Venus, as house pills
    expect(find.text('Rahu acts for'), findsOneWidget);
    expect(semantics('Saturn, Moon'), isTrue); // Rahu's agents, as tokens
    await shot('overview');
  });

  testWidgets('lord cells tinted by planet: its colour on 8 % of it, readable on panel and hover', (tester) async {
    await pump(tester, 0);
    final me = cells(tester, 0, 0)[5] as PlanetToken; // cusp 1 sign lord: Mercury
    final c = Tokens.light.planet('mercury');
    final box = tester.widget<DecoratedBox>(find.descendant(of: find.byWidget(me), matching: find.byType(DecoratedBox)));
    expect((box.decoration as BoxDecoration).color, c.withValues(alpha: 0.08));
    expect(tester.widget<Text>(find.descendant(of: find.byWidget(me), matching: find.byType(Text))).textSpan!.style!.color, c);
    for (final tok in [Tokens.light, Tokens.dark, Tokens.contrastLight, Tokens.contrastDark]) {
      for (final p in kpLords) {
        for (final bg in [tok.panel, tok.hover]) { // KP rows are never selected or running (now)
          final fg = tok.planet(p);
          expect(contrast(fg, Color.alphaBlend(fg.withValues(alpha: 0.08), bg)), greaterThanOrEqualTo(4.5),
              reason: '$p on $bg');
        }
      }
    }
  });

  testWidgets('house significators: level headers, planet tokens, strong marker, legend', (tester) async {
    await pump(tester, 0);
    // the levels named in the headers, the footnote legend gone, the strong marker explained instead
    for (final h in ["1 · In occupants' stars", '2 · Occupants', "3 · In lord's star", '4 · Lord']) {
      expect(find.text(h), findsOneWidget);
    }
    expect(find.textContaining('* strong'), findsNothing);
    expect(find.text('Bold with ● = strong: no planet in its star. – = none at this level.'), findsOneWidget);
    // every token one width, so they line up in columns
    final widths = {for (final e in find.byType(PlanetToken).evaluate()) tester.getSize(find.byWidget(e.widget)).width};
    expect(widths.length, 1, reason: '$widths');
    // strong: bold with ●, and said ("strong"), never colour or weight alone
    final ju = tester.widgetList<PlanetToken>(find.byType(PlanetToken)).firstWhere((p) => p.id == 'jupiter' && p.strong);
    final span = tester.widget<Text>(find.descendant(of: find.byWidget(ju), matching: find.byType(Text))).textSpan!;
    expect(span.toPlainText(), 'Ju●');
    expect(span.style!.fontWeight, FontWeight.w800);
    expect(semantics('Jupiter, strong'), isTrue);
    final house7 = tester.widgetList<DenseTable>(find.byType(DenseTable)).elementAt(1).rows[6].semanticLabel!;
    expect(house7, contains("House 7; 1 · In occupants' stars: none; 2 · Occupants: Sun (strong)"));
    // rows a control high (28 on desktop), house number bold
    final cell = cells(tester, 1, 6)[2] as Widget;
    expect(tester.getSize(find.byWidget(cell)).height, greaterThanOrEqualTo(28));
    expect((cells(tester, 1, 0)[0] as Text).style!.fontWeight, FontWeight.w700);
    // by planet: the same table read the other way (Mercury signifies house 1 at level 4, Sun house 7 at level 2)
    await tester.tap(find.text('By planet'));
    await tester.pump();
    expect(row(tester, 1, 3).first, 'Me●');
    expect(row(tester, 1, 3)[4].split(' '), contains('1'));
    expect(row(tester, 1, 0)[2].split(' '), contains('7'));
  });

  testWidgets('planet tokens and house pills readable in light and dark, on panel and hover', (tester) async {
    for (final (b, tok) in [(Brightness.light, Tokens.light), (Brightness.dark, Tokens.dark)]) {
      await pump(tester, 0, b: b);
      await tester.pump(const Duration(seconds: 1)); // the theme animates from the last one
      final seen = <String>{};
      for (final p in tester.widgetList<PlanetToken>(find.byType(PlanetToken))) {
        final box = tester.widget<DecoratedBox>(find.descendant(of: find.byWidget(p), matching: find.byType(DecoratedBox)));
        final fg = tester.widget<Text>(find.descendant(of: find.byWidget(p), matching: find.byType(Text))).textSpan!.style!.color!;
        for (final bg in [tok.panel, tok.hover]) {
          expect(contrast(fg, Color.alphaBlend((box.decoration as BoxDecoration).color!, bg)), greaterThanOrEqualTo(4.5),
              reason: '${p.id} on $bg ($b)');
        }
        seen.add(p.id);
      }
      expect(seen, kpLords.toSet());
      expect(contrast(tok.text, tok.sunken), greaterThanOrEqualTo(4.5), reason: 'house pills');
    }
  });

  testWidgets('ruling planets now: the refresh button moves the cursor to now', (tester) async {
    final picked = <double>[];
    await pump(tester, 0, cursorSink: picked);
    await tester.tap(find.byTooltip('Ruling planets for now'));
    expect(picked.single, closeTo(DateTime.now().toUtc().millisecondsSinceEpoch / 8.64e7 + 2440587.5, 0.001));
  });

  testWidgets('Hindi: KP notation and names from the glossary', (tester) async {
    await pump(tester, 0, hindi: true);
    expect(find.text('उप-उप स्वामी'), findsNWidgets(2)); // sub-sub lord header in both tables
    expect([for (final c in cells(tester, 0, 0).sublist(5)) drawn(tester, c as Widget)], ['बु', 'रा', 'गु', 'शु']);
    expect(find.text('1 · स्थित ग्रहों के नक्षत्र में'), findsOneWidget);
    expect(row(tester, 2, 6).first, 'श (व)');
    expect(find.text('Sub lord'), findsNothing);
  });

  testWidgets('marriage promise, trail, citations and ranked periods', (tester) async {
    final picked = <double>[];
    await pump(tester, 2, cursorSink: picked);
    expect(find.text('qualified'), findsOneWidget);
    expect(find.text('Cusp 7: Sa, in the star of Ve'), findsOneWidget);
    expect(find.text('5, 8, 9, 11, 12'), findsOneWidget);
    expect(find.text('Supporting houses (need any)'), findsOneWidget);
    expect(find.text('2, 7, 11 → signified: 11'), findsOneWidget);
    expect(find.text('1, 6, 10, 12 → signified: 12'), findsOneWidget);
    expect(find.text('Retrograde: Sa'), findsOneWidget);
    expect(find.text('noted only in a natal chart'), findsOneWidget);
    expect(find.textContaining('Time of Marriage, p. 300'), findsOneWidget);
    expect(find.textContaining('Q&A 12 (horary), p. 431'), findsOneWidget);
    expect(find.text('experimental'), findsNothing); // marriage is the validated event
    final t = tester.widget<DenseTable>(find.byType(DenseTable));
    expect(t.rows.length, 28);
    expect(t.rows.first.cells.map(txt), ['Sa', 'Mo', 'Ma', '26-08-2027', '29-09-2027', '2']);
    expect(t.rows.first.semanticLabel, 'Saturn, Moon, Mars, 26-08-2027, 29-09-2027, RP hits 2');
    await shot('promise');
    await tester.tap(find.text('26-08-2027').first);
    expect(picked.single, closeTo(2461643.9, 0.1));
  });

  testWidgets('secondary author, experimental badge on other events', (tester) async {
    await pump(tester, 2);
    await tester.tap(find.text('KSK (Reader III)'));
    await settleAll(tester);
    await tester.tap(find.text('Astro Secrets 4').last);
    await settleAll(tester);
    expect(find.text('yes'), findsOneWidget);
    expect(find.textContaining('Part IV: Rectification of Birth Time, p. 114 · secondary'), findsOneWidget);
    await tester.tap(find.text('Marriage'));
    await settleAll(tester);
    await tester.tap(find.text('Children').last);
    await settleAll(tester);
    expect(find.text('experimental'), findsOneWidget);
  });

  testWidgets('horary 100: ascendant at the start of row 100, horary promise', (tester) async {
    await pump(tester, 3);
    await tester.enterText(find.byType(TextField), '250');
    await tester.pump();
    expect(find.text('Enter a whole number from 1 to 249'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '100');
    await settleAll(tester);
    // the question's event (no verdict before it is chosen)
    expect(find.text('qualified'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('horaryEvent')));
    await settleAll(tester);
    await tester.tap(find.text('Marriage'));
    await settleAll(tester);
    final c1 = row(tester, 0, 0); // the cusps come first
    expect(c1.sublist(1, 3), ['Le', '24°00′00″']);
    expect(c1.sublist(5), ['Su', 'Ve', 'Me', 'Me']);
    expect(find.text('qualified'), findsOneWidget);
    await shot('horary');
  });

  testWidgets('half-width pane: panels stack, nothing overflows', (tester) async {
    for (final tab in [0, 1, 2, 3, 4]) {
      await pump(tester, tab, s: const Size(683, 900));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('keyboard: Tab reaches the sub-tabs and Enter opens one', (tester) async {
    await pump(tester, 0);
    bool focused() {
      final node = FocusManager.instance.primaryFocus;
      final ctx = node is FocusScopeNode ? null : node?.context;
      return ctx != null &&
          find.descendant(of: find.byElementPredicate((e) => e == ctx), matching: find.text('Horary')).evaluate().isNotEmpty;
    }
    for (var i = 0; i < 30 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleAll(tester);
    expect(find.byType(TextField), findsOneWidget); // the horary number
  });

  testWidgets('screenshots', skip: !shots, (tester) async {
    for (final (b, hi) in variants) {
      for (final (i, name) in [(0, 'overview'), (2, 'promise'), (3, 'horary')]) {
        await pump(tester, i, b: b, hindi: hi, s: const Size(1440, 900));
        if (i == 3) {
          await tester.enterText(find.byType(TextField), '100');
          await tester.pump();
        }
        await saveShot(tester, 'views_kp_${name}_${tag(b, hi)}');
      }
    }
    await pump(tester, 2, s: const Size(700, 900));
    await saveShot(tester, 'views_kp_promise_halfwidth');
  });
}
