// Widget tests of the Vargas, Strength, Ashtakavarga and Jaimini views against the real engine.
// Needs the host library: `cargo build` in app/rust. Debug, because ld-27106 (macOS 27) can leave the release dylib
// unloadable ("mis-aligned LINKEDIT string pool": an odd indirect-symbol count). Expected values come from an independent reference implementation
// for 2000-01-01 12:00 UT, 13.0 N 77.58 E.
// SHOTS=1 also writes screenshots to ../docs/views_strength_*.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:app/views/strength/ashtakavarga_view.dart';
import 'package:app/views/strength/common.dart';
import 'package:app/views/strength/jaimini_view.dart';
import 'package:app/views/strength/strength_view.dart';
import 'package:app/charts/kundli_chart.dart';
import 'package:app/views/strength/vargas_view.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settle.dart';

const input = ChartInput(jdUt: 2451545.0, lat: 13.0, lon: 77.58);
final _shot = GlobalKey();
final listScroll = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

Future<void> pump(WidgetTester t, Widget view, {bool hindi = false}) async {
  t.view.physicalSize = const Size(1400, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light, hindi: hindi),
    locale: Locale(hindi ? 'hi' : 'en'),
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    home: RepaintBoundary(key: _shot, child: Scaffold(body: view)),
  ));
  await settle(t); // engine calls that run off the UI thread
  await t.pumpAndSettle();
}

Future<void> shot(WidgetTester t, String name) async {
  if (Platform.environment['SHOTS'] != '1') return;
  await t.runAsync(() async {
    final b = _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage();
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('../docs/views_strength_$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Latin words left on screen in the Hindi UI, beyond technical names and abbreviations that stay as they are.
Set<String> latinWords(WidgetTester t) => {
      for (final e in find.byWidgetPredicate((w) => w is Text || w is SelectableText).evaluate())
        for (final m in RegExp(r'[A-Za-z]{2,}').allMatches(switch (e.widget) {
          Text(:final data, :final textSpan) => data ?? textSpan?.toPlainText() ?? '',
          SelectableText(:final data) => data ?? '',
          _ => '',
        }))
          m[0]!,
    }.difference(const {'BPHS', 'AK', 'AmK', 'BK', 'MK', 'PiK', 'PK', 'GK', 'DK', 'AL', 'UL'});

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/debug/librust_lib_app.dylib'));
  });

  testWidgets('Vargas (G16): 4x4 grid with purposes, D2 as cells, legend, focus varga and table, keys', (t) async {
    await pump(t, const VargasView(input: input));
    expect(find.byType(FilterChip), findsNothing); // no hide toggles over the charts
    expect(find.byType(ChartLegend), findsOneWidget);
    // UX review r2 F-4: short tile titles never cut, the purpose as a caption under the chart, the long title on the
    // focus panel; no dead gutter between the grid and the focus panel; thumbnails at least 160 px
    expect(find.text('D9 Navamsa: spouse'), findsOneWidget); // the focus panel
    expect(find.text('D9 · Navamsa'), findsOneWidget);
    expect(find.text('D10 · Dasamsa'), findsOneWidget);
    expect(find.text('career'), findsOneWidget);
    for (final n in vargaNumbers) {
      final title = find.textContaining(RegExp('^D$n · '));
      expect(t.renderObject<RenderParagraph>(title).didExceedMaxLines, isFalse, reason: 'D$n');
      expect(t.getSize(title).width, lessThan(t.getSize(find.ancestor(of: title, matching: find.byType(PanelFrame)).first).width - 2 * Space.m),
          reason: 'D$n title fits its tile');
    }
    expect(t.getSize(find.byType(KundliChart).first).width, greaterThanOrEqualTo(160));
    final focusLeft = t.getTopLeft(find.ancestor(of: find.text('D9 Navamsa: spouse'), matching: find.byType(PanelFrame)).first).dx;
    final gridRight = t.getTopRight(find.ancestor(of: find.text('D4 · Chaturthamsa'), matching: find.byType(PanelFrame)).first).dx;
    expect(focusLeft - gridRight, lessThanOrEqualTo(Space.m + 1));
    // the 4x4 grid: four tiles to a row
    final tops = {for (final e in find.textContaining(RegExp(r'^D\d+ ')).evaluate()) t.getTopLeft(find.byWidget(e.widget)).dy};
    expect(tops.length, 4 + 1); // four rows of tiles, plus the focus panel's title
    // BPHS D2 and D30 give lords, not signs: drawn as one cell per lord; D2: Sun in the Moon's hora (vargas.py)
    final lords = find.byTooltip('BPHS gives this varga as lords, not signs: one cell per lord, holding the bodies in its part');
    expect(lords, findsNWidgets(2));
    final moonCell = find.ancestor(of: find.descendant(of: lords.first, matching: find.text('Moon')), matching: find.byType(Column)).first;
    expect(find.descendant(of: moonCell, matching: find.textContaining('Su', findRichText: true)), findsOneWidget);
    // degrees only from 200 px up: the small D1 tile has none
    bool degrees(String title) => t.widgetList<KundliChart>(find.byType(KundliChart)).firstWhere((k) => k.data.title == title).showDegrees;
    expect(degrees('D1'), isFalse);
    // D9 table: Moon in Pisces, lagna in Sagittarius (vargas.py)
    expect(find.text('Pisces'), findsWidgets);
    expect(find.text('Sagittarius'), findsWidgets);
    await shot(t, 'vargas_grid');

    await t.tap(find.text('D1 · Rasi'));
    await t.pumpAndSettle();
    expect(find.text('D1 Rasi: body'), findsOneWidget);
    expect(t.widgetList<KundliChart>(find.byType(KundliChart)).where((k) => k.data.title == 'D1').map((k) => k.showDegrees),
        containsAll([false, true])); // the tile without, the 360 px focus chart with
    await shot(t, 'vargas_single');

    for (final k in [LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit0]) {
      await t.sendKeyEvent(k);
    }
    await t.pumpAndSettle();
    expect(find.textContaining('D60 Shashtiamsa'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await t.pumpAndSettle();
    expect(find.textContaining('D45 Akshavedamsa'), findsOneWidget);

    await t.tap(find.text('Vimshopaka'));
    await t.pumpAndSettle();
    expect(find.text('14.60'), findsOneWidget); // Sun shadvarga
    expect(find.text('7.10'), findsOneWidget); // Saturn shadvarga
    expect(find.text('16.30'), findsOneWidget); // Mars shodasavarga
  });

  testWidgets('Strength: shadbala, bhava bala, ishta/kashta, upagrahas', (t) async {
    await pump(t, const StrengthView(input: input));
    for (final v in ['520.9', '424.8', '418.3', '415.8', '507.3', '375.9', '347.7']) {
      expect(find.text(v), findsOneWidget, reason: v);
    }
    expect(find.text('6.93'), findsOneWidget); // Mercury rupas
    expect(find.text('weak'), findsOneWidget); // only Mercury is below its required 420
    await shot(t, 'shadbala');

    await t.tap(find.text('Bhava bala'));
    await t.pumpAndSettle();
    expect(find.text('537.3'), findsOneWidget);
    expect(find.text('325.7'), findsOneWidget);
    expect(find.text('Birth period: day'), findsOneWidget);

    await t.tap(find.text('Ishta / kashta'));
    await t.pumpAndSettle();
    expect(find.text('12.81'), findsOneWidget); // Sun ishta
    expect(find.text('47.19'), findsOneWidget); // Sun kashta

    await t.tap(find.text('Upagrahas'));
    await t.pumpAndSettle();
    expect(find.text('Ar 29°50′56″'), findsOneWidget); // Dhuma
    expect(find.text('Sg 15°32′02″'), findsOneWidget); // Gulika (BPHS)
  });

  testWidgets('Ashtakavarga: SAV, BAV chips, pindas', (t) async {
    await pump(t, const AshtakavargaView(input: input));
    expect(find.text('337'), findsOneWidget);
    expect(find.text('174'), findsOneWidget); // Sun yoga pinda
    await shot(t, 'ashtakavarga');
    expect(find.text('SAV chart (bindus per sign)'), findsOneWidget);
    await t.tap(find.text('Ve')); // the Venus BAV row selects its chart
    await t.pumpAndSettle();
    expect(find.text('BAV of Venus'), findsOneWidget);
    await t.tap(find.text('After reduction'));
    await t.pumpAndSettle();
    expect(find.text('BAV of Venus'), findsOneWidget);
    expect(find.text('SAV'), findsNothing); // the SAV row is for unreduced figures only
  });

  testWidgets('Jaimini: karakas (8 and 7), padas, special lagnas, chara dasha', (t) async {
    await pump(t, const JaiminiView(input: input));
    await shot(t, 'jaimini');
    expect(find.bySemanticsLabel(RegExp(r'^AK, Atmakaraka, Moon, Li ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^AmK, Amatyakaraka, Rahu, Cn ')), findsOneWidget); // 8 karakas
    expect(find.descendant(of: find.byType(KeyValueList), matching: find.text('Pisces')), findsOneWidget); // karakamsa
    await t.scrollUntilVisible(find.text('Sc 9°30′43″'), 300, scrollable: listScroll); // hora lagna
    await t.drag(listScroll, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(find.text('31-12-2083'), findsOneWidget); // chara dasha ends after 84 years (12 signs, jaimini.py)
    expect(find.text('Aquarius'), findsWidgets); // UL (a12)
    expect(find.text('A1 (AL)'), findsOneWidget);
    // F-14: the arudha chart at most 360 px, and it shows the karakas on a toggle; the karaka name is a tooltip
    final chart = find.byType(KundliChart);
    expect(t.getSize(chart).width, lessThanOrEqualTo(360));
    expect(find.text('Atmakaraka'), findsNothing); // the karaka's name is its tooltip, not a column
    final toggle = find.descendant(of: find.byType(SegmentedButton<bool>), matching: find.text('Karakas'));
    await t.ensureVisible(toggle);
    await t.pumpAndSettle();
    await t.tap(toggle);
    await t.pumpAndSettle();
    expect(t.widget<KundliChart>(chart).data.bodies.map((b) => b.abbr), containsAll(['AK', 'AmK', 'DK']));
    await t.drag(listScroll, const Offset(0, 5000)); // back to the top
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Karakas'));
    await t.pumpAndSettle();
    await t.tap(find.text('7').last);
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'^AmK, Amatyakaraka, Rahu, ')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^PK, Putrakaraka, ')), findsOneWidget);
  });

  testWidgets('Hindi: every view without English names', (t) async {
    for (final v in const [VargasView(input: input), StrengthView(input: input), AshtakavargaView(input: input),
        JaiminiView(input: input)]) {
      await pump(t, v, hindi: true);
      expect(latinWords(t), isEmpty, reason: '${v.runtimeType}');
    }
  });
}
