import 'dart:convert';
import 'dart:io';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/import/import_screen.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

const _fixtures = '../engine_rs/tests/fixtures/import';

/// The real Rust import (release library, see shell_test.dart) with the shipped atlas.
void main() {
  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    atlas.atlasOpen(path: 'assets/atlas/places_ship.sqlite');
  });

  testWidgets('preview: warnings and errors per chart and row; error rows cannot be ticked; saves the ticked ones',
      (t) async {
    t.view.physicalSize = const Size(1200, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = ChartDb.memory();
    final known = sampleChart(name: 'Delhi LMT');
    db.save(ChartRecord.fromJson(known.toJson()..['birth_local'] = '1901-09-22T05:45:00'));
    final files = [
      for (final f in Directory(_fixtures).listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path)))
        (f.uri.pathSegments.last, f.readAsBytesSync()),
      ('mine.kundli.json', utf8.encode(db.exportJson([sampleChart(name: 'From JSON')], (_) => {}))),
    ];
    int? saved;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => saved = await Navigator.of(c).push<int>(MaterialPageRoute(
              builder: (_) => ImportScreen(files: files, db: db, engine: Engine(), profileId: 'kp'))),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500)); // past the route transition (the first frame is offstage)
    for (var i = 0; find.byType(LoadingState).evaluate().isNotEmpty; i++) {
      if (i == 500) fail('import still running after 10 s');
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    await t.pumpAndSettle();

    Finder boxOf(String text) => find.byWidgetPredicate((w) => w is Checkbox && w.semanticLabel == text);
    Checkbox box(String text) => t.widget<Checkbox>(boxOf(text));
    expect(box('bad_minutes.jhd').onChanged, isNull); // a .jhd that cannot be read
    expect(box('bad_minutes.jhd').value, isFalse);
    expect(box('charts.csv, line 9').onChanged, isNull); // "Bad date"
    expect(find.textContaining('charts.csv, line'), findsWidgets);
    expect(box('Sydney DST').value, isTrue);
    expect(box('Delhi LMT').value, isFalse); // already in the database
    expect(find.textContaining('already in the database'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ warnings?$')), findsWidgets); // engine warnings shown per chart
    expect(box('From JSON').value, isTrue);

    final ticked = find.byWidgetPredicate((w) => w is Checkbox && w.value == true).evaluate().length;
    await t.tap(boxOf('Sydney DST'));
    await t.pump();
    await t.tap(find.textContaining('Import ${ticked - 1} charts'));
    await t.pumpAndSettle();

    expect(saved, ticked - 1);
    final all = db.list();
    expect(all, hasLength(ticked)); // + the chart that was there
    expect(all.where((c) => c.name == 'Sydney DST'), isEmpty);
    final std = all.firstWhere((c) => c.name == 'Sample Native');
    expect(std.profileId, 'kp');
    expect(std.birthLocal, '2001-06-15T10:45:00');
    expect(all.firstWhere((c) => c.name == 'From JSON').profileId, 'parashari_lahiri'); // its own profile kept
  });

  testWidgets('a .kundli.json chart whose id exists never replaces it', (t) async {
    t.view.physicalSize = const Size(1200, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = ChartDb.memory();
    final old = sampleChart(name: 'Old export');
    final file = utf8.encode(db.exportJson([old], (_) => {}));
    db.save(ChartRecord.fromJson(old.toJson()..['name'] = 'Edited since')); // same id, newer in the database
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: ImportScreen(files: [('old.kundli.json', file)], db: db, engine: FakeEngine(), profileId: 'kp'),
    ));
    await t.pumpAndSettle();
    final box = find.byWidgetPredicate((w) => w is Checkbox && w.semanticLabel == 'Old export');
    expect(t.widget<Checkbox>(box).value, isFalse); // flagged as already there
    expect(find.textContaining('already in the database'), findsOneWidget);
    await t.tap(box); // the user wants it anyway
    await t.pump();
    await t.tap(find.textContaining('Import 1 chart'));
    await t.pumpAndSettle();
    expect(db.get(old.id)!.name, 'Edited since'); // untouched
    expect(db.list().map((c) => c.name), unorderedEquals(['Edited since', 'Old export'])); // saved as a new chart
  });

  testWidgets('import: the same person in Devanagari, 5 minutes later, is flagged as already there', (t) async {
    t.view.physicalSize = const Size(1200, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = ChartDb.memory()..save(sampleChart()); // Ramesh Kumar 12-03-1984 06:40
    final again = ChartRecord.fromJson(sampleChart(name: 'रमेश कुमार').toJson()..['birth_local'] = '1984-03-12T06:45:00');
    final file = utf8.encode(db.exportJson([again], (_) => {}));
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: ImportScreen(files: [('again.kundli.json', file)], db: db, engine: FakeEngine(), profileId: 'kp'),
    ));
    await t.pumpAndSettle();
    final box = find.byWidgetPredicate((w) => w is Checkbox && w.semanticLabel == 'रमेश कुमार');
    expect(t.widget<Checkbox>(box).value, isFalse);
  });
}
