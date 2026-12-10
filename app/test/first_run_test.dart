import 'package:app/charts/chart_data.dart';
import 'package:app/data/db.dart';
import 'package:app/mobile/mobile_shell.dart' show kpTabOn;
import 'package:app/onboarding/first_run.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<AppSettings> _app(WidgetTester t, {bool onboarded = false}) async {
  t.view.physicalSize = const Size(1400, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final s = AppSettings(ChartDb.memory())..onboarded = onboarded;
  await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:', wizard: true));
  await t.pumpAndSettle();
  return s;
}

void main() {
  testWidgets('first run: choices are saved, Start opens the workspace, not shown again', (t) async {
    final s = await _app(t);
    expect(find.byType(FirstRunWizard), findsOneWidget);
    expect(find.text('Database location'), findsOneWidget); // in the step indicator
    Future<void> next() async {
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
    }

    await next();
    await t.tap(find.text('South').last); // the tile (the step's charts are previews, not buttons)
    await next();
    await t.tap(find.text('Dark'));
    await next();
    await t.tap(find.text('KP'));
    await next();
    await t.enterText(find.byType(TextField), 'kol'); // the home place, for the Now chart
    await t.pumpAndSettle();
    await t.tap(find.text('Kolkata, West Bengal, IN'));
    await t.pumpAndSettle();
    expect(s.homePlace?.name, 'Kolkata');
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
    expect(s.onboarded, isTrue);
  });

  testWidgets('Skip keeps the defaults; an onboarded database goes straight to the workspace', (t) async {
    final s = await _app(t);
    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(find.byType(Workspace), findsOneWidget);
    expect((s.onboarded, s.chartStyle, s.profileId), (true, ChartStyle.north, 'parashari_lahiri'));

    await _app(t, onboarded: true);
    expect(find.byType(FirstRunWizard), findsNothing);
  });

  testWidgets('text size and theme in one step, the wizard redrawn at the size picked; KP daily sets the third tab',
      (t) async {
    final s = await _app(t);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Text size and theme'), findsWidgets);
    final preview = find.byKey(const ValueKey('textPreview'));
    final before = t.getSize(preview).height;
    await t.tap(find.text('Large'));
    await t.pumpAndSettle();
    expect(s.zoom, closeTo(1.2, 1e-9));
    expect(t.getSize(preview).height, greaterThan(before)); // the live preview
    await t.tap(find.text('Dark'));
    await t.pumpAndSettle();
    expect(s.theme, AppTheme.dark);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(kpTabOn(s.db), isFalse); // Transit by default
    await t.tap(find.text('Do you use KP daily?'));
    await t.pumpAndSettle();
    expect(kpTabOn(s.db), isTrue);
  });
}
