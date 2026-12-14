import 'dart:async';
import 'dart:convert';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/entry/form_row.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/reports/report_builder.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/hosted.dart' show birthOf;
import 'package:app/src/rust/api/rules.dart';
import 'package:app/src/rust/api/report.dart' as rep;
import 'package:app/ui/format.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

/// The text field on the same form line as [label].
Finder _field(String label) => find
    .descendant(of: find.ancestor(of: find.text(label).first, matching: find.byType(FormRow)).first, matching: find.byType(TextField))
    .first;

Future<FakeEngine> _open(WidgetTester t, AppSettings settings, ChartRecord chart,
    {Size size = const Size(1440, 1000), Locale? locale}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final e = FakeEngine();
  await t.pumpWidget(MaterialApp(
    locale: locale,
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    home: ReportBuilder(chart: chart, engine: e, settings: settings),
  ));
  await t.pumpAndSettle();
  return e;
}

/// Pick [item] from the option chip labelled [chip].
Future<void> _pick(WidgetTester t, String chip, String item) async {
  await t.tap(find.byTooltip(chip));
  await t.pumpAndSettle();
  await t.tap(find.text(item).last);
  await t.pumpAndSettle();
}

/// A fake engine whose previews finish only when the test says so.
class _Slow extends FakeEngine {
  final pending = <Completer<void>>[];
  @override
  Future<ReportPreview> renderReportPreview(ReportSpec spec, {double ppi = 110}) async {
    final c = Completer<void>();
    pending.add(c);
    await c.future;
    return super.renderReportPreview(spec, ppi: ppi);
  }
}

void main() {
  testWidgets('report builder: model pages, language, paper, theme, B/W and branding reach the spec', (t) async {
    final settings = AppSettings(ChartDb.memory())..practiceName = 'Acharya Demo Jyotish';
    final chart = sampleChart();
    final e = await _open(t, settings, chart, size: const Size(1440, 2400)); // tall: every option is built
    expect(find.textContaining('2 pages · 1 KB'), findsOneWidget); // the preview renders on open, no button needed
    expect(find.byType(Image), findsNWidgets(3)); // two thumbnails and the page itself
    expect(t.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Include sensitive rules')).value, isFalse);
    expect(t.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Include broad rules')).value, isFalse);
    expect(e.specs.last.pages, ['birth', 'charts', 'positions', 'dasha_current', 'yogas_key', 'phal']); // the brief model
    expect(find.text('Print'), findsOneWidget);
    expect(find.text('Share PDF'), findsOneWidget); // flutter test runs as Android: Save is the share sheet there

    await _pick(t, 'Model', 'Full technical');
    await _pick(t, 'Report language', 'हिन्दी');
    await _pick(t, 'Paper', 'A5');
    await _pick(t, 'Theme', 'Traditional');
    await t.tap(find.text('Black and white'));
    await t.tap(find.text('South'));
    await t.tap(find.text('Include broad rules'));
    await t.tap(find.widgetWithText(CheckboxListTile, 'Shadbala')); // untick one page
    await t.enterText(_field('Phone / WhatsApp'), '+91 00000 00000');
    await t.enterText(_field('Client name on the report'), 'Shri Ramesh Kumar');
    await t.enterText(_field('Father'), 'Shri Mohan Kumar');
    await t.enterText(_field('Gotra'), 'Kashyap');
    await t.pumpAndSettle(const Duration(milliseconds: 400)); // the preview comes back by itself
    expect(find.textContaining('2 pages · 1 KB'), findsOneWidget);

    final s = e.specs.last;
    expect((s.model, s.lang, s.paper, s.theme, s.bw, s.chartStyle), ('technical', 'hi', 'a5', 'traditional', true, 'south'));
    expect(s.pages, isNot(contains('shadbala')));
    expect(s.pages.first, 'birth');
    expect((s.includeSensitive, s.includeBroad), (false, true));
    expect((s.practiceName, s.practicePhone, s.clientName), ('Acharya Demo Jyotish', '+91 00000 00000', 'Shri Ramesh Kumar'));
    // no logo chosen: the monogram (option A by default), black for a black-and-white report
    expect(utf8.decode(s.practiceLogo), allOf(startsWith('<svg'), contains('>DJ</text>'), contains('#000000')));
    expect((s.father, s.mother, s.gotra), ('Shri Mohan Kumar', '', 'Kashyap'));
    expect((s.ayanamsa, s.dashaYear, s.birthLocal), ('lahiri', 'saura', '12-03-1984 (सोमवार) 06:40 IST')); // weekday in the report's language
    expect((s.tz, s.offsetS, s.sex), ('Asia/Kolkata', 19800, 'male'));
    expect(s.place, 'पुणे, महाराष्ट्र'); // a Hindi report names the place in Hindi
    expect(settings.practicePhone, '+91 00000 00000'); // the practice is kept for the next report
    expect(jsonDecode(settings.db.setting('family:${chart.id}')!)['father'], 'Shri Mohan Kumar'); // kept with the chart
  });

  testWidgets('report language list: each language in its own script', (t) async {
    await _open(t, AppSettings(ChartDb.memory()), sampleChart());
    await t.tap(find.byTooltip('Report language'));
    await t.pumpAndSettle();
    for (final n in ['English', 'हिन्दी', 'தமிழ்']) {
      expect(find.text(n), findsWidgets);
    }
  });

  testWidgets('match page: printed only with a partner, picked by type-ahead', (t) async {
    final db = ChartDb.memory();
    final me = sampleChart(), her = sampleChart(name: 'Priya Sharma')..sex = 'f';
    db.saveAll([me, her]);
    final e = await _open(t, AppSettings(db), me);
    await _pick(t, 'Model', 'Match');
    expect(find.text("Choose the partner's chart to print the match page."), findsOneWidget);
    expect(e.specs.last.pages, ['birth']); // no partner yet: the match page waits
    await t.enterText(find.widgetWithText(TextField, 'Match with'), 'pri');
    await t.pumpAndSettle();
    await t.tap(find.text('Priya Sharma').last);
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    final s = e.specs.last;
    expect(s.pages, ['match', 'birth']);
    expect((s.partner?.name, s.partner?.sex), ('Priya Sharma', 'female'));
  });

  testWidgets('the PDF uses the chart\'s own options and its typed zone', (t) async {
    final c = sampleChart()
      ..overrides = {'ayanamsa': 'kp_new', 'node': 'true', 'year': 'savana'};
    final manual = ChartRecord.fromJson({...c.toJson(), 'tz_zone': 'manual', 'utc_offset_s': 20700});
    final e = await _open(t, AppSettings(ChartDb.memory()), manual);
    final s = e.specs.last;
    expect((s.ayanamsa, s.trueNode, s.dashaYear), ('kp_new', true, 'savana'));
    expect((s.tz, s.offsetS), (null, 20700));
  });

  testWidgets('preview: says it is rendering (no Preview button to press), fit width by default, fit page, ⌘+ zoom, '
      'thumbnails in a strip below the page', (t) async {
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: ReportBuilder(chart: sampleChart(), engine: FakeEngine(), settings: AppSettings(ChartDb.memory())),
    ));
    expect(find.text('Rendering…'), findsWidgets); // before the first render
    expect(find.textContaining('Press Preview'), findsNothing);
    await t.pumpAndSettle();
    final page = find.byWidgetPredicate((w) => w is Image && w.semanticLabel == 'PDF 1');
    final panel = t.getRect(find.ancestor(of: page, matching: find.byType(LayoutBuilder)).first);
    double? width() => t.widget<Image>(page).width;
    expect(width(), panel.width); // fit width
    final thumbs = find.byWidgetPredicate((w) => w is Semantics && w.properties.button == true && w.properties.label == '1'); // the fake's pages are not A4: one thumbnail fills the strip
    expect(t.getRect(thumbs).height, lessThanOrEqualTo(64));
    expect(t.getRect(thumbs).top, greaterThanOrEqualTo(panel.bottom)); // the strip is under the page
    await t.tap(find.text('Fit page'));
    await t.pumpAndSettle();
    expect(width(), isNull); // fits the panel both ways
    expect(t.getRect(page).height, lessThanOrEqualTo(panel.height + 0.5));
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.equal); // from Fit page, ⌘+ goes to Fit width
    await t.sendKeyEvent(LogicalKeyboardKey.equal);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pumpAndSettle();
    expect(find.text('125 %'), findsOneWidget);
    expect(width(), panel.width * 1.25);
  });

  testWidgets('page list: the report\'s pages first and draggable, the others under Basics / Charts / Timing / Detailed',
      (t) async {
    final e = await _open(t, AppSettings(ChartDb.memory()), sampleChart(), size: const Size(1440, 2400));
    expect(FakeEngine().reportModels().last.pages.toSet(), pageGroups.values.expand((x) => x).toSet(),
        reason: 'every page has a group');
    for (final h in ['In this report', 'Basics', 'Charts', 'Timing', 'Detailed']) {
      expect(find.text(h), findsOneWidget);
    }
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(6)); // the brief's six pages
    expect(t.getRect(find.text('Shadbala')).top, greaterThan(t.getRect(find.text('Detailed')).top));
    await t.tap(find.widgetWithText(CheckboxListTile, 'Shadbala')); // tick: printed last
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    expect(e.specs.last.pages, ['birth', 'charts', 'positions', 'dasha_current', 'yogas_key', 'phal', 'shadbala']);
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(7));
    await t.tap(find.widgetWithText(CheckboxListTile, 'Lagna + Navamsa')); // untick: back under its group
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    expect(e.specs.last.pages, ['birth', 'positions', 'dasha_current', 'yogas_key', 'phal', 'shadbala']);
  });

  testWidgets('the Explain page: off in every model, ticked under Detailed it reaches the spec with the time grade',
      (t) async {
    final chart = sampleChart()..accuracy = 'C';
    final e = await _open(t, AppSettings(ChartDb.memory()), chart, size: const Size(1440, 2400));
    expect(e.specs.last.pages, isNot(contains('explain')));
    for (final m in FakeEngine().reportModels().where((m) => m.id != 'all')) {
      expect(m.pages, isNot(contains('explain')), reason: m.id);
    }
    expect(t.getRect(find.text('Understand the kundli')).top, greaterThan(t.getRect(find.text('Detailed')).top));
    await t.tap(find.widgetWithText(CheckboxListTile, 'Understand the kundli'));
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    expect(e.specs.last.pages.last, 'explain');
    expect((e.specs.last.accuracy, e.specs.last.includeSensitive), ('C', false));
  });

  testWidgets('Hindi builder: no "डिफ़ॉल्ट" (the ARB word मानक instead)', (t) async {
    await _open(t, AppSettings(ChartDb.memory()), sampleChart(), size: const Size(1440, 2400), locale: const Locale('hi'));
    expect(find.textContaining('डिफ़ॉल्ट'), findsNothing);
    expect(find.textContaining('मानक रूप से बंद'), findsOneWidget);
    expect(find.text('इस रिपोर्ट में'), findsOneWidget);
  });

  testWidgets('a tapped page opens full screen: rendered fine, swipes to the next page, double-tap zooms', (t) async {
    final e = await _open(t, AppSettings(ChartDb.memory()), sampleChart(), size: const Size(400, 800));
    expect(e.pageRequests, [0]); // the page on screen, finer than the preview's
    expect(find.textContaining('Tap a page to read it full screen'), findsOneWidget);
    await t.tap(find.byType(PageView));
    await t.pumpAndSettle();
    expect(find.byType(ReportPageViewer), findsOneWidget);
    expect(find.textContaining('1 / 2'), findsWidgets);
    await t.fling(find.byType(ReportPageViewer), const Offset(-300, 0), 1000);
    await t.pumpAndSettle();
    expect(find.textContaining('2 / 2'), findsWidgets);
    expect(e.pageRequests, containsAll([0, 1]));
    final page = find.descendant(of: find.byType(ReportPageViewer), matching: find.byType(InteractiveViewer)).last;
    await t.tap(page);
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(page);
    await t.pumpAndSettle();
    expect(t.widget<InteractiveViewer>(page).transformationController!.value.getMaxScaleOnAxis(), 2.5);
    await t.tap(find.byType(CloseButton)); // a full-screen dialog closes with ×
    await t.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget); // the builder follows the page read
  });

  testWidgets('a change during a render renders once more after it, not once per change', (t) async {
    t.view.physicalSize = const Size(1440, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final e = _Slow();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: ReportBuilder(chart: sampleChart(), engine: e, settings: AppSettings(ChartDb.memory())),
    ));
    await t.pump();
    expect(e.pending, hasLength(1)); // the first render runs
    for (final name in ['A', 'AB', 'ABC']) {
      await t.enterText(_field('Client name on the report'), name);
      await t.pump(const Duration(milliseconds: 400)); // past the debounce: each asks for a render
    }
    expect(e.pending, hasLength(1)); // none started beside the running one
    e.pending.first.complete();
    await t.pump();
    await t.pump();
    expect(e.pending, hasLength(2)); // one more, with the last change
    e.pending.last.complete();
    await t.pump();
    await t.pump();
    expect(e.specs.map((s) => s.clientName), [sampleChart().name, 'ABC']);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('phone: model, language and paper folded; WhatsApp at the bottom, the other ways beside it', (t) async {
    await _open(t, AppSettings(ChartDb.memory()), sampleChart(), size: const Size(400, 800));
    expect(find.widgetWithText(FilledButton, 'Send on WhatsApp'), findsOneWidget);
    expect(find.byTooltip('More ways to send'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing); // no page editing on the phone (D7)
    await t.tap(find.text('Report options'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Paper'), findsOneWidget);
    expect(find.byTooltip('Theme'), findsNothing);
  });

  test('file names: no path or reserved characters', () {
    expect(safeFileName('Ram S/O Shyam'), 'Ram S_O Shyam');
    expect(safeFileName('../a:b*?"<>|'), '__a_b______');
    expect(safeFileName('..secret'), '_secret');
    expect(reportFileName('Ramesh Kumar', 'Client brief', DateTime(2026, 12, 10)), 'Ramesh_Kumar_Client_brief_2026-12-10.pdf');
    expect(reportFileName(' Ram S/O Shyam. ', 'पूर्ण तकनीकी', DateTime(2026, 1, 5)), 'Ram_S_O_Shyam_पूर्ण_तकनीकी_2026-01-05.pdf');
  });

  test('print command: the PDF path never becomes PowerShell code', () {
    for (final name in ['Ram Kumar (copy)', r'A$env:X', 'a; Remove-Item x', 'a`b', r"$(calc) 'q'", 'R & S']) {
      final path = 'C:\\Temp\\${safeFileName(name)}.pdf';
      final (cmd, args, env) = printCommand(TargetPlatform.windows, path);
      expect(cmd, 'powershell');
      expect(args.last, r'Start-Process -LiteralPath $env:PHALIT_PDF -Verb Print');
      expect(args.any((a) => a.contains(safeFileName(name))), isFalse, reason: name);
      expect(env, {'PHALIT_PDF': path});
      for (final p in [TargetPlatform.macOS, TargetPlatform.linux]) {
        expect(printCommand(p, path).$2, [path]); // one argument, no shell
      }
    }
  });

  ReportSpec realSpec(ChartRecord c, String lang, {String model = 'technical', List<String>? pages}) => ReportSpec(
      model: model, pages: pages ?? ['birth', 'charts', 'positions_lords', 'dasha_table', 'kp', 'yogas', 'provenance'],
      paper: 'a4', theme: 'plain', bw: false, father: '', mother: '', gotra: '', lang: lang, chartStyle: 'north',
      serif: false, includeSensitive: false, includeBroad: false, phalFull: true, draftNotice: false,
      practiceName: '', practiceTitle: '', practiceNameHi: '', practiceTitleHi: '', practicePhone: '', practiceEmail: '',
      practiceWebsite: '', practiceAddress: '', practiceLogo: Uint8List(0), practiceWordmark: Uint8List(0), practiceSignature: Uint8List(0),
      preparedBy: false, clientName: c.name,
      birthLocal: '12-03-1984 06:40 IST', place: c.placeName, sex: 'male', jdUt: c.jdUt, lat: c.lat, lon: c.lon,
      tz: c.tzZone, ayanamsa: 'lahiri', trueNode: false, dashaYear: 'saura', nowJd: c.jdUt + 15000, generatedOn: '07-12-2026');

  group('real engine', () {
    setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

    test('preview pages of a real report: one PNG per PDF page', () async {
      final p = await Engine().renderReportPreview(realSpec(sampleChart(), 'en'), ppi: 36);
      expect(pdfPageCount(p.pdf), inInclusiveRange(2, 10));
      expect(p.pages.length, pdfPageCount(p.pdf));
      // a page read zoomed: rendered finer from the same compile (PNG width at bytes 16-19)
      int width(Uint8List png) => ByteData.sublistView(png, 16, 20).getUint32(0);
      final fine = await Engine().renderReportPage(1, 144);
      expect(width(fine), closeTo(width(p.pages[1]) * 4, 4));
      await expectLater(Engine().renderReportPage(99, 144), throwsA(anything));
    });

    test('the bridge lists the models; every model renders', () async {
      final models = Engine().reportModels();
      expect(models.map((m) => m.id), ['brief', 'technical', 'kp', 'match', 'traditional', 'all']);
      expect(FakeEngine().reportModels().map((m) => '${m.id} ${m.pages}'), models.map((m) => '${m.id} ${m.pages}'),
          reason: 'the test fake lists the same pages');
      for (final m in models.where((m) => m.id != 'match' && m.id != 'all')) {
        final p = await Engine().renderReportPreview(realSpec(sampleChart(), 'hi', model: m.id, pages: m.pages), ppi: 20);
        expect(p.pages, isNotEmpty, reason: m.id);
      }
    });

    test('the PDF\'s Explain page shows what the app\'s कुंडली समझें picks (one Rust selection)', () async {
      final c = sampleChart();
      final spec = realSpec(c, 'en', model: 'brief', pages: ['explain']);
      final x = (jsonDecode(await rep.reportData(spec: spec)) as Map)['explain'] as Map;
      final b = birthOf(c);
      RulesOptions o({String? sex}) =>
          RulesOptions(sex: sex, karakaScheme: '8', upapadaRule: 'a12', ayanamsa: 'lahiri', trueNode: false);
      final full = await chartPhal(birth: b, options: o(), nowJd: spec.nowJd, year: 'saura');
      final s = explainSelect(full: full, rules: await chartRules(birth: b, options: o(sex: 'male')), sensitive: false);
      final shown = x['shown'] as Map;
      for (final cut in s.cuts) {
        expect([for (final r in shown[cut.key] as List) (r as Map)['id']], [for (final r in cut.shown) r.id], reason: cut.key);
      }
      expect(s.cuts.expand((c) => c.shown), isNotEmpty);
      expect([for (final y in x['key_yogas'] as List) (y as Map)['id']], s.keyYogas);
    });

    test('PDF dasha dates equal the screen dates: chart zone, DD-MM-YYYY', () async {
      final c = sampleChart(), e = Engine();
      final d = (jsonDecode(await rep.reportData(spec: realSpec(c, 'hi'))) as Map)['dashas'] as Map;
      final periods = [for (final m in d['periods'] as List) ...[m as Map, ...(m['sub'] as List).cast<Map>()]];
      expect(periods.length, greaterThan(80));
      for (final p in periods) {
        for (final k in ['start', 'end']) {
          final w = atChart(e, c, (p['${k}_jd'] as num).toDouble()); // what the Dasha view shows
          expect(p[k], dmy(w.local), reason: '${p['lord']} $k');
          expect(d['zone'], w.zone);
        }
      }
    });
  });
}
