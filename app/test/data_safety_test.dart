import 'dart:convert';
import 'dart:io';

import 'package:app/data/backup.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/data/error_log.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/settings/settings_screen.dart';
import 'package:app/src/rust/api/atlas.dart' as atlas;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';

import 'fake_engine.dart';

/// Invented people only.
ChartRecord _chart(String name, {String modified = '2026-01-01T00:00:00.000Z'}) =>
    ChartRecord.fromJson(sampleChart(name: name).toJson()..['modified'] = modified);

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('kundli_safety'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('backup carries a header; Replace restores it after an automatic copy of the current file', () {
    final db = ChartDb.memory()
      ..save(_chart('Asha Testwala'))
      ..save(_chart('Bimal Sampleson'))
      ..setSetting('astrologer_name', 'Old Name');
    final b = '${tmp.path}/${backupFileName(DateTime(2026, 12, 8))}';
    expect(b, endsWith('phalit-backup-2026-12-08.kundlidb'));
    writeBackup(db, b);
    final info = inspectBackup(b);
    expect((info.charts, info.appVersion, info.schemaVersion), (2, appVersion, ChartDb.schemaVersion));

    final c = _chart('Chandra Later');
    db
      ..save(c)
      ..trash(db.list().firstWhere((x) => x.name == 'Asha Testwala').id)
      ..setSetting('astrologer_name', 'New Name');
    final (n, safety) = restoreBackup(db, b, Directory('${tmp.path}/safety'), merge: false);
    expect(n, 2);
    expect(db.list().map((x) => x.name).toSet(), {'Asha Testwala', 'Bimal Sampleson'});
    expect(db.list().first.tags, ['vip']);
    expect(db.setting('astrologer_name'), 'Old Name');
    // the replaced state is kept in the automatic copy
    final kept = ChartDb.open(safety);
    expect(kept.get(c.id)?.name, 'Chandra Later');
    kept.db.close();
  });

  test('Merge adds new charts, keeps the newer copy on conflict, keeps settings', () {
    final old = _chart('Dev Olderman', modified: '2026-01-01T00:00:00.000Z');
    final mine = _chart('Esha Mine', modified: '2026-05-01T00:00:00.000Z');
    final src = ChartDb.memory()
      ..save(ChartRecord.fromJson(old.toJson()..['name'] = 'Dev Newerman'..['modified'] = '2026-03-01T00:00:00.000Z'))
      ..save(ChartRecord.fromJson(mine.toJson()..['name'] = 'Esha Stale'..['modified'] = '2026-02-01T00:00:00.000Z'))
      ..save(_chart('Farah Added')..tags = ['merged'])
      ..setSetting('theme', 'dark');
    final b = '${tmp.path}/b.kundlidb';
    writeBackup(src, b);

    final db = ChartDb.memory()
      ..save(old)
      ..save(mine)
      ..save(_chart('Gopal Untouched'))
      ..setSetting('theme', 'light');
    final (n, safety) = restoreBackup(db, b, tmp, merge: true);
    expect(n, 2); // Dev updated, Farah added
    expect(db.list().map((x) => x.name).toSet(), {'Dev Newerman', 'Esha Mine', 'Farah Added', 'Gopal Untouched'});
    expect(db.list().firstWhere((x) => x.name == 'Farah Added').tags, ['merged']);
    expect(db.setting('theme'), 'light');
    expect(File(safety).existsSync(), isTrue);
  });

  test('corrupt, foreign and newer files are refused and change nothing', () {
    final db = ChartDb.memory()..save(_chart('Hari Keepme'));
    final junk = File('${tmp.path}/junk.kundlidb')..writeAsBytesSync(List.generate(4096, (i) => i * 7 % 251));
    final good = '${tmp.path}/good.kundlidb';
    writeBackup(db, good);
    final bytes = File(good).readAsBytesSync();
    final cut = File('${tmp.path}/cut.kundlidb')
      ..writeAsBytesSync([...bytes.take(100), ...List.filled(bytes.length - 100, 0x5a)]);
    final other = '${tmp.path}/other.db';
    sqlite3.open(other)
      ..execute('CREATE TABLE notes (x)')
      ..close();
    final newer = '${tmp.path}/newer.db';
    db.copyTo(newer);
    sqlite3.open(newer)
      ..execute('PRAGMA user_version = 99')
      ..close();

    for (final p in [junk.path, cut.path, other, '${tmp.path}/missing.kundlidb']) {
      expect(() => inspectBackup(p), throwsA(isA<BackupError>().having((e) => e.newer, 'newer', isFalse)), reason: p);
      expect(() => restoreBackup(db, p, Directory('${tmp.path}/s'), merge: false), throwsA(isA<BackupError>()));
    }
    expect(() => inspectBackup(newer), throwsA(isA<BackupError>().having((e) => e.newer, 'newer', isTrue)));
    expect(db.list().single.name, 'Hari Keepme');
    expect(Directory('${tmp.path}/s').existsSync(), isFalse); // nothing written for a refused file
  });

  test('daily safety copies: one per day, the newest 5 kept', () {
    final db = ChartDb.memory()..save(_chart('Indu Daily'));
    final dir = Directory('${tmp.path}/backups');
    for (var d = 1; d <= 7; d++) {
      expect(dailyBackup(db, dir, now: DateTime(2026, 12, d)), isNotNull);
    }
    expect(dailyBackup(db, dir, now: DateTime(2026, 12, 7)), isNull); // already made today
    File('${dir.path}/before-restore-x.kundlidb').writeAsStringSync('kept'); // not a daily copy: never rotated
    dailyBackup(db, dir, now: DateTime(2026, 12, 8));
    final names = dir.listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
    expect(names, [
      'before-restore-x.kundlidb',
      for (var d = 4; d <= 8; d++) 'daily-2026-12-0$d.kundlidb',
    ]);
    expect(inspectBackup('${dir.path}/daily-2026-12-08.kundlidb').charts, 1);
  });

  test('error log: appends, redacts dates and coordinates, caps by rotating', () {
    ErrorLog.init(tmp.path);
    ErrorLog.maxBytes = 2000;
    addTearDown(() {
      ErrorLog.file = null;
      ErrorLog.maxBytes = 256 * 1024;
    });
    ErrorLog.add(const FormatException('birth_local "1984-03-12T06:40:00" at 18.5204, 73.8567'));
    expect(ErrorLog.read(), allOf(contains('<date>'), contains('<n>'), isNot(contains('1984')), isNot(contains('18.52'))));
    for (var i = 0; i < 200; i++) {
      ErrorLog.add(StateError('failure number $i'));
    }
    final cur = File('${tmp.path}/errors.log'), old = File('${tmp.path}/errors.1.log');
    expect(old.existsSync(), isTrue);
    expect(cur.lengthSync() + old.lengthSync(), lessThan(2 * 2000 + 200));
    expect(ErrorLog.read(), contains('failure number 199'));
  });

  group('CSV export', () {
    setUpAll(() async {
      await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
      atlas.atlasOpen(path: 'assets/atlas/places_ship.sqlite');
    });

    test('round-trips through the CSV import', () async {
      final a = sampleChart(name: 'Jaya "JJ" Example, Jr.')..notes = 'said "hi", then\nleft';
      // an unmatched place with a seconds offset west of UT
      final birth = DateTime.utc(1975, 7, 4, 23, 5, 9);
      const off = -(4 * 3600 + 56 * 60 + 2);
      final b = ChartRecord(
        name: 'Kiran Fictional', sex: 'f', birthLocal: '1975-07-04T23:05:09', placeName: 'Nowhere Hamlet',
        lat: -12.345678, lon: -45.678901, tzZone: 'manual', utcOffsetS: off,
        jdUt: 2440587.5 + (birth.millisecondsSinceEpoch / 1000 - off) / 86400, profileId: 'kp',
        tags: ['follow up', 'vip'],
      );
      final csv = exportCsv([a, b]);
      final r = await Engine().importCsv(utf8.encode(csv));
      expect(r.warnings, isEmpty);
      expect(r.rows.map((x) => x.error), [null, null]);
      final got = [for (final x in r.rows) jsonDecode(x.recordJson!) as Map<String, Object?>];
      for (final (c, m) in [(a, got[0]), (b, got[1])]) {
        expect((m['name'], m['sex'], m['birth_local'], m['notes'], (m['tags'] as List).join(';'), m['utc_offset_s']),
            (c.name, c.sex, c.birthLocal, c.notes, c.tags.join(';'), c.utcOffsetS));
        expect((m['lat'] as num) - c.lat, closeTo(0, 1e-9));
        expect((m['lon'] as num) - c.lon, closeTo(0, 1e-9));
        expect((m['jd_ut'] as num) - c.jdUt, closeTo(0, 1e-6));
      }
    });
  });

  for (final lang in ['en', 'hi']) {
    for (final (label, size, touch) in [('phone', const Size(360, 800), true), ('desktop', const Size(1366, 768), false)]) {
      testWidgets('settings "Your data" section, $lang $label: all rows shown, no overflow', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final s = AppSettings(ChartDb.memory());
        await t.pumpWidget(MaterialApp(
          locale: Locale(lang),
          theme: buildTheme(Brightness.light, touch: touch, hindi: lang == 'hi'),
          localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
          supportedLocales: L.supportedLocales,
          home: SettingsScreen(settings: s, dbPath: ':memory:'),
        ));
        await t.pumpAndSettle();
        final l = lookupL(Locale(lang));
        if (touch) {
          // a phone: Settings is a list of pages; Data and backup opens on its own, under its title
          await t.tap(find.byKey(const ValueKey('settings_data')));
          await t.pumpAndSettle();
        }
        for (final text in [l.pol3DataBackup, l.dataRestore, l.dataExportCsv, l.dataAutoCopies, l.dataView, l.dataSaveShare]) {
          await t.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(find.text(l.dataBackup), findsNWidgets(2)); // the row label and its button
        expect(t.takeException(), isNull);
      });
    }
  }
}
