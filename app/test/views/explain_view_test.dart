// "कुंडली समझें" (views/explain) on real bridge output for four charts: the sections in order, every reading from the
// content with no sensitive or child-sex text unless asked, the doshas as the engine computes them, basic vs pro,
// show-to-client, and the समझें tab on the phone. Needs the host library (see test/views/time_views_test.dart).
// Screenshots: SHOTS=1 flutter test test/views/explain_view_test.dart (build/screenshots/explain_*.png).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/mobile/mobile_shell.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/present.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/api/rules.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:app/views/explain/explain_host.dart';
import 'package:app/views/explain/explain_view.dart';
import 'package:app/views/rules/labels.dart' show bookIn;
import 'package:app/views/slow.dart' show Slow;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_engine.dart';
import '../settle.dart';

/// The fake engine with the real chart computation (the page's dasha and degrees agree with its readings).
class _Engine extends FakeEngine {
  @override
  k.ChartView compute(double jdUt, double lat, double lon,
          {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) =>
      k.compute(jdUt: jdUt, lat: lat, lon: lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
}

ChartRecord _rec(String name, String local, int offset, double lat, double lon, String place) => ChartRecord(
  name: name, sex: 'm', birthLocal: local, placeName: place, lat: lat, lon: lon, country: 'IN', tzZone: 'Asia/Kolkata',
  tzChoice: {'label': 'IST', 'source_rule': 'iana:Asia/Kolkata', 'offset': offset}, utcOffsetS: offset,
  jdUt: jdFromUtc(DateTime.parse('${local}Z').subtract(Duration(seconds: offset))), profileId: 'parashari_lahiri',
);

/// The test fixtures: the app's sample chart, the import fixtures' Bangalore and Delhi births (Delhi: past the
/// 120-year dasha cycle), a Manglik birth from the bridge's match fixtures, and the plan's mock-up chart.
final charts = [
  sampleChart(),
  _rec('Sample Native', '2001-06-15T10:45:00', 19800, 12.9833, 77.5833, 'Bangalore'),
  _rec('Delhi LMT', '1901-09-22T05:45:00', 19800, 28.6139, 77.209, 'New Delhi'),
  _rec('Manglik', '2016-10-02T10:43:54', 0, 23.6759, 156.9197, 'Pacific'),
  _rec('Suresh Patidar', '1978-07-14T05:45:00', 19800, 22.7196, 75.8577, 'Indore'),
];

final _cursor = DateTime.utc(2026, 12, 11, 6, 30);
final _shots = Platform.environment['SHOTS'] == '1';

Future<void> _shot(WidgetTester t, String name) async {
  if (!_shots) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/screenshots/explain_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

final opened = <ViewId>[];

/// The page alone; [tall]: high enough that every section is built.
Future<ExplainView> _page(WidgetTester t, ChartRecord r,
    {bool pro = true, bool hindi = false, Brightness b = Brightness.light, double text = 1, bool tall = true}) async {
  t.view.physicalSize = Size(360, tall ? 9000 : 740);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  opened.clear();
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(b, hindi: hindi),
    locale: Locale(hindi ? 'hi' : 'en'),
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
    home: Scaffold(body: explainView(Focused(OpenChart(r), _Engine(), _cursor), pro: pro, open: opened.add)),
  ));
  await settleAll(t);
  return t.widget<ExplainView>(find.byType(ExplainView));
}

/// Every string on screen.
List<String> _texts(WidgetTester t) => [
  for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? w.textSpan?.toPlainText() ?? '',
  for (final w in t.widgetList<RichText>(find.byType(RichText))) w.text.toPlainText(),
];

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  test('the child-sex guard', () {
    PhalReading r(String text, {String hi = '', bool sensitive = false, String topic = 'career'}) => PhalReading(
      id: 'x', topic: topic, text: text, textHi: hi, hiDraft: true, sensitive: sensitive, sources: const [], tone: 'neutral',
      reason: '', reasonHi: '');
    expect(showable(r('Gains, and the birth of a son.'), sensitive: true), isFalse);
    expect(showable(r('Daughters are indicated.'), sensitive: true), isFalse);
    expect(showable(r('x', hi: 'धन और पुत्र-प्राप्ति'), sensitive: true), isFalse);
    expect(showable(r('x', hi: 'कन्याओं का संकेत'), sensitive: true), isFalse);
    expect(showable(r('A person of reason and sound judgement.'), sensitive: false), isTrue);
    expect(showable(r('Lagna in Virgo', hi: 'कन्या लग्न'), sensitive: false), isTrue);
    expect(showable(r('x', sensitive: true), sensitive: false), isFalse);
    expect(showable(r('x', topic: 'longevity'), sensitive: false), isFalse);
  });

  final outcomes = <String, int>{};
  for (final c in charts) {
    for (final hindi in [false, true]) {
      testWidgets('${c.name} ${hindi ? 'hi' : 'en'}: sections in order, from the content, nothing sensitive', (t) async {
        final v = await _page(t, c, hindi: hindi);
        final l = L.of(t.element(find.byType(ExplainView)));
        final d = v.data;
        // the six sections, then the disclaimer, top to bottom
        final ys = [
          for (final id in ['who', 'dasha', 'dosha', 'yogas', 'now', 'areas'])
            t.getTopLeft(find.byKey(ValueKey('explain_$id'))).dy,
          t.getTopLeft(find.byKey(const ValueKey('explainDisclaimer'))).dy,
        ];
        expect([...ys]..sort(), ys);
        final shown = _texts(t).join('\n');
        String txt(PhalReading r) => hindi ? r.textHi : r.text;
        // every reading on the page is a content reading; none sensitive, longevity or naming a child's sex
        final all = {for (final g in d.full) ...g.readings, for (final g in d.full) ?g.intro};
        final onPage = [for (final r in all) if (shown.contains(txt(r))) r];
        expect(onPage, isNotEmpty);
        for (final r in onPage) {
          expect(showable(r, sensitive: false), isTrue, reason: r.id);
        }
        for (final r in all.where((r) => !showable(r, sensitive: false))) {
          expect(shown.contains(txt(r)), isFalse, reason: r.id);
        }
        // who you are: the lagna's own reading
        final lagna = d.full.firstWhere((g) => g.kind == 'lagna');
        expect(perKind([...lagna.readings.where((r) => showable(r, sensitive: false))]).every((r) => shown.contains(txt(r))), isTrue);
        // the dasha: the running maha and antar by name, with the content's readings
        final maha = d.full.where((g) => g.kind == 'maha').firstOrNull;
        final t2 = Terms.of(t.element(find.byType(ExplainView)));
        if (maha == null) {
          expect(shown, contains(l.outsideCycle)); // born 1901: past the 120 years
        } else {
          expect(shown, contains(t2.planet(maha.planet)));
          expect(v.dasha.first.lord, maha.planet, reason: 'the shell dasha and the readings agree');
        }
        // Manglik as the engine says, the line capitalised; relieved in the tag and the line alike
        final m = d.manglik!;
        String cap(String s) => s[0].toUpperCase() + s.substring(1);
        expect(
          shown,
          contains(cap(m.present
              ? l.rulesManglikYes(m.house)
              : m.inHouses
                  ? l.rulesManglikRelieved(m.house, '').split(';').first
                  : l.rulesManglikNo(m.house))),
        );
        if (m.inHouses && !m.present) expect(shown, contains(l.rfRelieved));
        if (m.present) expect(shown, contains('${l.matchmaking}: ${l.rulesManglikBoth}')); // not folded
        // Kemadruma and Kala Sarpa: their content text; Kala Sarpa always with the modern label
        RuleItem rule(String id) => d.rules.firstWhere((r) => r.id == id);
        expect(shown, contains(hindi ? rule('kemadruma').textHi : rule('kemadruma').text));
        // ... and this chart's 2nd and 12th from the Moon, as the rule reads them (none there: Kemadruma)
        int sign(String id) => v.rows.firstWhere((p) => p.name == id).sign;
        final mo = sign('moon');
        List<String> at(int d) => [
          for (final p in ['mars', 'mercury', 'jupiter', 'venus', 'saturn']) if (sign(p) == (mo + d) % 12) t2.planet(p),
        ];
        String side(int d) => at(d).isEmpty ? l.exfKemaNone : at(d).join(', ');
        int house(int d) => (mo + d - sign('lagna')) % 12 + 1;
        expect(
            shown,
            contains(at(1).isEmpty && at(11).isEmpty
                ? l.exfKemaEmpty(house(1), house(11))
                : l.exfKemaHouses(house(1), side(1), house(11), side(11))));
        expect(at(1).isEmpty && at(11).isEmpty, rule('kemadruma').status == RuleStatus.fired);
        // the dasha card: one reading of each kind, after the filter
        if (maha != null) {
          final ok = [...maha.readings.where((r) => showable(r, sensitive: false))];
          final cut = perKind(ok, 1);
          expect(cut.every((r) => shown.contains(txt(r))), isTrue);
          for (final r in ok.where((r) => !cut.contains(r))) {
            expect(shown.contains(txt(r)), isFalse, reason: r.id);
          }
        }
        // Rahu and Ketu under "now", from their cited gochar readings
        for (final p in ['rahu', 'ketu']) {
          final g = d.full.firstWhere((g) => g.kind == 'gochar' && g.planet == p);
          expect(shown, contains(l.undFromMoon(t2.planet(p), g.house, t2.sign(g.sign))));
          final first = g.readings.where((r) => showable(r, sensitive: false)).firstOrNull;
          if (first != null) expect(shown, contains(txt(first)));
        }
        // a certain birth time: no caution
        expect(find.byKey(const ValueKey('explainUncertain')), findsNothing);
        expect(shown, contains(l.undModernBelief));
        // Sade Sati: its phase as the transit tables name it
        final sat = d.full.firstWhere((g) => g.kind == 'gochar' && g.planet == 'saturn');
        final phase = {12: l.timeSadeSati1, 1: l.timeSadeSati2, 2: l.timeSadeSati3}[sat.house];
        if (phase != null) expect(shown, contains(phase));
        // Sade Sati's next start (or its end while it runs), from the transits
        if (d.sadeSatiChange case final jd?) {
          expect(shown, contains(phase == null ? l.exfSadeSatiNext(v.date(jd)) : l.exfSadeSatiEnds(v.date(jd))));
        }
        // key yogas: only present, non-sensitive ones from the list
        for (final r in d.rules.where((r) => keyYogas.contains(r.id))) {
          final name = hindi && r.nameHi.isNotEmpty ? r.nameHi : r.name;
          if (r.status != RuleStatus.fired || r.sensitive) expect(shown.contains(name), isFalse, reason: r.id);
        }
        if (!hindi) {
          String key(String k, bool v) => '$k ${v ? 'yes' : 'no'}';
          outcomes.update(key('manglik', m.present), (n) => n + 1, ifAbsent: () => 1);
          outcomes.update(key('kemadruma', rule('kemadruma').status == RuleStatus.fired), (n) => n + 1, ifAbsent: () => 1);
          outcomes.update(key('kala_sarpa', rule('kala_sarpa').status == RuleStatus.fired), (n) => n + 1, ifAbsent: () => 1);
          outcomes.update(key('sade_sati', phase != null), (n) => n + 1, ifAbsent: () => 1);
        }
        expect(t.takeException(), isNull);
      });
    }
  }

  test('the charts show a dosha both present and absent', () {
    // ignore: avoid_print
    print('explain outcomes: $outcomes');
    expect(outcomes['manglik yes'], isNotNull);
    expect(outcomes['manglik no'], isNotNull);
  });

  testWidgets('pro: technical lines and links shown, sensitive behind its chip (off)', (t) async {
    final v = await _page(t, charts.first);
    final l = L.of(t.element(find.byType(ExplainView)));
    expect(find.text(l.undDetails), findsNothing);
    final h1 = v.data.full.firstWhere((g) => g.kind == 'house' && g.house == 1);
    final t2 = Terms.of(t.element(find.byType(ExplainView)));
    expect(find.text(l.undLagnaLord(t2.planet(h1.planet), h1.lordHouse)), findsOneWidget);
    expect(find.text('${l.matchmaking}: ${l.rulesManglikBoth}'), findsOneWidget);
    final chip = t.widget<FilterChip>(find.byKey(const ValueKey('explainSensitive')));
    expect(chip.selected, isFalse);
    await t.tap(find.byKey(const ValueKey('explainLink_dasha')));
    expect(opened, [ViewId.dasha]);
  });

  testWidgets('basic: technical detail folded behind विवरण, no links, no chip, no show-to-client', (t) async {
    final v = await _page(t, charts.first, pro: false, hindi: true);
    final l = L.of(t.element(find.byType(ExplainView)));
    final t2 = Terms.of(t.element(find.byType(ExplainView)));
    final h1 = v.data.full.firstWhere((g) => g.kind == 'house' && g.house == 1);
    final lord = l.undLagnaLord(t2.planet(h1.planet), h1.lordHouse);
    expect(find.text(lord), findsNothing);
    expect(find.text(l.undDetails), findsWidgets);
    expect(find.byKey(const ValueKey('explainSensitive')), findsNothing);
    expect(find.byKey(const ValueKey('explainShowClient')), findsNothing);
    expect(find.byKey(const ValueKey('explainLink_dasha')), findsNothing);
    // the running dasha in plain words, not the "›" chain
    final maha = v.data.full.firstWhere((g) => g.kind == 'maha');
    final antar = v.data.full.firstWhere((g) => g.kind == 'antar' && g.current);
    expect(find.text(l.exfDashaPlain(t2.planet(maha.planet), t2.planet(antar.planet))), findsOneWidget);
    await t.tap(find.text(l.undDetails).first);
    await t.pumpAndSettle();
    expect(find.text(lord), findsOneWidget);
    // sources stay as one small grey line
    final lagna = v.data.full.firstWhere((g) => g.kind == 'lagna');
    expect(_texts(t).join('\n'), contains(bookIn(l, lagna.readings.first.sources.first)));
  });

  test('uncertain birth time: the lowest grades only', () {
    expect([for (final g in [null, 'AA', 'A', 'B', 'C', 'DD']) uncertainTime(g)], [false, false, false, false, true, true]);
  });

  for (final grade in ['C', 'DD', 'B']) {
    testWidgets('birth time graded $grade: ${grade == 'B' ? 'no caution' : 'a caution by the lagna and the Manglik verdict'}',
        (t) async {
      await _page(t, sampleChart()..accuracy = grade, hindi: true);
      final l = L.of(t.element(find.byType(ExplainView)));
      final cautions = find.byKey(const ValueKey('explainUncertain'));
      if (grade == 'B') return expect(cautions, findsNothing);
      expect(cautions, findsNWidgets(2));
      expect(l.exfUncertainTime, 'जन्म समय अनिश्चित है; लग्न पर आधारित बातें बदल सकती हैं।');
      // one in आप कौन हैं (the lagna), one in दोष (Manglik); nothing hidden
      for (final (i, id) in [(0, 'who'), (1, 'dosha')]) {
        expect(find.descendant(of: find.byKey(ValueKey('explain_$id')), matching: cautions.at(i)), findsOneWidget);
      }
      expect(_texts(t).join('\n'), contains(l.lagna)); // the lagna still shown
    });
  }

  testWidgets('desktop Present mode: key facts, or the page as a client sees it', (t) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final f = Focused(OpenChart(charts.last..accuracy = 'C'), _Engine(), _cursor);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.dark, hindi: true),
      locale: const Locale('hi'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: PresentView(f, onExit: () {})),
    ));
    await settleAll(t);
    expect(find.byType(ExplainView), findsNothing);
    await t.tap(find.text('समझें'));
    await settleAll(t);
    final v = t.widget<ExplainView>(find.byType(ExplainView));
    expect((v.client, v.framed, v.uncertain), (true, false, true));
    expect(find.byKey(const ValueKey('explainExit')), findsNothing); // Present's own header, not the client page's
    expect(find.byKey(const ValueKey('explainShowClient')), findsNothing);
    expect(find.byKey(const ValueKey('explainUncertain')), findsWidgets);
    expect(Theme.of(t.element(find.byKey(const ValueKey('explainList')))).brightness, Brightness.light);
    await _shot(t, 'present');
    charts.last.accuracy = null;
    expect(t.takeException(), isNull);
  });

  testWidgets('show to client: light, large, no technical lines, sensitive off, exit', (t) async {
    final v = await _page(t, charts.first, b: Brightness.dark, hindi: true);
    // the astrologer turned sensitive on: the client page still leaves them out
    await t.tap(find.byKey(const ValueKey('explainSensitive')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('explainShowClient')));
    await t.pumpAndSettle();
    final page = find.byWidgetPredicate((w) => w is ExplainView && w.client);
    expect(page, findsOneWidget);
    final e = t.element(find.descendant(of: page, matching: find.byKey(const ValueKey('explainList'))));
    final l = L.of(e);
    expect(Theme.of(e).brightness, Brightness.light);
    expect(MediaQuery.textScalerOf(e).scale(10), closeTo(15, .01));
    for (final k in ['explainSensitive', 'explainShowClient', 'explainLink_dasha', 'explainLink_match']) {
      expect(find.descendant(of: page, matching: find.byKey(ValueKey(k))), findsNothing, reason: k);
    }
    expect(find.descendant(of: page, matching: find.text(l.undDetails)), findsNothing);
    expect(find.descendant(of: page, matching: find.text('${l.matchmaking}: ${l.rulesManglikBoth}')), findsNothing);
    final shown = [
      for (final w in t.widgetList<Text>(find.descendant(of: page, matching: find.byType(Text)))) w.data ?? '',
    ].join('\n');
    for (final g in v.data.full) {
      for (final r in g.readings.where((r) => r.sensitive)) {
        expect(shown.contains(r.textHi), isFalse, reason: r.id);
      }
    }
    await t.tap(find.byKey(const ValueKey('explainExit')));
    await t.pumpAndSettle();
    expect(page, findsNothing);
  });

  testWidgets('life areas: two of each kind, "+n और" opens the rest', (t) async {
    final v = await _page(t, charts.first);
    await t.tap(find.byKey(const ValueKey('explainArea_career')));
    await t.pumpAndSettle();
    final more = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('explainMore_Career'));
    if (more.evaluate().isNotEmpty) {
      await t.tap(more);
      await t.pumpAndSettle();
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    }
    expect(v.data.full.any((g) => perKind(g.readings).length < g.readings.length), isTrue);
  });

  testWidgets('the two-per-kind cut comes after the sensitive filter: a heading led by sensitive readings', (t) async {
    final v = await _page(t, charts.first);
    PhalReading r(String id, {bool sensitive = false}) => PhalReading(id: id, topic: 'general', text: 'Text $id',
        textHi: '', hiDraft: true, sensitive: sensitive, sources: const [], tone: 'neutral', reason: '', reasonHi: '');
    final full = [
      for (final g in v.data.full)
        g.kind != 'lagna' ? g : PhalGroup(kind: g.kind, planet: g.planet, maha: g.maha, house: g.house, sign: g.sign,
            lordHouse: g.lordHouse, nakshatra: g.nakshatra, pada: g.pada, startJd: g.startJd, endJd: g.endJd,
            current: g.current, more: 0,
            readings: [r('s1', sensitive: true), r('s2', sensitive: true), r('a'), r('b'), r('c')]),
    ];
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: ExplainView(data: ExplainData(full: full, rules: v.data.rules, manglik: v.data.manglik), date: (_) => '')),
    ));
    await t.pumpAndSettle();
    final l = L.of(t.element(find.byType(ExplainView)));
    expect([for (final id in ['s1', 's2', 'a', 'b', 'c']) find.text('Text $id').evaluate().length], [0, 0, 1, 1, 0]);
    final more = find.byWidgetPredicate((w) => '${w.key}'.contains('explainMore_${l.lagna}'));
    expect(find.descendant(of: more, matching: find.text('${l.undMore(1)} ›')), findsOneWidget);
  });

  testWidgets('the page is computed for the day: a minute\'s tick of the cursor does not recompute it', (t) async {
    await _page(t, charts.first);
    final f = Focused(OpenChart(charts.first), _Engine(), _cursor.add(const Duration(minutes: 1)));
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: explainView(f, pro: true)),
    ));
    expect(Slow.busy, isFalse);
    expect(find.byType(ExplainView), findsOneWidget);
  });

  testWidgets('Manglik relieved: "Relieved" as the tag and the capitalised line, in सामान्य too', (t) async {
    final v = await _page(t, charts.first, pro: false);
    const m = ManglikInfo(house: 7, inHouses: true, beneficRelief: ['jupiter'], present: false, variantNoLagna: true);
    t.view.physicalSize = const Size(360, 740);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(
          body: ExplainView(
              pro: false, data: ExplainData(full: v.data.full, rules: v.data.rules, manglik: m), date: (_) => '')),
    ));
    await t.pumpAndSettle();
    final l = L.of(t.element(find.byType(ExplainView)));
    await t.scrollUntilVisible(find.text(l.rfRelieved), 300);
    await t.drag(find.byType(Scrollable).first, const Offset(0, 200));
    await t.pumpAndSettle();
    expect(find.text(l.rfRelieved), findsOneWidget);
    expect(find.text('Relieved (Mars in house 7; Jupiter aspect or join it)'), findsOneWidget);
    await _shot(t, 'manglik_relieved');
  });

  // the phone: समझें second on the bar, the page under it
  testWidgets('phone: the समझें tab', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final d = ChartDb.memory()..save(sampleChart());
    await t.pumpWidget(KundliApp(settings: AppSettings(d)..language = 'hi', engine: _Engine(), dbPath: ':memory:'));
    await t.pumpAndSettle();
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    ws.openChart(ws.db.list().first);
    await settleAll(t);
    final bar = t.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations.length, 5);
    await t.tap(find.text('समझें'));
    await settleAll(t);
    expect(t.state<MobileShellState>(find.byType(MobileShell)).tab, 1);
    expect(find.byType(ExplainView), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('phone, ज्योतिषी: a recent row\'s समझें opens the kundli on समझें', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final d = ChartDb.memory()..save(sampleChart());
    await t.pumpWidget(KundliApp(settings: AppSettings(d)..language = 'hi', engine: _Engine(), dbPath: ':memory:'));
    await t.pumpAndSettle();
    final id = d.list().first.id;
    await t.tap(find.byKey(ValueKey('homeExplain_$id')).first);
    await settleAll(t);
    expect(t.state<MobileShellState>(find.byType(MobileShell)).tab, 1);
    expect(find.byType(ExplainView), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('phone, सामान्य: कुंडली · समझें · और; a kundli opened from home lands on समझें, folded', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final d = ChartDb.memory()..save(sampleChart());
    await t.pumpWidget(KundliApp(
        settings: AppSettings(d)
          ..language = 'hi'
          ..mode = AppMode.basic,
        engine: _Engine(),
        dbPath: ':memory:'));
    await t.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => '${w.key}'.contains('homeExplain_')), findsNothing); // ज्योतिषी only
    await t.tap(find.text('Ramesh Kumar').first);
    await settleAll(t);
    expect(t.widget<NavigationBar>(find.byType(NavigationBar)).destinations.length, 3);
    final v = t.widget<ExplainView>(find.byType(ExplainView));
    expect(v.pro, isFalse);
    expect(find.byKey(const ValueKey('explainShowClient')), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });

  // SHOTS: 360 x 740 in Hindi, each section brought to the top
  if (_shots) {
    for (final (name, pro, b, text) in [
      ('pro_light', true, Brightness.light, 1.0),
      ('pro_dark', true, Brightness.dark, 1.0),
      ('basic_light', false, Brightness.light, 1.0),
      ('basic_dark', false, Brightness.dark, 1.0),
      ('basic_huge', false, Brightness.light, 1.5),
      ('pro_huge_dark', true, Brightness.dark, 1.5),
    ]) {
      testWidgets('shots $name', (t) async {
        await _page(t, charts.last, pro: pro, hindi: true, b: b, text: text, tall: false);
        final scroll = find.descendant(of: find.byKey(const ValueKey('explainList')), matching: find.byType(Scrollable)).first;
        for (final id in ['who', 'dasha', 'dosha', 'yogas', 'now', 'areas']) {
          final f = find.byKey(ValueKey('explain_$id'));
          await t.scrollUntilVisible(f, 200, scrollable: scroll);
          // to the section's top
          await Scrollable.ensureVisible(t.element(f));
          await t.pumpAndSettle();
          await _shot(t, '${name}_$id');
        }
        expect(t.takeException(), isNull);
      });
    }
    for (final text in [1.0, 1.5]) {
      testWidgets('shots client $text', (t) async {
        await _page(t, charts.last, hindi: true, b: Brightness.dark, text: text, tall: false);
        await t.tap(find.byKey(const ValueKey('explainShowClient')));
        await t.pumpAndSettle();
        await _shot(t, 'client_${text}_top');
        final list = find.byKey(const ValueKey('explainList')).last;
        for (var i = 1; i <= 4; i++) {
          await t.drag(list, const Offset(0, -600), warnIfMissed: false);
          await t.pumpAndSettle();
          await _shot(t, 'client_${text}_$i');
        }
        expect(t.takeException(), isNull);
      });
    }
    for (final (name, b, text) in [('light', Brightness.light, 1.0), ('dark', Brightness.dark, 1.0), ('huge', Brightness.light, 1.5)]) {
      testWidgets('shots uncertain $name', (t) async {
        await _page(t, charts.last..accuracy = 'DD', pro: false, hindi: true, b: b, text: text, tall: false);
        charts.last.accuracy = null;
        final scroll = find.descendant(of: find.byKey(const ValueKey('explainList')), matching: find.byType(Scrollable)).first;
        for (final (i, f) in [
          (0, find.byKey(const ValueKey('explainUncertain')).first),
          (1, find.byKey(const ValueKey('explain_dosha'))), // its Manglik verdict, at the top
        ]) {
          await t.scrollUntilVisible(f, 200, scrollable: scroll);
          await Scrollable.ensureVisible(t.element(f));
          if (i == 0) await t.drag(scroll, const Offset(0, 150));
          await t.pumpAndSettle();
          await _shot(t, 'uncertain_${name}_$i');
        }
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('shots home recents', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final (text, dark) in [(1.0, false), (1.0, true), (1.5, false)]) {
        t.platformDispatcher.textScaleFactorTestValue = text;
        final d = ChartDb.memory()..save(charts.last)..save(sampleChart());
        await t.pumpWidget(KundliApp(
            settings: AppSettings(d)
              ..language = 'hi'
              ..theme = dark ? AppTheme.dark : AppTheme.light,
            engine: _Engine(),
            dbPath: ':memory:'));
        await t.pumpAndSettle();
        await t.drag(find.byType(Scrollable).first, const Offset(0, -600), warnIfMissed: false); // to the recent rows
        await t.pumpAndSettle();
        await _shot(t, 'home_${dark ? 'dark' : 'light'}_$text');
        await t.pumpWidget(const SizedBox());
      }
      t.platformDispatcher.clearTextScaleFactorTestValue();
      debugDefaultTargetPlatformOverride = null;
    });
    testWidgets('shots phone tab', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final text in [1.0, 1.5]) {
        t.platformDispatcher.textScaleFactorTestValue = text;
        final d = ChartDb.memory()..save(charts.last);
        await t.pumpWidget(KundliApp(settings: AppSettings(d)..language = 'hi', engine: _Engine(), dbPath: ':memory:'));
        await t.pumpAndSettle();
        final ws = t.state<WorkspaceState>(find.byType(Workspace));
        ws.openChart(ws.db.list().first);
        await settleAll(t);
        await t.tap(find.byIcon(Icons.auto_stories_outlined));
        await settleAll(t);
        await _shot(t, 'phone_tab_$text');
        await t.pumpWidget(const SizedBox());
      }
      t.platformDispatcher.clearTextScaleFactorTestValue();
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
