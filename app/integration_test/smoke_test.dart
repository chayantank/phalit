// On a device or emulator: launch → first run → a new chart → it opens. An in-memory database, so the device's own
// charts are never touched. Run from app/:
//   flutter drive --profile -d <device> --driver=test_driver/integration_test.dart --target=integration_test/smoke_test.dart
// --profile builds the Rust library for the device's ABI only (~2 GB; `flutter test` in debug builds all four, ~12 GB).
// Installing it over a release-signed Phalit uninstalls that first (its charts go): back up first.
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/workspace.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launch → create a chart → open it', (t) async {
    t.testTextInput.register(); // a device binding leaves the test keyboard off: enterText would type nowhere
    final engine = await Engine.start();
    final s = AppSettings(ChartDb.memory())..language = 'en';
    await t.pumpWidget(KundliApp(settings: s, engine: engine, dbPath: ':memory:', wizard: true));
    await t.pumpAndSettle();

    await t.tap(find.text('Skip'));
    await t.pumpAndSettle();
    expect(s.onboarded, isTrue);

    await t.tap(find.byKey(const ValueKey('homeNewChart')).first);
    await t.pumpAndSettle();
    Finder field(String label) => find
        .descendant(
          of: find.ancestor(of: find.text(label).first, matching: find.byType(Column)).first,
          matching: find.byType(EditableText),
        )
        .first;
    await t.enterText(field('Name'), 'Kiran Testwala');
    await t.tap(find.text('Female'));
    await t.enterText(field('Date'), '21-09-1990');
    await t.enterText(field('Local time'), '14:25');
    await t.enterText(field('Place'), 'Nashik');
    await t.pumpAndSettle();
    await t.testTextInput.receiveAction(TextInputAction.done); // the atlas's top hit
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('entrySave')));
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 30));

    final ws = t.state<WorkspaceState>(find.byType(Workspace, skipOffstage: false));
    expect(ws.db.list().single.name, 'Kiran Testwala');
    expect(ws.current!.rec.name, 'Kiran Testwala');
    // सामान्य (Skip) opens a new chart on its chart tab: the lagna from the real engine
    await t.tap(find.text('Chart').last);
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 30));
    expect(find.text('Ascendant Sagittarius · '), findsOneWidget);
  });
}
