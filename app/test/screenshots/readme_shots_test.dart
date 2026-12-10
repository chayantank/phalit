// The README screenshots: the real app with the real Rust engine, at 2x/3x pixel density, light theme, a made-up
// sample chart and a made-up practice. Skipped unless SHOTS=1; writes PNGs to SHOTS_OUT (default build/readme_shots).
//   SHOTS=1 flutter test test/screenshots/readme_shots_test.dart
// Needs rust/target/release/librust_lib_app.dylib (see BUILDING.md).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/api/kundli.dart' show initEphemeris;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../settle.dart';

final _on = Platform.environment['SHOTS'] == '1';
final _out = Platform.environment['SHOTS_OUT'] ?? 'build/readme_shots';

/// The real engine; the report builder's first preview page is kept at print resolution.
class _Engine extends Engine {
  String? keepPage;
  @override
  Future<ReportPreview> renderReportPreview(ReportSpec spec, {double ppi = 110}) async {
    final p = await super.renderReportPreview(spec, ppi: 220);
    if (keepPage != null && p.pages.isNotEmpty) File('$_out/$keepPage.png').writeAsBytesSync(p.pages.first);
    return p;
  }
}

/// A made-up native at a real place (Pune), 12 March 1984, 08:40 IST.
ChartRecord _sample(Engine e, String name, String sex, {int day = 12, int hour = 8}) {
  final p = e.search('Pune').first;
  final local = DateTime(1984, 3, day, hour, 40);
  return ChartRecord(
    name: name,
    sex: sex,
    birthLocal: local.toIso8601String().substring(0, 19),
    placeName: 'Pune, Maharashtra, IN',
    placeId: p.id,
    lat: p.lat,
    lon: p.lon,
    country: 'IN',
    admin1: 'Maharashtra',
    tzZone: 'Asia/Kolkata',
    tzChoice: {'label': 'Asia/Kolkata (IST)', 'source_rule': 'iana:Asia/Kolkata', 'offset': 19800},
    utcOffsetS: 19800,
    jdUt: jdFromUtc(DateTime.utc(local.year, local.month, local.day, local.hour, local.minute).subtract(
      const Duration(seconds: 19800),
    )),
    accuracy: 'A',
    uncertaintyMin: 5,
    profileId: 'parashari_lahiri',
  );
}

void main() {
  late _Engine engine;
  setUpAll(() async {
    if (!_on) return;
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    final tmp = Directory.systemTemp.createTempSync('readme_shots');
    initEphemeris(dir: tmp.path);
    File('assets/atlas/places_ship.sqlite').copySync('${tmp.path}/places.sqlite'); // never touch the shipped asset
    atlas.atlasOpen(path: '${tmp.path}/places.sqlite');
    engine = _Engine()..atlasReady = true;
    Directory(_out).createSync(recursive: true);
  });

  /// Launch the app on [platform] at [size] logical pixels and [dpr], with the sample chart (and a partner) saved and
  /// the sample chart open.
  Future<(WorkspaceState, AppSettings)> launch(
    WidgetTester t,
    TargetPlatform platform,
    Size size,
    double dpr,
    String lang, {
    AppTheme theme = AppTheme.light,
  }) async {
    debugDefaultTargetPlatformOverride = platform;
    t.view.physicalSize = size * dpr;
    t.view.devicePixelRatio = dpr;
    if (platform == TargetPlatform.android) t.view.padding = FakeViewPadding(top: 24 * dpr, bottom: 16 * dpr);
    addTearDown(t.view.reset);
    final hi = lang == 'hi';
    final db = ChartDb.memory();
    final c = _sample(engine, hi ? 'नमूना जातक' : 'Sample Native', 'm');
    db
      ..save(_sample(engine, hi ? 'नमूना जातिका' : 'Demo Native', 'f', day: 20, hour: 14))
      ..save(c)
      ..markOpened(c.id);
    final s = AppSettings(db)
      ..language = lang
      ..theme = theme
      ..onboarded = true
      ..practiceName = 'Sample Jyotish Practice'
      ..practiceNameHi = 'नमूना ज्योतिष केंद्र'
      ..practiceTitle = 'Vedic astrology consultations'
      ..practiceTitleHi = 'वैदिक ज्योतिष परामर्श'
      ..practicePhone = '+91 00000 00000';
    await t.pumpWidget(KundliApp(settings: s, engine: engine, dbPath: ':memory:'));
    await settleAll(t);
    return (t.state<WorkspaceState>(find.byType(Workspace, skipOffstage: false)), s);
  }

  Future<void> done(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  }

  /// Wait for the engine, then save the window at full pixel density. Fails on any exception (overflow included).
  Future<void> shot(WidgetTester t, String name) async {
    await settleAll(t);
    for (var i = 0; find.byType(ProgressIndicator).evaluate().isNotEmpty && i < 400; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.pump(const Duration(milliseconds: 500));
    expect(t.takeException(), isNull, reason: name);
    await t.runAsync(() async {
      final root = t.binding.renderViews.first;
      // the root layer already scales by the pixel ratio: its bounds are physical pixels
      final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & t.view.physicalSize);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<void> wait(WidgetTester t, int ms) async {
    await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await t.pump();
  }

  /// The report builder's live preview; its first page is kept as [name].
  Future<void> reportPage(WidgetTester t, WorkspaceState ws, String name) async {
    engine.keepPage = name;
    ws.openReport();
    for (var i = 0; i < 40 && !File('$_out/$name.png').existsSync(); i++) {
      await wait(t, 250);
    }
    engine.keepPage = null;
    expect(File('$_out/$name.png').existsSync(), isTrue, reason: name);
  }

  const desktop = Size(1440, 900), phone = Size(412, 915);

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('desktop, English, ${theme.name}', skip: !_on, (t) async {
      final (ws, _) = await launch(t, TargetPlatform.macOS, desktop, 2, 'en', theme: theme);
      ws.setPreset(Preset.natal);
      await shot(t, 'desktop_natal_${theme.name}');
      if (theme == AppTheme.light) {
        ws.setPreset(Preset.kp);
        await shot(t, 'desktop_kp');
        ws.setPreset(Preset.dasha);
        await shot(t, 'desktop_dasha');
        File('$_out/report_en.png').deleteIfExists();
        await reportPage(t, ws, 'report_en');
      }
      await done(t);
    });
  }

  testWidgets('desktop, Hindi: the report', skip: !_on, (t) async {
    final (ws, _) = await launch(t, TargetPlatform.macOS, desktop, 2, 'hi');
    File('$_out/report_hi.png').deleteIfExists();
    await reportPage(t, ws, 'report_hi');
    await done(t);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('phone, Hindi, ${theme.name}', skip: !_on, (t) async {
      final (ws, _) = await launch(t, TargetPlatform.android, phone, 3, 'hi', theme: theme);
      await shot(t, 'phone_chart_${theme.name}');
      if (theme == AppTheme.light) {
        await t.tap(tab(1));
        await shot(t, 'phone_dasha');
        await t.tap(tab(3));
        await shot(t, 'phone_more');
        ws.openViewPage(ViewId.match.index);
        await settleAll(t);
        await t.tap(find.text('नमूना जातिका').last);
        await t.pump();
        for (var i = 0; i < 80 && find.textContaining('गणना हो रही').evaluate().isNotEmpty; i++) {
          await wait(t, 250); // the koota result comes from the engine
        }
        await shot(t, 'phone_match');
      }
      await done(t);
    });
  }

  testWidgets('phone, English: chart list and KP', skip: !_on, (t) async {
    final (ws, _) = await launch(t, TargetPlatform.android, phone, 3, 'en');
    ws.openViewPage(ViewId.kp.index);
    await shot(t, 'phone_kp');
    await t.binding.handlePopRoute();
    await settleAll(t);
    await t.binding.handlePopRoute(); // the chart page, back to the list
    await shot(t, 'phone_home');
    await done(t);
  });
}

/// The phone's bottom tab [i]: chart, dasha, transit, more.
Finder tab(int i) => find.byType(NavigationDestination).at(i);

extension on File {
  void deleteIfExists() {
    if (existsSync()) deleteSync();
  }
}
