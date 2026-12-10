// Charts follow their settings: the Bhava Chalit chart on the natal screen and the Sripati column,
// and the strength views in the chart's ayanamsa, on the real engine at 1280x800, 1920x1080, 360x800 and 200 % text,
// English and Hindi, with no overflow. SETTINGS_SHOTS=<dir> also writes screenshots there.
// Needs the host library: `cargo build --release` in app/rust (then align_strtab.py).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/panels.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/kundli.dart' show initEphemeris;
import 'package:app/src/rust/api/strength.dart' show strengthView;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:app/views/strength/common.dart';
import 'package:app/views/strength/strength_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

final _out = Platform.environment['SETTINGS_SHOTS'];

Future<void> _save(WidgetTester t, String name) async {
  if (_out == null) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// A made-up sample native (not a real person), Lahiri with Sripati houses as a chart override.
ChartDb _db() => ChartDb.memory()
  ..save(ChartRecord(
    name: 'Sample Native', sex: 'f', birthLocal: '1990-07-21T14:35:00', placeName: 'Jaipur, Rajasthan, IN',
    lat: 26.9124, lon: 75.7873, country: 'IN', tzZone: 'Asia/Kolkata',
    tzChoice: {'label': 'Asia/Kolkata (IST)', 'offset': 19800}, utcOffsetS: 19800,
    jdUt: jdFromUtc(DateTime.utc(1990, 7, 21, 9, 5)), accuracy: 'A', uncertaintyMin: 5, profileId: 'parashari_lahiri',
    overrides: {'houses': 'sripati'},
  ));

void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    initEphemeris(dir: Directory.systemTemp.createTempSync('eph').path);
  });

  for (final (size, text) in [
    (const Size(1280, 800), 1.0),
    (const Size(1920, 1080), 1.0),
    (const Size(360, 800), 1.0),
    (const Size(1280, 800), 2.0),
  ]) {
    for (final lang in ['en', 'hi']) {
      final phone = size.width < 600;
      final tag = 'natal_chalit_${size.width.round()}x${size.height.round()}${text == 1 ? '' : '_text200'}_$lang';
      testWidgets(tag, (t) async {
        debugDefaultTargetPlatformOverride = phone ? TargetPlatform.android : TargetPlatform.macOS;
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = text;
        addTearDown(() {
          t.view.reset();
          t.platformDispatcher.clearTextScaleFactorTestValue();
        });
        final s = AppSettings(_db())..language = lang;
        await t.pumpWidget(KundliApp(settings: s, engine: Engine(), dbPath: ':memory:'));
        final ws = t.state<WorkspaceState>(find.byType(Workspace));
        ws.openChart(s.db.list().first);
        ws.cursor = DateTime.utc(2026, 12, 7, 1, 0);
        await settle(t);
        await t.pumpAndSettle();
        // ‹ on the Lagna chart: D1 wraps to the last choice, the Bhava Chalit chart (a phone: its page's tab)
        await t.tap(phone
            ? find.descendant(
                of: find.byType(ChartPager),
                matching: find.text(Terms.of(t.element(find.byType(Workspace))).termAbbr('bhava_chalit')))
            : find.byTooltip(L.of(t.element(find.byType(Workspace))).uiPrevious).first);
        await settle(t);
        await t.pumpAndSettle();
        expect(ws.current!.focusVarga, bhavaChalit);
        final title = lang == 'hi' ? 'भाव चलित' : 'Bhava Chalit';
        // a phone's page names the chart in its tab only; the chalit caption stays (how the planets are placed)
        if (!phone) expect(find.textContaining(title), findsWidgets);
        final caption = lang == 'hi' ? 'श्रीपति भाव' : 'Sripati bhava';
        if (phone) expect(find.textContaining(caption), findsOneWidget);
        if (!phone) {
          expect(find.textContaining(caption), findsOneWidget);
          // the Positions column counts Sripati bhavas (the chart's override)
          expect(find.textContaining(lang == 'hi' ? 'भाव (श्रीपति)' : 'H (Sripati)'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        await _save(t, tag);
        await t.pumpWidget(const SizedBox());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }

  for (final (lang, style) in [('en', 'north'), ('hi', 'south'), ('en', 'east')]) {
    test('PDF: the bhava chalit page alone, $lang $style', () async {
      final c = _db().list().first;
      final p = await Engine().renderReportPreview(
          ReportSpec(model: 'technical', pages: ['bhava_chalit'], paper: 'a4', theme: 'plain', bw: false, father: '',
              mother: '', gotra: '', lang: lang, chartStyle: style, serif: false, includeSensitive: false,
              includeBroad: false, phalFull: false, draftNotice: false, practiceName: '', practiceTitle: '', practiceNameHi: '', practiceTitleHi: '',
              practicePhone: '', practiceEmail: '', practiceWebsite: '', practiceAddress: '', practiceLogo: Uint8List(0),
              practiceWordmark: Uint8List(0), practiceSignature: Uint8List(0), preparedBy: false, clientName: c.name,
              birthLocal: '21-07-1990 14:35 IST', place: c.placeName, sex: 'female', jdUt: c.jdUt, lat: c.lat, lon: c.lon,
              tz: c.tzZone, ayanamsa: 'lahiri', trueNode: false, dashaYear: 'saura', nowJd: c.jdUt + 15000,
              generatedOn: '08-12-2026'),
          ppi: 110);
      expect(p.pages, hasLength(1));
      if (_out != null) File('$_out/pdf_bhava_chalit_${lang}_$style.png').writeAsBytesSync(p.pages.first);
    });
  }

  test('the bhava a planet shows is the engine\'s, and differs from its sign house somewhere', () {
    final e = Engine();
    var moved = 0;
    for (var i = 0; i < 40; i++) {
      final v = e.compute(2447000.5 + i * 91.3, 26.9, 75.8, ayanamsa: 'lahiri', trueNode: false, nowJd: 2461000, year: 'saura');
      for (final p in v.planets) {
        expect(p.bhava, inInclusiveRange(1, 12));
        if (p.bhava != (p.sign - v.asc.sign) % 12 + 1) moved++;
      }
    }
    expect(moved, greaterThan(20)); // Bhava Chalit is not the rasi chart again
  });

  for (final (size, text) in [(const Size(1280, 800), 1.0), (const Size(360, 800), 2.0)]) {
    for (final lang in ['en', 'hi']) {
      final tag = 'strength_raman_vs_lahiri_${size.width.round()}${text == 1 ? '' : '_text200'}_$lang';
      testWidgets(tag, (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = text;
        addTearDown(() {
          t.view.reset();
          t.platformDispatcher.clearTextScaleFactorTestValue();
        });
        const base = ChartInput(jdUt: 2451545.0, lat: 13.0, lon: 77.58);
        Future<String> sunTotal(String aya) async => (await strengthView(jdUt: base.jdUt, lat: base.lat, lon: base.lon,
                cheshta: 'surya_siddhanta', pakshaRule: 'verse', ayanaMethod: 'verse', doubleSunAyana: false, sunrise: 'crc',
                ayanamsa: aya, trueNode: false))
            .planets
            .first
            .rupas
            .toStringAsFixed(2);
        final (raman, lahiri) = (await t.runAsync(() => sunTotal('raman')), await t.runAsync(() => sunTotal('lahiri')));
        expect(raman, isNot(lahiri));
        for (final aya in ['lahiri', 'raman']) {
          await t.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light, hindi: lang == 'hi'),
            locale: Locale(lang),
            localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
            supportedLocales: L.supportedLocales,
            home: Scaffold(
              body: StrengthView(
                key: ValueKey(aya),
                input: ChartInput(jdUt: base.jdUt, lat: base.lat, lon: base.lon, ayanamsa: aya),
              ),
            ),
          ));
          await settle(t);
          await t.pumpAndSettle();
          expect(find.textContaining(lang == 'hi' ? 'भाव राशि से' : 'Houses by whole sign'), findsOneWidget);
          expect(find.textContaining('Lahiri · mean node'), findsNothing);
          expect(t.takeException(), isNull);
          await _save(t, '${tag}_$aya');
        }
      });
    }
  }
}
