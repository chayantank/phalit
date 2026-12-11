import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/charts/chart_data.dart';
import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart' show kpTabOn;
import 'package:app/onboarding/first_run.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<AppSettings> _app(WidgetTester t, {bool onboarded = false, Size size = const Size(1400, 1200), String? lang})
    async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final s = AppSettings(ChartDb.memory())..onboarded = onboarded;
  if (lang != null) s.language = lang;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:', wizard: true));
  await t.pumpAndSettle();
  return s;
}

/// SHOTS=1: every step on a 360×740 phone in Hindi, into FIRST_RUN_SHOTS (default build/first_run_shots).
final _shots = Platform.environment['SHOTS'] == '1';
final _shotDir = Platform.environment['FIRST_RUN_SHOTS'] ?? 'build/first_run_shots';

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 3);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotDir/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('first run: choices are saved, Start opens the workspace, not shown again', (t) async {
    final s = await _app(t);
    expect(find.byType(FirstRunWizard), findsOneWidget);
    expect(find.text('Database location'), findsOneWidget); // in the step indicator
    expect(find.text('Home place'), findsNothing); // not asked: the last chart's place until one is set
    Future<void> next() async {
      await t.tap(find.byKey(const ValueKey('wizardNext')));
      await t.pumpAndSettle();
    }

    await next();
    expect(s.modeChoice, isNull); // आप कौन हैं: nothing preselected
    await t.tap(find.byKey(const ValueKey('mode_pro'))); // the profile and practice steps follow
    await t.pumpAndSettle();
    await next();
    await t.tap(find.byKey(const ValueKey('carouselNext'))); // North → South
    await t.pumpAndSettle();
    expect(s.chartStyle, ChartStyle.south);
    await next();
    expect(s.theme, AppTheme.system); // following the phone by default, listed first
    await t.tap(find.byKey(const ValueKey('carouselNext'))); // System → Light → Dark
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('carouselNext')));
    await t.pumpAndSettle();
    expect(s.theme, AppTheme.dark);
    await next();
    await t.tap(find.text('KP'));
    await next();
    expect(find.textContaining('You can change this later in Settings'), findsOneWidget); // the practice step
    await next();
    expect(find.text('Start'), findsOneWidget); // the last step: the database file
    await t.tap(find.text('Language')); // back to step 1 through the indicator
    await t.pumpAndSettle();
    await t.tap(find.text('हिन्दी')); // the wizard switches to Hindi at once; North is preselected for Hindi
    await t.pumpAndSettle();
    expect(find.text('फलित में आपका स्वागत है'), findsOneWidget);
    expect((s.language, s.chartStyle, s.theme, s.profileId), ('hi', ChartStyle.north, AppTheme.dark, 'kp'));
    await t.tap(find.text('डेटाबेस का स्थान').first);
    await t.pumpAndSettle();
    await t.tap(find.text('शुरू करें'));
    await t.pumpAndSettle();
    expect(find.byType(Workspace), findsOneWidget);
    expect((s.onboarded, s.homePlace, s.mode), (true, null, AppMode.pro));
  });

  testWidgets('Skip keeps the defaults; an onboarded database goes straight to the workspace', (t) async {
    final s = await _app(t);
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.byType(Workspace), findsOneWidget);
    expect((s.onboarded, s.chartStyle, s.profileId, s.mode), (true, ChartStyle.north, 'parashari_lahiri', AppMode.basic));

    await _app(t, onboarded: true);
    expect(find.byType(FirstRunWizard), findsNothing);
  });

  testWidgets('theme carousel and text size in one step, the wizard redrawn at the size picked; KP daily sets the '
      'third tab', (t) async {
    final s = await _app(t);
    s.mode = AppMode.pro; // the KP switch is on the ज्योतिषी-only profile step
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Text size and theme'), findsWidgets);
    final title = find.text('Text size and theme').last;
    final before = t.getSize(title).height;
    await t.tap(find.text('Large'));
    await t.pumpAndSettle();
    expect(s.zoom, closeTo(1.2, 1e-9));
    expect(t.getSize(title).height, greaterThan(before)); // the live preview: the wizard itself
    await t.drag(find.byType(PageView), const Offset(-500, 0)); // a swipe: System → Light
    await t.pumpAndSettle();
    expect(s.theme, AppTheme.light);
    await t.tap(find.byKey(const ValueKey('carouselPrev')));
    await t.pumpAndSettle();
    expect(s.theme, AppTheme.system);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(kpTabOn(s.db), isFalse); // Transit by default
    await t.tap(find.text('Do you use KP daily?'));
    await t.pumpAndSettle();
    expect(kpTabOn(s.db), isTrue);
  });

  // a phone: the bottom bar on every step, nothing overflowing, the carousels without scrolling
  for (final size in [const Size(360, 640), const Size(360, 740)]) {
    for (final lang in ['hi', 'en']) {
      testWidgets('phone ${size.height.toInt()} $lang: Back / Skip / Next pinned on every step', (t) async {
        final s = await _app(t, size: size, lang: lang);
        final next = find.byKey(const ValueKey('wizardNext'));
        // nothing chosen on आप कौन हैं: सामान्य, so no profile or practice step
        final steps = 4 + (Platform.isAndroid ? 0 : 1);
        for (var i = 0; i < steps; i++) {
          expect(t.takeException(), isNull, reason: 'step ${i + 1}');
          for (final b in [next, find.byType(TextButton).last]) {
            final r = t.getRect(b);
            expect(r.bottom, lessThanOrEqualTo(size.height), reason: 'step ${i + 1}');
            expect(r.top, greaterThan(size.height - 80), reason: 'pinned at the bottom, step ${i + 1}');
          }
          if (_shots && lang == 'hi' && size.height == 740) await _shot(t, '${i + 1}_step');
          if (i == 2 || i == 3) {
            // the carousel fills the step: nothing scrolls
            expect(find.byType(Scrollable).evaluate().where((e) => (e.widget as Scrollable).axis == Axis.vertical),
                isEmpty);
            if (_shots && lang == 'hi' && size.height == 740) {
              await t.tap(find.byKey(const ValueKey('carouselNext')));
              await t.pumpAndSettle();
              await _shot(t, '${i + 1}_step_b');
            }
          }
          if (i < steps - 1) {
            await t.tap(next);
            await t.pumpAndSettle();
          }
        }
        expect(find.text(lang == 'hi' ? 'शुरू करें' : 'Start'), findsOneWidget);
        await t.tap(next);
        await t.pumpAndSettle();
        expect(s.onboarded, isTrue);
        expect(s.homePlace, isNull);
        expect(s.mode, AppMode.basic); // Next without a choice, as Skip

      });
    }
  }

  testWidgets('phone: language choices side by side; a swipe changes the chart style', (t) async {
    final s = await _app(t, size: const Size(360, 740), lang: 'hi');
    expect(t.getRect(find.text('हिन्दी')).top, closeTo(t.getRect(find.text('English')).top, 4)); // one row
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const ValueKey('wizardNext')));
      await t.pumpAndSettle();
    }
    await t.drag(find.byType(PageView), const Offset(-300, 0));
    await t.pumpAndSettle();
    expect(s.chartStyle, ChartStyle.south);
    await t.tap(find.byKey(const ValueKey('carouselNext')));
    await t.pumpAndSettle();
    expect(s.chartStyle, ChartStyle.east);
    expect(t.widget<IconButton>(find.byKey(const ValueKey('carouselNext'))).onPressed, isNull); // the last one
  });
}
