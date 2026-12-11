// Backups of the chart database (a professional's client list must never be lost): consistent copies taken with
// VACUUM INTO, restore by Replace or Merge (always after an automatic copy of the current file), the daily safety
// copies, and the CSV export that the CSV import reads back.
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'db.dart';

/// Written into every backup. Keep in step with pubspec.yaml `version`.
const appVersion = '1.2.0';

/// How many daily safety copies are kept.
const keepDaily = 5;

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// `phalit-backup-2026-12-08.kundlidb`
String backupFileName([DateTime? now]) => 'phalit-backup-${_ymd(now ?? DateTime.now())}.kundlidb';

/// `phalit-charts-2026-12-08.csv`
String csvFileName([DateTime? now]) => 'phalit-charts-${_ymd(now ?? DateTime.now())}.csv';

/// A consistent copy of [db] at [path] (which must not exist), with a `kundli_backup` table naming the app and
/// schema version it was made by.
void writeBackup(ChartDb db, String path) {
  db.copyTo(path);
  final b = sqlite3.open(path);
  try {
    b.execute('CREATE TABLE kundli_backup (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    b.execute('INSERT INTO kundli_backup VALUES (?, ?), (?, ?), (?, ?)', [
      'app_version', appVersion, 'schema_version', '${ChartDb.schemaVersion}',
      'created', DateTime.now().toUtc().toIso8601String(),
    ]);
  } finally {
    b.close();
  }
}

/// [writeBackup] into a fresh temporary file; returns its bytes (for a save dialog or the share sheet).
List<int> backupBytes(ChartDb db) {
  final dir = Directory.systemTemp.createTempSync('kundli_backup');
  try {
    final f = '${dir.path}/b.kundlidb';
    writeBackup(db, f);
    return File(f).readAsBytesSync();
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// Why a file cannot be restored. [newer]: made by a newer app version (the rest: not a readable chart database).
class BackupError implements Exception {
  const BackupError(this.detail, {this.newer = false});
  final String detail;
  final bool newer;
  @override
  String toString() => detail;
}

/// What a backup holds, read without changing it.
class BackupInfo {
  const BackupInfo({required this.charts, required this.newest, required this.schemaVersion, this.appVersion});
  final int charts;

  /// The latest `modified` of its charts (UTC ISO), null when it has none.
  final String? newest;
  final int schemaVersion;

  /// Null for a database file that is not one of our backups (still restorable).
  final String? appVersion;
}

/// Checks [path] is an intact SQLite file with our charts table and a schema this app can read or migrate.
/// Throws [BackupError].
BackupInfo inspectBackup(String path) {
  final f = File(path);
  var head = const <int>[];
  if (f.existsSync() && f.lengthSync() >= 100) {
    final r = f.openSync();
    head = r.readSync(16);
    r.closeSync();
  }
  if (ascii.decode(head, allowInvalid: true) != 'SQLite format 3\u0000') throw const BackupError('not an SQLite file');
  final Database d;
  try {
    d = sqlite3.open(path, mode: OpenMode.readOnly);
  } on SqliteException catch (e) {
    throw BackupError('$e');
  }
  try {
    final check = d.select('PRAGMA quick_check').first.values.first;
    if (check != 'ok') throw BackupError('damaged: $check');
    final tables = d.select("SELECT name FROM sqlite_master WHERE type = 'table'").map((r) => r['name']).toSet();
    if (!tables.contains('charts')) throw const BackupError('no charts table');
    final v = d.select('PRAGMA user_version').first.values.first as int;
    if (v > ChartDb.schemaVersion) throw BackupError('schema version $v', newer: true);
    final r = d.select('SELECT count(*) AS n, max(modified) AS newest FROM charts WHERE deleted_at IS NULL').first;
    final app = tables.contains('kundli_backup')
        ? (d.select("SELECT value FROM kundli_backup WHERE key = 'app_version'").firstOrNull?['value'] as String?)
        : null;
    return BackupInfo(charts: r['n'] as int, newest: r['newest'] as String?, schemaVersion: v, appVersion: app);
  } on SqliteException catch (e) {
    throw BackupError('$e');
  } finally {
    d.close();
  }
}

/// Tables in parent-first order (deleted in reverse, filled forward: the foreign keys hold throughout).
const _tables = [
  'charts', 'tags', 'chart_tags', 'events', 'horary', 'report_log', 'matches', 'profiles', 'report_presets', 'layouts', 'settings',
];

/// Restores [backupPath] into [db]. First writes an automatic copy of [db] into [safetyDir] (returned path);
/// nothing is changed if that fails. [merge]: charts whose id is not in [db] are added, and where both have a chart
/// the newer `modified` wins (its tags, events, horary and report log come with it); profiles, presets and layouts missing here
/// are added; settings stay, except that a database with no charts before takes the backup's mode (none = ज्योतिषी:
/// a fresh install that skipped the first run is सामान्य). Otherwise every table is replaced by the backup's. One transaction: all or nothing.
/// Returns (charts added or replaced, the automatic copy).
(int, String) restoreBackup(ChartDb db, String backupPath, Directory safetyDir, {required bool merge}) {
  inspectBackup(backupPath);
  safetyDir.createSync(recursive: true);
  final stamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-').substring(0, 19);
  final safety = '${safetyDir.path}/before-restore-$stamp.kundlidb';
  writeBackup(db, safety);

  // migrate a copy (never the user's file) to this schema, so both sides have the same columns
  final tmp = Directory.systemTemp.createTempSync('kundli_restore');
  final src = '${tmp.path}/r.db';
  File(backupPath).copySync(src); // a closed file, not a database in use
  ChartDb.open(src).db.close();
  final m = db.db;
  m.execute('ATTACH DATABASE ? AS b', [src]);
  try {
    List<String> cols(String t) => m.select('PRAGMA main.table_info($t)').map((r) => r['name'] as String).toList();
    m.execute('BEGIN');
    try {
      late int n;
      if (merge) {
        if (m.select('SELECT 1 FROM main.charts WHERE deleted_at IS NULL LIMIT 1').isEmpty) {
          m.execute("INSERT OR REPLACE INTO main.settings (key, value) "
              "VALUES ('mode', coalesce((SELECT value FROM b.settings WHERE key = 'mode'), 'pro'))");
        }
        // the backup's chart where it is new here or newer than ours
        const pick = 'SELECT b.charts.id FROM b.charts LEFT JOIN main.charts mc ON mc.id = b.charts.id '
            'WHERE mc.id IS NULL OR b.charts.modified > mc.modified';
        m.execute('CREATE TEMP TABLE pick AS $pick');
        n = m.select('SELECT count(*) AS n FROM temp.pick').first['n'] as int;
        // an upsert, not REPLACE: REPLACE deletes the row first, which a match referring to it forbids
        final cc = cols('charts');
        m.execute('INSERT INTO main.charts (${cc.join(',')}) SELECT ${cc.join(',')} FROM b.charts '
            'WHERE id IN temp.pick ON CONFLICT(id) DO UPDATE SET ${cc.skip(1).map((k) => '$k = excluded.$k').join(', ')}');
        m.execute('INSERT OR IGNORE INTO main.tags (name) SELECT name FROM b.tags');
        m.execute('DELETE FROM main.chart_tags WHERE chart_id IN temp.pick');
        m.execute('INSERT OR IGNORE INTO main.chart_tags SELECT ct.chart_id, mt.id FROM b.chart_tags ct '
            'JOIN b.tags bt ON bt.id = ct.tag_id JOIN main.tags mt ON mt.name = bt.name WHERE ct.chart_id IN temp.pick');
        m.execute('DELETE FROM main.events WHERE chart_id IN temp.pick');
        m.execute('INSERT INTO main.events (chart_id, date, kind, note) '
            'SELECT chart_id, date, kind, note FROM b.events WHERE chart_id IN temp.pick');
        m.execute('DELETE FROM main.report_log WHERE chart_id IN temp.pick');
        m.execute('INSERT INTO main.report_log (chart_id, sent, model, file_name, via, options) '
            'SELECT chart_id, sent, model, file_name, via, options FROM b.report_log WHERE chart_id IN temp.pick');
        final h = cols('horary').join(',');
        m.execute('INSERT OR REPLACE INTO main.horary ($h) SELECT $h FROM b.horary WHERE chart_id IN temp.pick');
        for (final t in ['profiles', 'report_presets', 'layouts']) {
          final c = cols(t).join(',');
          m.execute('INSERT OR IGNORE INTO main.$t ($c) SELECT $c FROM b.$t');
        }
        m.execute('DROP TABLE temp.pick');
      } else {
        for (final t in _tables.reversed) {
          m.execute('DELETE FROM main.$t');
        }
        for (final t in _tables) {
          final c = cols(t).join(',');
          m.execute('INSERT INTO main.$t ($c) SELECT $c FROM b.$t');
        }
        n = m.select('SELECT count(*) AS n FROM main.charts WHERE deleted_at IS NULL').first['n'] as int;
      }
      m.execute('COMMIT');
      return (n, safety);
    } catch (_) {
      m.execute('ROLLBACK');
      m.execute('DROP TABLE IF EXISTS temp.pick');
      rethrow;
    }
  } finally {
    m.execute('DETACH DATABASE b');
    tmp.deleteSync(recursive: true);
  }
}

/// Where the automatic copies live: `backups` in the app-support folder [support].
Directory safetyDirIn(String support) => Directory('$support/backups');
Future<Directory> safetyDir() async => safetyDirIn((await getApplicationSupportDirectory()).path);

/// The automatic copies in [dir] (daily and before-restore), newest first.
List<File> safetyCopies(Directory dir) {
  if (!dir.existsSync()) return [];
  final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.kundlidb')).toList();
  return files..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
}

/// Today's safety copy `daily-YYYY-MM-DD.kundlidb` in [dir], once a day; only the newest [keepDaily] are kept.
/// Returns the copy made, or null when today's exists.
String? dailyBackup(ChartDb db, Directory dir, {DateTime? now}) {
  dir.createSync(recursive: true);
  final path = '${dir.path}/daily-${_ymd(now ?? DateTime.now())}.kundlidb';
  final made = File(path).existsSync() ? null : path;
  if (made != null) writeBackup(db, made);
  // the date in the name sorts them
  final daily = dir.listSync().whereType<File>().where((f) => RegExp(r'daily-\d{4}-\d\d-\d\d\.kundlidb$').hasMatch(f.path))
      .toList()..sort((a, b) => b.path.compareTo(a.path));
  for (final f in daily.skip(keepDaily)) {
    f.deleteSync();
  }
  return made;
}

// ---------------------------------------------------------------- CSV

/// Charts as CSV in the layout the CSV import reads (engine_rs/src/import.rs): name, date, time, place, lat, lon,
/// tz (the stored UTC offset, so the birth moment round-trips exactly), gender, notes, tags (`;`-separated), phone,
/// email.
/// The place as the UI shows it ([hindi]: Devanagari). Not carried: id, folder, accuracy, profile and overrides (use a
/// backup or `.kundli.json` for those).
String exportCsv(List<ChartRecord> charts, {bool hindi = false}) {
  String cell(Object? v) {
    final s = '${v ?? ''}';
    return s.contains(RegExp('[",\r\n]')) || s != s.trim() ? '"${s.replaceAll('"', '""')}"' : s;
  }

  String offset(int s) {
    final a = s.abs(), h = a ~/ 3600, m = a % 3600 ~/ 60, sec = a % 60;
    String two(int x) => x.toString().padLeft(2, '0');
    return '${s < 0 ? '-' : '+'}${two(h)}:${two(m)}${sec == 0 ? '' : ':${two(sec)}'}';
  }

  return [
    'name,date,time,place,lat,lon,tz,gender,notes,tags,phone,email',
    for (final c in charts)
      [
        c.name, c.birthLocal.substring(0, 10), c.birthLocal.substring(11), c.placeFor(hindi: hindi), c.lat, c.lon,
        offset(c.utcOffsetS), c.sex ?? '', c.notes ?? '', c.tags.join(';'), c.phone ?? '', c.email ?? '',
      ].map(cell).join(','),
  ].join('\r\n');
}
