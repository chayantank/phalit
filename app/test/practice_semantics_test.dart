// Settings → Your practice: every text field names itself to a screen reader, empty or filled, on a phone (label
// above the field) and wide (label beside it). Flutter gives Android a text field's label as its
// hint text (AccessibilityNodeInfo.setHintText): TalkBack reads it, and `uiautomator dump` prints it as hint="नाम", not
// as text or content-desc (checked on the v1.0.1 release, API 36).
import 'package:app/data/db.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/branding_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (lang, width) in [('hi', 360.0), ('en', 1000.0)]) {
    testWidgets('practice fields carry their labels ($lang, $width wide)', (t) async {
      final sem = t.ensureSemantics();
      t.view.physicalSize = Size(width, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = AppSettings(ChartDb.memory())..practicePhone = '+91 00000 00000';
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
        supportedLocales: L.supportedLocales,
        locale: Locale(lang),
        home: Scaffold(body: SingleChildScrollView(child: BrandingFields(settings: s, preview: false))),
      ));
      await t.pumpAndSettle();
      final l = await L.delegate.load(Locale(lang));
      for (final label in [
        l.brandName, l.brandTitle, l.brandNameHi, l.brandTitleHi, l.brandPhone, l.brandEmail, l.brandWebsite,
        l.brandAddress,
      ]) {
        // the text field's own node (the one a screen reader focuses) has the label
        expect(
          find.semantics.byPredicate((n) => n.flagsCollection.isTextField && n.label.split('\n').first == label),
          findsOne,
          reason: label,
        );
      }
      // a filled field says both its label and its value
      expect(
        find.semantics.byPredicate((n) => n.flagsCollection.isTextField && n.label == l.brandPhone &&
            n.value == '+91 00000 00000'),
        findsOne,
      );
      sem.dispose();
    });
  }
}
