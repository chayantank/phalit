// The phone home ("आज") and quick intake: panchang strip, client search in both scripts, running dasha per client,
// quick actions, Back from a standalone horary, a shared message and the clipboard filling a new chart.
// SHOTS=<dir> also writes screenshots there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/mobile/home_today.dart' show limbEnd;
import 'package:app/src/rust/api/time.dart' as rs;
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/views/time/panchang_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';
import 'settle.dart';

/// The real chart computation: the running dasha needs its levels.
class _Dasha extends FakeEngine {
  final _real = Engine();
  @override
  ChartView compute(double jdUt, double lat, double lon,
          {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) =>
      _real.compute(jdUt, lat, lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
}

const phone = Size(412, 915), tablet = Size(1280, 800);

Future<WorkspaceState> _app(WidgetTester t, {Size size = phone, String lang = 'en'}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()
    ..save(sampleChart())
    ..save(sampleChart(name: 'सुनीता वर्मा')..sex = 'f');
  final s = AppSettings(db)..language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: _Dasha(), dbPath: ':memory:'));
  await settleAll(t);
  return t.state<WorkspaceState>(find.byType(Workspace, skipOffstage: false));
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await settleAll(t);
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await settleAll(t);
  for (var i = 0; i < 20 && find.byKey(const ValueKey('todayStrip')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50))); // the panchang strip
    await t.pump();
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  testWidgets('home: today strip, quick actions, running dasha per client, search in either script', (t) async {
    await _app(t);
    await _back(t); // from the Now chart to home
    expect(find.byKey(const ValueKey('todayStrip')), findsOneWidget);
    expect(find.textContaining('Today · New Delhi'), findsOneWidget);
    expect(find.textContaining('Tithi: '), findsOneWidget);
    expect(find.textContaining('Rahu kalam'), findsOneWidget);
    for (final a in ['Horary', 'Matching', 'Panchang']) {
      expect(find.widgetWithText(ActionChip, a), findsOneWidget);
    }
    // the client's running MD–AD and when the AD ends
    expect(find.textContaining(RegExp(r'^\w+–\w+ · to \d\d-\d\d-\d{4}$')), findsWidgets);
    await _shot(t, 'home_en');

    await t.enterText(find.byKey(const ValueKey('homeSearch')), 'रमेश');
    await t.pumpAndSettle();
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('सुनीता वर्मा'), findsNothing);
    await t.enterText(find.byKey(const ValueKey('homeSearch')), 'Sunita');
    await t.pumpAndSettle();
    expect(find.text('सुनीता वर्मा'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsNothing);

    // the strip opens the full panchang; Back comes home
    await t.enterText(find.byKey(const ValueKey('homeSearch')), '');
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('todayStrip')));
    expect(find.byType(PanchangView), findsOneWidget);
    await _back(t);
    expect(find.byKey(const ValueKey('todayStrip')), findsOneWidget);
    await _done(t);
  });

  testWidgets('home in Hindi and on a tablet', (t) async {
    await _app(t, lang: 'hi');
    await _back(t);
    expect(find.textContaining('आज · '), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'प्रश्न'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'मिलान'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'home_hi');
    await _done(t);
    await _app(t, size: tablet, lang: 'hi');
    await _back(t);
    expect(find.byKey(const ValueKey('todayStrip')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'home_tablet_hi');
    await _done(t);
  });

  testWidgets('standalone horary from a client\'s chart: Back returns to the client', (t) async {
    final ws = await _app(t);
    await _back(t);
    await _tap(t, find.text('Ramesh Kumar'));
    await _tap(t, find.text('More'));
    await _tap(t, find.text('KP horary (1–249)'));
    expect(ws.current!.rec.kind, 'now');
    expect(find.text('Horary number (1-249)'), findsOneWidget);
    await _back(t);
    expect(ws.current!.rec.name, 'Ramesh Kumar');
    expect(find.byType(NavigationBar), findsOneWidget);
    await _done(t);
  });

  testWidgets('the Now row on home shows the workspace time, not the time it was opened', (t) async {
    final ws = await _app(t);
    await _back(t);
    ws.update(() => ws.cursor = DateTime.now().toUtc().add(const Duration(minutes: 3)));
    // a later minute arrives as the clock does: the row follows without reopening the chart
    final shown = DateTime.now().toUtc().add(const Duration(minutes: 3, hours: 5, seconds: 1800));
    await t.pumpAndSettle();
    expect(find.textContaining('${shown.hour.toString().padLeft(2, '0')}:${shown.minute.toString().padLeft(2, '0')}'),
        findsWidgets);
    await _done(t);
  });

  test('the strip says when a limb ends after today', () {
    final l = lookupL(const Locale('hi'));
    rs.Moment at(int y, int m, int d, int h, int mi) =>
        rs.Moment(jd: 0, local: DateTime.utc(y, m, d, h, mi).millisecondsSinceEpoch ~/ 1000);
    expect(limbEnd(l, at(2026, 12, 10, 14, 22), '2026-12-10'), '14:22');
    expect(limbEnd(l, at(2026, 12, 11, 11, 23), '2026-12-10'), 'कल 11:23');
    expect(limbEnd(l, at(2026, 12, 12, 1, 5), '2026-12-10'), '12-12-2026 01:05');
    expect(limbEnd(lookupL(const Locale('en')), at(2027, 1, 1, 6, 0), '2026-12-31'), 'tomorrow 06:00');
  });

  testWidgets('a message shared to the app opens a new chart filled from it', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('phalit/intake'),
        (c) async => c.method == 'initial' ? {'kind': 'share', 'value': 'Anita Rao\n15/08/85\nसुबह 6:30\nPune'} : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('phalit/intake'), null));
    await _app(t);
    expect(find.text('New chart'), findsWidgets);
    expect(find.widgetWithText(TextField, 'Anita Rao'), findsOneWidget);
    expect(find.widgetWithText(TextField, '15-08-1985'), findsOneWidget);
    expect(find.widgetWithText(TextField, '06:30'), findsOneWidget);
    await _shot(t, 'share_prefill');
    await _done(t);
  });

  testWidgets('the new-chart form offers birth details on the clipboard as a chip', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async =>
        c.method == 'Clipboard.getData' ? {'text': 'Kiran Patel, 2/1/1990, शाम 7:10, Pune'} : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final ws = await _app(t);
    await _back(t);
    ws.newChart();
    await settleAll(t);
    expect(find.byKey(const ValueKey('clipFill')), findsOneWidget);
    await _shot(t, 'clipboard_chip');
    await _tap(t, find.byKey(const ValueKey('clipFill')));
    expect(find.widgetWithText(TextField, 'Kiran Patel'), findsOneWidget);
    expect(find.widgetWithText(TextField, '19:10'), findsOneWidget);
    expect(find.byKey(const ValueKey('clipFill')), findsNothing);
    await _done(t);
  });
}
