import 'package:app/data/db.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shell/chart_database.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<ChartDb> _show(WidgetTester t, {Size size = const Size(1400, 900), Locale? locale}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = ChartDb.memory()
    ..save(sampleChart()..notes = 'twin brother')
    ..save(sampleChart(name: 'Anil', tags: [])..folder = 'Family')
    ..save(sampleChart(name: 'Priya', tags: ['family'])..folder = null);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    locale: locale,
    home: Scaffold(body: ChartDatabase(db: db, engine: FakeEngine(), profileId: 'parashari_lahiri')),
  ));
  await t.pumpAndSettle();
  return db;
}

Finder _row(String name) => find.text(name);
Finder _box(String name) => find.byWidgetPredicate((w) => w is Checkbox && w.semanticLabel == 'Select $name');

void main() {
  testWidgets('search notes, folder filter, sort, keyboard cursor, pin, duplicate', (t) async {
    final db = await _show(t);
    await t.enterText(find.byType(TextField).first, 'twin');
    await t.pump();
    expect(_row('Ramesh Kumar'), findsOneWidget);
    expect(_row('Anil'), findsNothing);
    await t.enterText(find.byType(TextField).first, '');
    await t.pump();

    await t.tap(find.widgetWithText(InkWell, 'Family')); // the folder (the tag "family" is its own chip)
    await t.pump();
    expect(_row('Anil'), findsOneWidget);
    expect(_row('Priya'), findsNothing);
    await t.tap(find.widgetWithText(InkWell, 'All charts'));
    await t.pump();

    await t.tap(find.byType(OptionChip<ChartSort>));
    await t.pumpAndSettle();
    await t.tap(find.text('Name').last);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown); // cursor to the first row: Anil
    await t.pump();
    expect(find.text('Anil'), findsNWidgets(2)); // the row and the preview's title
    await t.tap(find.text('Pin'));
    await t.pump();
    expect(db.pinnedIds(), hasLength(1));
    await t.tap(find.textContaining('Duplicate'));
    await t.pump();
    expect(_row('Anil (copy)'), findsNWidgets(2)); // row and preview: the copy is selected
  });

  testWidgets('multi-select: move to folder, delete with undo', (t) async {
    final db = await _show(t);
    await t.tap(_box('Anil'));
    await t.tap(_box('Priya'));
    await t.pump();
    expect(find.text('2 selected'), findsOneWidget);

    await t.tap(find.text('Move to folder…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Research');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(db.list(folder: 'Research'), hasLength(2));

    await t.tap(find.text('Move to trash'));
    await t.pumpAndSettle();
    expect(db.list(), hasLength(1));
    expect(find.text('2 charts moved to the trash'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(db.list(), hasLength(3));
    expect(_row('Anil'), findsOneWidget);
  });

  testWidgets('phone: no keyboard on entry, the Horary folder in Hindi, two-line rows without checkboxes', (t) async {
    final db = await _show(t, size: const Size(412, 915), locale: const Locale('hi'));
    db.save(sampleChart(name: 'Q', tags: [])..folder = 'Horary');
    await t.tap(find.text('सभी कुंडलियाँ').first); // a rebuild picks up the new folder
    await t.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
    expect(find.widgetWithText(FilterChip, 'प्रश्न'), findsOneWidget);
    expect(find.text('Horary'), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.widgetWithText(ListTile, 'Ramesh Kumar'), findsOneWidget);
    expect(find.textContaining('12-03-1984 06:40 · पुणे, महाराष्ट्र'), findsWidgets); // the whole date, then the place
  });
}
