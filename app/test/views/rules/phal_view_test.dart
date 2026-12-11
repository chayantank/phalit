// The Phal tab of the rules browser on real bridge output (sample_phal.json, written by
// `cargo test -- --ignored dump_phal_sample` in app/rust: the report's synthetic test chart).
// Review screenshots: PHAL_SHOTS=<dir> flutter test test/views/rules/phal_view_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/src/rust/api/rules.dart';
import 'package:app/views/rules/phal_view.dart';
import 'package:app/views/rules/rules_browser.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';
import 'rules_views_test.dart' show loadRules;

List<PhalGroup> loadPhal() {
  PhalReading r(Map m) => PhalReading(
    id: m['id'],
    topic: m['topic'],
    text: m['text'],
    textHi: m['textHi'],
    hiDraft: m['hiDraft'],
    sensitive: m['sensitive'],
    sources: List<String>.from(m['sources']),
    tone: m['tone'],
    reason: m['reason'],
    reasonHi: m['reasonHi'],
  );
  return [
    for (final g in jsonDecode(File('test/views/rules/sample_phal.json').readAsStringSync()) as List)
      PhalGroup(
        kind: g['kind'],
        planet: g['planet'],
        maha: g['maha'],
        house: g['house'],
        sign: g['sign'],
        lordHouse: g['lordHouse'],
        nakshatra: g['nakshatra'],
        pada: g['pada'],
        startJd: g['startJd'],
        endJd: g['endJd'],
        current: g['current'],
        intro: g['intro'] == null ? null : r(g['intro']),
        readings: [for (final x in g['readings']) r(x)],
        more: 0,
      ),
  ];
}

Widget browser(List<PhalGroup> g) => RulesBrowser(
  rules: loadRules(),
  phal: PhalView(groups: g, date: (jd) => 'JD ${jd.toStringAsFixed(1)} IST'),
);

final _shots = Platform.environment['PHAL_SHOTS'];

Future<void> shot(WidgetTester t, String name) async {
  if (_shots == null) return;
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  final groups = loadPhal();
  final sun = groups.firstWhere((g) => g.kind == 'planet' && g.planet == 'sun');
  final sensitive = groups.expand((g) => g.readings).firstWhere((r) => r.sensitive);

  testWidgets('the Phal tab shows the readings grouped, sources under each, sensitive ones hidden by the chip', (
    t,
  ) async {
    size(t, const Size(1280, 800));
    await t.pumpWidget(host(browser(groups)));
    await t.tap(find.text('Phal'));
    await t.pumpAndSettle();
    expect(find.byType(PhalView), findsOneWidget);
    expect(find.text('Gemini ascendant'), findsOneWidget);
    expect(find.text('Sun in the 7th house, in Sagittarius'), findsOneWidget);
    expect(find.text('Janma nakshatra'), findsOneWidget);
    expect(find.text('Moon in Swati, pada 4'), findsOneWidget);
    expect(find.text(sun.readings.first.text), findsOneWidget);
    expect(find.text(sun.readings.first.sources.join(' · ')), findsWidgets);
    await shot(t, 'app_phal_1280_en');
    await t.scrollUntilVisible(find.text(sensitive.text), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text(sensitive.text), findsOneWidget);
    await t.tap(find.widgetWithText(FilterChip, 'Sensitive'));
    await t.pumpAndSettle();
    expect(find.text(sensitive.text), findsNothing);
    // the running antardasha is marked
    await t.scrollUntilVisible(find.text('Now'), 400, scrollable: find.byType(Scrollable).last);
    expect(find.text('Now'), findsOneWidget);
    // the transits at the time cursor: their section, slow planets first, each until it leaves its sign
    final saturn = groups.firstWhere((g) => g.kind == 'gochar');
    expect(saturn.planet, 'saturn');
    await t.scrollUntilVisible(find.textContaining('Saturn · until'), 400, scrollable: find.byType(Scrollable).last);
    expect(find.text('Saturn · until JD ${saturn.endJd.toStringAsFixed(1)} IST'), findsOneWidget);
    expect(find.text('Current transits on JD ${saturn.startJd.toStringAsFixed(1)} IST'), findsOneWidget);
    expect(find.textContaining('In this chart: Saturn transits'), findsOneWidget);
    await shot(t, 'app_phal_1280_en_gochar');
  });

  testWidgets('readings grouped by tone, the chart facts first, the both-sides word only where both groups fire', (
    t,
  ) async {
    PhalReading x(String id, String tone, [String reason = '']) => PhalReading(
      id: id,
      topic: 'general',
      text: 'text $id',
      textHi: 'पाठ $id',
      hiDraft: true,
      sensitive: false,
      sources: const ['BPHS 1.1'],
      tone: tone,
      reason: reason,
      reasonHi: '',
    );
    PhalGroup g(String planet, List<PhalReading> rs) => PhalGroup(
      more: 0,
      kind: 'planet',
      planet: planet,
      maha: '',
      house: 1,
      sign: 0,
      lordHouse: 0,
      nakshatra: 0,
      pada: 0,
      startJd: 0,
      endJd: 0,
      current: false,
      readings: rs,
    );
    size(t, const Size(1280, 800));
    await t.pumpWidget(
      host(
        PhalView(
          groups: [
            g('sun', [
              x('a', 'mixed'),
              x('b', 'favourable', 'Saturn is debilitated in Aries'),
              x('c', 'challenging'),
              x('t', 'timing'),
            ]),
            g('moon', [x('d', 'favourable')]),
          ],
          date: (_) => '',
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('What supports'), findsNWidgets(2));
    expect(find.text('What to watch'), findsOneWidget);
    expect(find.text('Timing'), findsOneWidget);
    expect(find.textContaining('both pictures'), findsOneWidget);
    expect(find.text('In this chart: Saturn is debilitated in Aries'), findsOneWidget);
    // the first heading's order: general, supports, watch, the both-sides word, timing
    double y(Finder f) => t.getTopLeft(f.first).dy;
    final ys = [
      for (final s in ['text a', 'What supports', 'text b', 'What to watch', 'text c']) y(find.text(s)),
      y(find.textContaining('both pictures')),
      y(find.text('Timing')),
      y(find.text('text t')),
    ];
    expect(ys, orderedEquals([...ys]..sort()));
  });

  testWidgets('Hindi: the Hindi drafts, said once, and Hindi headings', (t) async {
    size(t, const Size(1280, 800));
    await t.pumpWidget(host(browser(groups), hindi: true));
    await t.tap(find.text('फलादेश'));
    await t.pumpAndSettle();
    expect(find.text(sun.readings.first.textHi), findsOneWidget);
    expect(find.textContaining('अनुवाद समीक्षाधीन'), findsOneWidget); // one small line, not per reading
    expect(find.textContaining('फलदीपिका'), findsWidgets); // the sources' books in Hindi
    expect(find.text('सूर्य: सप्तम भाव में, धनु राशि में'), findsOneWidget);
    expect(find.text('चंद्र स्वाति नक्षत्र में, चरण 4'), findsOneWidget);
    await shot(t, 'app_phal_1280_hi');
    await t.scrollUntilVisible(find.textContaining('शनि ·'), 400, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('को वर्तमान गोचर'), findsOneWidget);
    await shot(t, 'app_phal_1280_hi_gochar');
  });

  testWidgets('phone width: the readings wrap, nothing overflows', (t) async {
    for (final hindi in [false, true]) {
      size(t, const Size(360, 800));
      await t.pumpWidget(const SizedBox()); // a fresh browser per language
      await t.pumpWidget(host(browser(groups), hindi: hindi));
      await t.tap(find.text(hindi ? 'फलादेश' : 'Phal'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await shot(t, 'app_phal_360_${hindi ? 'hi' : 'en'}');
      await t.scrollUntilVisible(find.text(hindi ? 'अभी' : 'Now'), 500, scrollable: find.byType(Scrollable).last);
      await shot(t, 'app_phal_360_${hindi ? 'hi' : 'en'}_dasha');
      await t.scrollUntilVisible(find.textContaining(hindi ? 'शनि ·' : 'Saturn ·'), 500, scrollable: find.byType(Scrollable).last);
      expect(t.takeException(), isNull);
      // the sensitive chip and the notice scrolled away with the readings
      expect(find.byType(FilterChip).hitTestable(), findsNothing);
      await shot(t, 'app_phal_360_${hindi ? 'hi' : 'en'}_gochar');
    }
  });
}
