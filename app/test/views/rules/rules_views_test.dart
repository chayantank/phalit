// Widget tests on real bridge output (sample_*.json, written by `cargo test -- --ignored dump_samples` in app/rust).
// Goldens: `flutter test --update-goldens test/views/rules` writes test/goldens/views_rules_*.png.
import 'dart:convert';
import 'dart:io';

import 'package:app/src/rust/api/rules.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show ExternalLibrary;
import 'package:app/views/rules/matchmaking_view.dart';
import 'package:app/views/rules/rules_browser.dart';
import 'package:app/views/rules/rules_side_panel.dart';
import 'package:app/views/rules/rule_tile.dart';
import 'package:app/ui/ui.dart' show StatusTag;
import 'package:flutter/services.dart';
import 'package:app/views/rules/labels.dart' show bookIn, bookOf, refOf, ruleTitle;
import 'package:app/l10n/app_localizations_hi.dart';
import 'package:app/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';

List<RuleItem> loadRules() => [
      for (final r in jsonDecode(File('test/views/rules/sample_rules.json').readAsStringSync()) as List)
        RuleItem(
          id: r['id'],
          reading: r['reading'],
          name: r['name'],
          nameHi: r['name_hi'] ?? '',
          textHi: r['text_hi'] ?? '',
          hiDraft: r['hi_status'] != 'reviewed',
          group: r['group'],
          classical: r['classical'],
          primary: r['primary'],
          verified: r['verified'],
          sensitive: r['sensitive'],
          broad: r['broad'],
          partial: r['partial'],
          needs: List<String>.from(r['needs']),
          sources: [for (final s in r['sources']) RuleSource(book: s[0], reference: s[1])],
          text: r['text'],
          note: r['note'],
          status: RuleStatus.values.byName(r['status']),
          reason: r['reason'],
          planets: List<String>.from(r['planets']),
          houses: Uint8List.fromList(List<int>.from(r['houses'])),
        ),
    ];

MatchView loadMatch() {
  final m = jsonDecode(File('test/views/rules/sample_match.json').readAsStringSync());
  MoonInfo moon(List x) => MoonInfo(sign: x[0], nakshatra: x[1], pada: x[2]);
  ManglikInfo? man(List? x) => x == null
      ? null
      : ManglikInfo(house: x[0], inHouses: x[1], beneficRelief: List<String>.from(x[2]), present: x[3], variantNoLagna: x[4]);
  return MatchView(
    groomMoon: moon(m['moons'][0]),
    brideMoon: moon(m['moons'][1]),
    kootas: [
      for (final k in m['kootas'])
        KootaRow(id: k[0], groom: k[1], bride: k[2], points: k[3], max: k[4], source: k[5]),
    ],
    total: m['total'],
    auspicious: m['auspicious'],
    doshas: [for (final d in m['doshas']) DoshaRow(dosha: d[0], cancellation: d[1])],
    notes: List<String>.from(m['notes']),
    groomManglik: man(m['manglik'][0]),
    brideManglik: man(m['manglik'][1]),
    manglikCancelled: m['manglik_flags'][0],
    manglikDosha: m['manglik_flags'][1],
    dashakoota: [for (final d in m['dashakoota']) DashakootaRow(id: d[0], verdict: d[1], faultIgnored: d[2])],
    dashakootaAgreements: m['agreements'],
    dashakootaPass: m['pass'],
  );
}


void main() {
  final rules = loadRules();
  final fired = rules.where((r) => !r.reading && r.status == RuleStatus.fired).toList()..sort((a, b) => a.group.compareTo(b.group));

  testWidgets('browser: tabs, filters, search', (t) async {
    size(t, const Size(1100, 800));
    await t.pumpWidget(host(RulesBrowser(rules: rules)));
    final n = fired.length;
    expect(find.text('$n of $n shown'), findsOneWidget);
    // the yogas first: two lists, search and Filters over them, chips closed, no developer counts
    expect(find.byType(FilterChip), findsNothing);
    expect(find.textContaining('Catalogue'), findsNothing);
    expect(t.getTopLeft(find.byType(RuleTile).first).dy, lessThan(200));
    expect(find.text('Houses by whole sign (these methods count signs)'), findsOneWidget); // a caption, not a banner
    await t.tap(find.text('Filters'));
    await t.pump();

    // Hiding sensitive and broad drops exactly those rules.
    await t.tap(find.widgetWithText(FilterChip, 'Sensitive'));
    await t.tap(find.widgetWithText(FilterChip, 'Broad'));
    await t.pump();
    final plain = fired.where((r) => !r.sensitive && !r.broad).length;
    expect(find.text('$plain of $n shown'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'gaja');
    await t.pump();
    expect(find.text('Gaja Kesari Yoga'), fired.any((r) => r.name == 'Gaja Kesari Yoga') ? findsOneWidget : findsNothing);

    // "needs" rules are listed as not computable, with what they wait for.
    await t.enterText(find.byType(TextField), '');
    expect(find.text('Filters (2)'), findsOneWidget);
    await t.tap(find.byTooltip('List'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Not computable').last);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilterChip, 'Sensitive'));
    await t.tap(find.widgetWithText(FilterChip, 'Broad'));
    await t.pumpAndSettle();
    final waiting = rules.where((r) => r.status == RuleStatus.needs || r.status == RuleStatus.notComputable).length;
    expect(find.text('$waiting of $waiting shown'), findsOneWidget);
    expect(find.textContaining('needs '), findsWidgets);
  });

  testWidgets('browser: source filter, card with text, citations and text tags', (t) async {
    size(t, const Size(1100, 800));
    await t.pumpWidget(host(RulesBrowser(rules: rules)));
    final r = fired.first;
    expect(find.text(r.text), findsOneWidget);
    // the reader's citation: short book and reference, no remark in parentheses
    expect(find.textContaining('${bookOf(r.sources.first)} ${refOf(r.sources.first)}'), findsWidgets);
    // one tag at most per rule: "partial"; no scheme suffix in the titles
    expect(find.text('to confirm'), findsNothing);
    expect(find.text('unverified'), findsNothing);
    expect(find.descendant(of: find.byType(RuleTile), matching: find.byType(StatusTag)),
        findsNWidgets(find.byType(RuleTile).evaluate().where((e) => (e.widget as RuleTile).rule.partial).length));
    expect(find.textContaining('(PD '), findsNothing);
    await t.tap(find.text('Filters'));
    await t.pump();
    await t.tap(find.text('Source '));
    await t.pumpAndSettle();
    await t.tap(find.text('Brihat Parashara Hora Shastra').last);
    await t.pumpAndSettle();
    final bphs = fired.where((r) => r.sources.any((s) => bookOf(s) == 'Brihat Parashara Hora Shastra')).length;
    expect(find.text('$bphs of ${fired.length} shown'), findsOneWidget);
    // Tab reaches the controls.
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);
  });

  testWidgets('browser in Hindi: labels, groups and tags in Hindi, rule texts Hindi where present, with a draft notice', (t) async {
    size(t, const Size(1100, 800));
    await t.pumpWidget(host(RulesBrowser(rules: rules), hindi: true));
    expect(find.text('${fired.length} में से ${fired.length} दिखाए गए'), findsOneWidget);
    await t.tap(find.text('फ़िल्टर'));
    await t.pump();
    expect(find.widgetWithText(FilterChip, 'संवेदनशील'), findsOneWidget);
    expect(find.textContaining('शुभ ·'), findsOneWidget); // the "auspicious" group header
    expect(find.textContaining('अनुवाद समीक्षाधीन'), findsOneWidget); // once, one small line over the list
    expect(find.text('to confirm'), findsNothing);
    expect(find.text('Sensitive'), findsNothing);
  });

  test('citations name the book in Hindi where the app has the name; the verse stays', () {
    final hi = LHi(), en = LEn();
    expect(bookIn(hi, 'Phaladeepika 26.3'), 'फलदीपिका 26.3');
    expect(bookIn(hi, 'Brihat Parashara Hora Shastra 80.47'), 'बृहत् पाराशर होरा शास्त्र 80.47');
    expect(bookIn(hi, 'Brihat Jataka 19.1'), 'बृहज्जातक 19.1');
    expect(bookIn(hi, 'Muhurta Chintamani'), 'मुहूर्त चिंतामणि'); // the source filter: a book alone
    expect(bookIn(hi, 'B.V. Raman ch. XIX p. 91'), 'बी.वी. रमन अ. XIX पृ. 91');
    expect(bookIn(hi, 'B.V. Raman ch. XXII pp. 125-126'), 'बी.वी. रमन अ. XXII पृ. 125-126');
    expect(bookIn(hi, 'B.V. Raman ch. XIV p. 12 item 3'), 'बी.वी. रमन अ. XIV पृ. 12 क्र. 3');
    expect(bookIn(hi, 'Saravali 34.2'), 'सारावली 34.2');
    expect(bookIn(hi, 'Brihat Samhita 68.1-2'), 'बृहत् संहिता 68.1-2');
    expect(bookIn(hi, 'Jataka Parijata 7.10'), 'जातक पारिजात 7.10');
    expect(bookIn(hi, 'Laghu Parashari v.12-14 (ch.3)'), 'लघु पाराशरी श्लो.12-14 (अ.3)');
    expect(bookIn(hi, 'Adawal p. 94 (6.21)'), 'अदावल पृ. 94 (6.21)');
    expect(bookIn(hi, 'Brihat Parashara Hora Shastra (Mishra numbering) 32.13'),
        'बृहत् पाराशर होरा शास्त्र (मिश्र क्रमांकन) 32.13');
    expect(bookIn(en, 'B.V. Raman ch. XIX p. 91'), 'B.V. Raman ch. XIX p. 91');
    expect(bookIn(en, 'Laghu Parashari v.12-14 (ch.3)'), 'Laghu Parashari v.12-14 (ch.3)');
    expect(bookIn(en, 'Phaladeepika 26.3'), 'Phaladeepika 26.3');
  });

  testWidgets('matchmaking on a phone: the score and the kootas first, the charts after them', (t) async {
    size(t, const Size(412, 4000)); // tall: every part laid out
    await t.pumpWidget(host(MatchmakingView(
        match: loadMatch(), groomChart: const SizedBox(height: 300, child: Text('chart A')),
        brideChart: const SizedBox(height: 300, child: Text('chart B')))));
    final y = [for (final s in ['/ 36', 'Varna', 'chart A', 'chart B']) t.getTopLeft(find.textContaining(s).first).dy];
    expect(y, orderedEquals([...y]..sort()));
  });

  testWidgets('side panel lists present rules involving a planet or house', (t) async {
    size(t, const Size(420, 800));
    await t.pumpWidget(host(RulesSidePanel(rules: rules, planet: 'jupiter', onClose: () {})));
    final hits = RulesSidePanel.matching(rules, planet: 'jupiter');
    expect(hits, isNotEmpty);
    expect(hits.every((r) => r.status == RuleStatus.fired && r.planets.contains('jupiter')), isTrue);
    expect(find.text('Rules involving Jupiter'), findsOneWidget);
    await expectLater(find.byType(RulesSidePanel), matchesGoldenFile('../../goldens/views_rules_side_panel.png'));
    await t.pumpWidget(host(RulesSidePanel(rules: rules, house: 7), hindi: true));
    expect(find.text('भाव 7 से संबद्ध नियम'), findsOneWidget);
  });

  testWidgets('matchmaking: score unchanged by cancellations', (t) async {
    size(t, const Size(1200, 900));
    final m = loadMatch();
    await t.pumpWidget(host(MatchmakingView(match: m)));
    expect(find.text(MatchmakingView.pts(m.total)), findsOneWidget);
    expect(find.text('${MatchmakingView.pts(m.total)} / 36'), findsOneWidget);
    // the verdict in words under the score, not a pill; the koota table under the score
    final verdict = find.textContaining('${MatchmakingView.pts(m.total)} of 36');
    expect(verdict, findsOneWidget);
    expect(t.widget<Text>(verdict).style!.fontSize, 15);
    // the dashakoota pass/fail, and on the score card each dosha with whether it stands (this one is cancelled)
    expect(find.descendant(of: find.byType(MatchmakingView), matching: find.byType(StatusTag)), findsNWidgets(2));
    expect(find.descendant(of: find.byKey(const ValueKey('matchHero')), matching: find.text('Bhakoot dosha: cancelled')),
        findsOneWidget);
    expect(t.getTopLeft(find.text('Varna')).dy, lessThan(t.getTopLeft(find.text('Bhakoot dosha')).dy));
    expect(m.kootas.fold<double>(0, (a, k) => a + k.points), m.total);
    expect(find.text('Bhakoot dosha'), findsOneWidget);
    expect(find.text('cancelled: tara good both ways (Muhurta Chintamani 6.32)'), findsOneWidget);
    expect(find.textContaining('Source: Muhurta Chintamani 6.21-34'), findsOneWidget); // one footnote, no source column
    expect(find.text('MC 6.23'), findsNothing);
    expect(find.text('7 of 10 agree (5 needed).'), findsOneWidget);
    await expectLater(find.byType(MatchmakingView), matchesGoldenFile('../../goldens/views_rules_matchmaking.png'));
  });

  testWidgets('matchmaking in Hindi: koota values and names from the glossary', (t) async {
    size(t, const Size(1200, 900));
    await t.pumpWidget(host(MatchmakingView(match: loadMatch()), hindi: true));
    for (final s in ['क्षत्रिय', 'ब्राह्मण', 'श्वान', 'मार्जार', 'राक्षस', 'भकूट दोष', 'मूल', 'आश्लेषा']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    expect(find.text('Bhakoot dosha'), findsNothing);
  });

  test('titles leave the scheme to Source', () {
    final r = loadRules().first;
    RuleItem named(String n) => RuleItem(id: r.id, reading: false, name: n, nameHi: '', textHi: '', hiDraft: false,
        group: r.group, classical: true, primary: true, verified: true, sensitive: false, broad: false, partial: false,
        needs: const [], sources: const [], text: '', note: null, status: r.status, reason: '', planets: const [],
        houses: Uint8List(0));
    expect(ruleTitle(LEn(), named('Khyati Yoga (PD twelve-bhava scheme, house 10)'), false), 'Khyati Yoga (house 10)');
    expect(ruleTitle(LEn(), named('Gaja Kesari Yoga'), false), 'Gaja Kesari Yoga');
  });

  testWidgets('partner type-ahead', (t) async {
    String? picked;
    await t.pumpWidget(host(MatchPartnerPicker(
        charts: const {'a': 'Priya Sharma', 'b': 'Rohan Mehta'}, value: null, onChanged: (v) => picked = v)));
    await t.enterText(find.byType(TextField), 'pri');
    await t.pumpAndSettle();
    expect(find.text('Rohan Mehta'), findsNothing);
    await t.tap(find.text('Priya Sharma').last);
    expect(picked, 'a');
  });

  testWidgets('screenshot: browser light and dark', (t) async {
    size(t, const Size(1100, 760));
    await t.pumpWidget(host(RulesBrowser(rules: rules)));
    await expectLater(find.byType(RulesBrowser), matchesGoldenFile('../../goldens/views_rules_browser.png'));
    await t.pumpWidget(host(RulesBrowser(rules: rules), b: Brightness.dark));
    await t.pumpAndSettle();
    await expectLater(find.byType(RulesBrowser), matchesGoldenFile('../../goldens/views_rules_browser_dark.png'));
  });

  testWidgets('screenshots', skip: !shots, (t) async {
    final m = loadMatch();
    for (final (b, hi) in variants) {
      size(t, const Size(1440, 900));
      for (final (name, w) in [
        ('browser', RulesBrowser(key: UniqueKey(), rules: rules)),
        ('matchmaking', MatchmakingView(key: UniqueKey(), match: m, groomName: 'Ramesh Kumar', brideName: 'Priya Sharma')),
      ]) {
        await t.pumpWidget(host(w, b: b, hindi: hi));
        await saveShot(t, 'views_rules_${name}_${tag(b, hi)}');
      }
      size(t, const Size(420, 900));
      await t.pumpWidget(host(RulesSidePanel(key: UniqueKey(), rules: rules, planet: 'jupiter', onClose: () {}), b: b, hindi: hi));
      await saveShot(t, 'views_rules_side_panel_${tag(b, hi)}');
    }
    size(t, const Size(700, 900));
    await t.pumpWidget(host(MatchmakingView(key: UniqueKey(), match: m)));
    await saveShot(t, 'views_rules_matchmaking_halfwidth');
  });

  group('real engine', () {
    setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

    testWidgets('match screen: a spinner first, then both charts round the score; ayanamsa named in Hindi', (t) async {
      size(t, const Size(1440, 900));
      const a = Birth(year: 1984, month: 3, day: 12, hourUt: 1.1667, lat: 18.52, lon: 73.86);
      const b = Birth(year: 1987, month: 8, day: 2, hourUt: 9.5, lat: 26.91, lon: 75.79);
      await t.pumpWidget(host(
          const MatchmakingScreen(groom: a, bride: b, groomChart: Text('chart A'), brideChart: Text('chart B')),
          hindi: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('मिलान की गणना हो रही है…'), findsOneWidget);
      expect(find.text('लाहिड़ी'), findsOneWidget); // not "lahiri"
      await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final x = [for (final s in ['chart A', '/ 36', 'chart B']) t.getCenter(find.textContaining(s).first).dx];
      expect(x[0] < x[1] && x[1] < x[2], isTrue, reason: 'groom chart · score · bride chart in one row');
    });
  });
}
