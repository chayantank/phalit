// सामान्य polish: no client phone, e-mail or client actions (a hidden field never clears what is saved); the plain
// panchang and matching; the chart and planet strip without degrees. ज्योतिषी is unchanged.
// SHOTS=<dir> writes 360×740 Hindi screenshots (light, dark, बहुत बड़ा text) and desktop ones there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/charts/kundli_chart.dart';
import 'package:app/clients/client_actions.dart';
import 'package:app/data/db.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:app/views/rules/matchmaking_view.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';
import 'views/rules/rules_views_test.dart' show loadMatch;

const _shotSize = Size(360, 740);

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// An invented client with a phone and an e-mail.
ChartRecord _client() => sampleChart(name: 'Mohan Lal')
  ..phone = '+919800000001'
  ..email = 'mohan@example.invalid';

Future<void> _host(WidgetTester t, Widget Function(BuildContext) child, {String lang = 'en', Size size = _shotSize})
    async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light, hindi: lang == 'hi', touch: true),
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    locale: Locale(lang),
    home: Scaffold(body: Builder(builder: child)),
  ));
  await t.pumpAndSettle();
}

Future<(AppSettings, WorkspaceState)> _app(WidgetTester t,
    {Size size = _shotSize, AppMode mode = AppMode.basic, bool dark = false, double zoom = 1, bool desktop = false})
    async {
  debugDefaultTargetPlatformOverride = desktop ? TargetPlatform.windows : TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()
    ..save(sampleChart())
    ..save(sampleChart(name: 'Priya Sharma')..sex = 'f');
  final s = AppSettings(db)
    ..language = 'hi'
    ..homePlace = pune
    ..zoom = zoom
    ..theme = dark ? AppTheme.dark : AppTheme.light
    ..mode = mode;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
  await settle(t);
  await t.pumpAndSettle();
  final ws = t.state<WorkspaceState>(find.byType(Workspace));
  ws.openChart(db.list().firstWhere((c) => c.name == 'Ramesh Kumar'));
  await settle(t);
  await t.pumpAndSettle();
  return (s, ws);
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

/// The engine calls, and the match (a plain future, not [settle]'s): until its spinner is gone.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 200; i++) {
    await settleAll(t);
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  }
  await settleAll(t);
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: the form shows phone and e-mail only in ज्योतिषी; a save keeps them either way',
        (t) async {
      final db = ChartDb.memory();
      final c = _client();
      db.save(c);
      AppSettings(db).mode = mode;
      ChartRecord? saved;
      await _host(t, (ctx) => TextButton(
            onPressed: () async => saved = await editClient(ctx, c, db: db, engine: FakeEngine()),
            child: const Text('edit'),
          ), size: const Size(400, 3000)); // the whole form built
      await t.tap(find.text('edit'));
      await t.pumpAndSettle();
      final shown = mode == AppMode.pro ? findsOneWidget : findsNothing;
      expect(find.text('Mobile'), shown);
      expect(find.text('E-mail'), shown);
      await t.tap(find.byKey(const ValueKey('entrySave')));
      await t.pumpAndSettle();
      expect(saved, isNotNull);
      expect((saved!.phone, saved!.email), ('+919800000001', 'mohan@example.invalid'));
      expect((db.get(c.id)!.phone, db.get(c.id)!.email), ('+919800000001', 'mohan@example.invalid'));
    });
  }

  testWidgets('सामान्य: the long-press sheet has no call, WhatsApp, e-mail or report; the client page stays', (t) async {
    final db = ChartDb.memory();
    final c = _client();
    db.save(c);
    for (final mode in AppMode.values) {
      AppSettings(db).mode = mode;
      await _host(t, (ctx) => TextButton(
            onPressed: () => showClientActions(ctx, c, db: db, engine: FakeEngine(), onOpen: (_) {}),
            child: const Text('sheet'),
          ), lang: 'hi');
      await t.tap(find.text('sheet'));
      await t.pumpAndSettle();
      for (final a in ['call', 'whatsapp', 'email', 'report']) {
        expect(find.byKey(ValueKey('clientAction $a')), mode == AppMode.pro ? findsOneWidget : findsNothing,
            reason: '$mode $a');
      }
      for (final a in ['open', 'page', 'edit', 'pin', 'trash']) {
        expect(find.byKey(ValueKey('clientAction $a')), findsOneWidget, reason: '$mode $a');
      }
      if (mode == AppMode.basic) await _shot(t, 'basic_client_sheet');
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('simple panchang: the running tithi, nakshatra and yoga with end times, sunrise, sunset, Rahu kaal',
      (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(
        body: PanchangView(lat: 13.0, lon: 77.58, tz: 'Asia/Kolkata', cursor: DateTime.utc(2026, 12, 7, 6, 30),
            simple: true),
      ),
    ));
    await _settle(t);
    expect(find.byKey(const ValueKey('panchangSimple')), findsOneWidget);
    expect(find.text('Chaturdashi, Krishna paksha (waning) · until 08-12-2026 04:13'), findsOneWidget);
    expect(find.text('Vishakha · until 15:48'), findsOneWidget);
    expect(find.text('Sukarma · until 08-12-2026 08:06'), findsOneWidget); // Atiganda ended at 07:46
    expect(find.text('06:30'), findsOneWidget);
    expect(find.text('17:51'), findsOneWidget);
    expect(find.text('07:55–09:20'), findsOneWidget);
    for (final hidden in ['Karana', 'Yamagandam', 'Horas', 'Sunrise rule']) {
      expect(find.textContaining(hidden), findsNothing, reason: hidden);
    }
  });

  testWidgets('simple matching: score, verdict, the 8 kootas with points, doshas, Manglik and the closing line',
      (t) async {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = loadMatch();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: MatchmakingView(match: m, simple: true, groomChart: const Text('A'), brideChart: const Text('B'))),
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('matchHero')), findsOneWidget);
    expect(find.byKey(const ValueKey('kootasSimple')), findsOneWidget);
    for (final k in m.kootas) {
      expect(find.text('${MatchmakingView.pts(k.points)}/${MatchmakingView.pts(k.max)}'), findsWidgets, reason: k.id);
    }
    expect(find.text("Don't decide a marriage on guna matching alone."), findsOneWidget);
    expect(find.text('Doshas and cancellations'), findsOneWidget);
    expect(find.text('Manglik'), findsOneWidget);
    for (final hidden in ['Dashakoota', 'Variant', 'A', 'B']) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    expect(kootaLines, isEmpty); // K1–K8 wait for the expert review
  });

  testWidgets('सामान्य chart: no degrees on the chart, the planet strip or the header; ज्योतिषी keeps them', (t) async {
    for (final mode in AppMode.values) {
      await _app(t, mode: mode);
      final chart = t.widget<KundliChart>(find.byType(KundliChart).first);
      final strip = find.byKey(const ValueKey('planetStrip'));
      final text = [
        for (final e in find.descendant(of: strip, matching: find.byType(RichText)).evaluate())
          (e.widget as RichText).text.toPlainText(),
      ].join(' ');
      final basic = mode == AppMode.basic;
      expect(chart.data.bodies.every((b) => b.degree == null), basic, reason: '$mode chart');
      expect(chart.data.ascendantDegree == null, basic);
      expect(text.contains('°'), !basic, reason: '$mode strip: $text');
      if (basic) expect(text, contains('सूर्य'));
      await _done(t);
    }
  });

  testWidgets('सामान्य at 360×640, बहुत बड़ा: the panchang and matching do not overflow', (t) async {
    final (_, ws) = await _app(t, size: const Size(360, 640), zoom: 1.5);
    for (final v in [ViewId.panchang, ViewId.match]) {
      ws.openViewPage(v.index);
      await _settle(t);
      expect(t.takeException(), isNull, reason: '$v');
      if (v == ViewId.match) {
        await t.tap(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('suggest ')));
        await _settle(t);
        expect(find.byKey(const ValueKey('kootasSimple')), findsOneWidget);
        expect(t.takeException(), isNull);
      }
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
    }
    await _done(t);
  });

  // SHOTS: each changed Basic screen at 360×740 in Hindi (light, dark, बहुत बड़ा), and the desktop at two sizes
  testWidgets('screenshots', (t) async {
    if (Platform.environment['SHOTS'] == null) return;
    for (final (tag, dark, zoom) in [('light', false, 1.0), ('dark', true, 1.0), ('huge', false, 1.5)]) {
      final (_, ws) = await _app(t, dark: dark, zoom: zoom);
      await _shot(t, 'basic_chart_$tag');
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
      await t.pumpAndSettle();
      await _shot(t, 'basic_chart_strip_$tag');
      ws.openViewPage(ViewId.panchang.index);
      await _settle(t);
      await _shot(t, 'basic_panchang_$tag');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      ws.openViewPage(ViewId.match.index);
      await _settle(t);
      await t.tap(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('suggest ')));
      await _settle(t);
      await _shot(t, 'basic_match_$tag');
      await t.drag(find.byType(ListView).last, const Offset(0, -600));
      await t.pumpAndSettle();
      await _shot(t, 'basic_match2_$tag');
      await t.drag(find.byType(ListView).last, const Offset(0, -1200));
      await t.pumpAndSettle();
      await _shot(t, 'basic_match3_$tag');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      // the new-chart form without the mobile and e-mail
      ws.newChart();
      await t.pumpAndSettle();
      await _shot(t, 'basic_form_$tag');
      await _done(t);
    }
    for (final mode in AppMode.values) {
      for (final size in [const Size(1280, 800), const Size(1920, 1080)]) {
        final (_, ws) = await _app(t, size: size, mode: mode, desktop: true);
        await _shot(t, '${mode.name}_desktop_${size.width.toInt()}');
        if (mode == AppMode.basic) {
          ws.showView(ViewId.panchang.index);
          await _settle(t);
          await _shot(t, 'basic_desktop_panchang_${size.width.toInt()}');
          ws.showView(ViewId.match.index);
          await _settle(t);
          await t.tap(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('suggest ')));
          await _settle(t);
          await _shot(t, 'basic_desktop_match_${size.width.toInt()}');
        }
        await _done(t);
      }
    }
  });
}
