// Chart database: one local SQLite file. Package `sqlite3`: FFI, bundles a current SQLite on Windows,
// macOS and Android (same features everywhere), synchronous, no code generation; it is the base drift builds on.
import 'dart:convert';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

import '../l10n/terms.dart';
import '../src/rust/api/atlas.dart' show Place;
import 'places.dart' show hindiLabelOf, userPlaceHindi;

const _schema = '''
CREATE TABLE IF NOT EXISTS charts (
  id TEXT PRIMARY KEY, kind TEXT NOT NULL DEFAULT 'natal', name TEXT NOT NULL, sex TEXT,
  birth_local TEXT NOT NULL, place_name TEXT NOT NULL, place_id INTEGER, lat REAL NOT NULL, lon REAL NOT NULL,
  country TEXT, admin1 TEXT, tz_zone TEXT NOT NULL, tz_choice TEXT, utc_offset_s INTEGER NOT NULL,
  jd_ut REAL NOT NULL, accuracy TEXT, uncertainty_min INTEGER, profile_id TEXT NOT NULL,
  overrides TEXT NOT NULL DEFAULT '{}', folder TEXT, notes TEXT,
  created TEXT NOT NULL, modified TEXT NOT NULL, opened TEXT, summary_cache TEXT, deleted_at TEXT,
  pinned INTEGER NOT NULL DEFAULT 0, place_name_hi TEXT, phone TEXT, email TEXT);
CREATE TABLE IF NOT EXISTS tags (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE);
CREATE TABLE IF NOT EXISTS chart_tags (chart_id TEXT NOT NULL REFERENCES charts(id) ON DELETE CASCADE,
  tag_id INTEGER NOT NULL REFERENCES tags(id), PRIMARY KEY (chart_id, tag_id));
CREATE TABLE IF NOT EXISTS events (id INTEGER PRIMARY KEY, chart_id TEXT NOT NULL REFERENCES charts(id) ON DELETE CASCADE,
  date TEXT NOT NULL, kind TEXT NOT NULL, note TEXT);
CREATE TABLE IF NOT EXISTS horary (chart_id TEXT PRIMARY KEY REFERENCES charts(id) ON DELETE CASCADE,
  number INTEGER, question TEXT, event TEXT, author TEXT, verdict_cache TEXT, client_id TEXT);
CREATE TABLE IF NOT EXISTS matches (id INTEGER PRIMARY KEY, groom_id TEXT REFERENCES charts(id),
  bride_id TEXT REFERENCES charts(id), options TEXT, notes TEXT);
CREATE TABLE IF NOT EXISTS profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL, builtin INTEGER NOT NULL,
  options TEXT NOT NULL, version INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS report_presets (id TEXT PRIMARY KEY, name TEXT NOT NULL, spec TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS layouts (id TEXT PRIMARY KEY, name TEXT NOT NULL, spec TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS place_names_hi (place_id INTEGER PRIMARY KEY, name_hi TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS report_log (id INTEGER PRIMARY KEY, chart_id TEXT NOT NULL REFERENCES charts(id) ON DELETE CASCADE,
  sent TEXT NOT NULL, model TEXT NOT NULL, file_name TEXT NOT NULL, via TEXT NOT NULL, options TEXT NOT NULL);
CREATE INDEX IF NOT EXISTS charts_birth ON charts(birth_local);
CREATE INDEX IF NOT EXISTS report_log_chart ON report_log(chart_id, sent);
''';

/// Columns of `charts` that a chart carries around (all of them but the cache and the trash stamp).
const _cols = [
  'id', 'kind', 'name', 'sex', 'birth_local', 'place_name', 'place_name_hi', 'place_id', 'lat', 'lon', 'country', 'admin1',
  'tz_zone', 'tz_choice', 'utc_offset_s', 'jd_ut', 'accuracy', 'uncertainty_min', 'profile_id', 'overrides',
  'folder', 'notes', 'created', 'modified', 'opened', 'phone', 'email',
];

/// One chart. Truth = `birthLocal` (clock time as typed, "YYYY-MM-DDTHH:MM:SS", no zone) + place + `tzChoice`;
/// `jdUt` and `utcOffsetS` are derived and stored.
class ChartRecord {
  ChartRecord({
    String? id,
    this.kind = 'natal',
    required this.name,
    this.sex,
    required this.birthLocal,
    required this.placeName,
    this.placeNameHi,
    this.placeId,
    required this.lat,
    required this.lon,
    this.country,
    this.admin1,
    required this.tzZone,
    this.tzChoice,
    required this.utcOffsetS,
    required this.jdUt,
    this.accuracy,
    this.uncertaintyMin,
    required this.profileId,
    this.overrides = const {},
    this.folder,
    this.notes,
    String? created,
    String? modified,
    this.opened,
    this.tags = const [],
    this.phone,
    this.email,
  })  : id = id ?? newId(),
        created = created ?? _now(),
        modified = modified ?? _now();

  final String id, kind, name, birthLocal, placeName, tzZone, profileId, created;
  String modified;
  String? sex, country, admin1, accuracy, folder, notes, opened;

  /// The client's mobile, `+` and digits with the country code ([normalisePhone]), and e-mail; both optional.
  String? phone, email;

  /// The atlas's Hindi name of the place ("जयपुर, राजस्थान"), filled by [ChartDb.save] from [placeId]; '' = the atlas
  /// has none. Show places with [placeFor].
  String? placeNameHi;
  int? placeId, uncertaintyMin;
  double lat, lon, jdUt;
  int utcOffsetS;

  /// The time-zone reading the user picked: {label, source_rule, offset}.
  Map<String, Object?>? tzChoice;
  Map<String, Object?> overrides;
  List<String> tags;

  Map<String, Object?> toJson() => {
        'id': id, 'kind': kind, 'name': name, 'sex': sex, 'birth_local': birthLocal, 'place_name': placeName,
        'place_name_hi': placeNameHi, 'place_id': placeId, 'lat': lat, 'lon': lon, 'country': country, 'admin1': admin1, 'tz_zone': tzZone,
        'tz_choice': tzChoice, 'utc_offset_s': utcOffsetS, 'jd_ut': jdUt, 'accuracy': accuracy,
        'uncertainty_min': uncertaintyMin, 'profile_id': profileId, 'overrides': overrides, 'folder': folder,
        'notes': notes, 'created': created, 'modified': modified, 'opened': opened, 'tags': tags,
        'phone': phone, 'email': email,
      };

  /// Year-length ids saved before the rename (engine_rs dasha::canonical_year), so old charts still load.
  static const _oldYearIds = {'jh_sidereal': 'sidereal_year', 'jh_tropical': 'tropical_year'};
  static Map<String, Object?> _renameOldIds(Map<String, Object?> o) =>
      {...o, 'year': ?_oldYearIds[o['year']]};

  /// From a DB row or a `.kundli.json` entry. Throws FormatException on a missing or mistyped field.
  factory ChartRecord.fromJson(Map<String, Object?> m) {
    T req<T>(String k) => m[k] is T ? m[k] as T : throw FormatException('chart field "$k" missing or not $T');
    T? opt<T>(String k) => m[k] == null ? null : req<T>(k);
    Map<String, Object?>? obj(String k) => switch (m[k]) {
          String s => (jsonDecode(s) as Map).cast<String, Object?>(),
          Map v => v.cast<String, Object?>(),
          null => null,
          _ => throw FormatException('chart field "$k" is not an object'),
        };
    final local = req<String>('birth_local');
    if (DateTime.tryParse(local) == null) throw FormatException('birth_local "$local" is not an ISO date-time');
    return ChartRecord(
      id: req<String>('id'), kind: req<String>('kind'), name: req<String>('name'), sex: opt<String>('sex'),
      birthLocal: local, placeName: req<String>('place_name'), placeNameHi: opt<String>('place_name_hi'),
      placeId: opt<int>('place_id'),
      lat: req<num>('lat').toDouble(), lon: req<num>('lon').toDouble(), country: opt<String>('country'),
      admin1: opt<String>('admin1'), tzZone: req<String>('tz_zone'), tzChoice: obj('tz_choice'),
      utcOffsetS: req<int>('utc_offset_s'), jdUt: req<num>('jd_ut').toDouble(), accuracy: opt<String>('accuracy'),
      uncertaintyMin: opt<int>('uncertainty_min'), profileId: req<String>('profile_id'),
      overrides: _renameOldIds(obj('overrides') ?? {}), folder: opt<String>('folder'), notes: opt<String>('notes'),
      created: opt<String>('created'), modified: opt<String>('modified'), opened: opt<String>('opened'),
      tags: switch (m['tags']) { List l => l.cast<String>(), String s => s.isEmpty ? [] : s.split('\u001f'), _ => [] },
      phone: opt<String>('phone'), email: opt<String>('email'),
    );
  }

  /// The place as shown. Hindi: a real Hindi name only (stored from the chart form, else the place id's user-given or
  /// GeoNames one for unsaved charts such as Now), else the English name as stored without ", IN"; never a guess. English: the stored name, or the atlas's English name when the
  /// stored one is in Devanagari.
  String placeFor({required bool hindi}) {
    if (!hindi) {
      final deva = RegExp('[\u0900-\u097F]').hasMatch(placeName);
      return (deva ? ChartDb.englishPlace?.call(placeId, placeName, lat, lon) : null) ?? placeName;
    }
    // a Latin text stored as the Hindi name (charts from before v1.0.2) is no Hindi name
    final stored = placeNameHi == null || placeNameHi!.isEmpty || _deva.hasMatch(placeNameHi!) ? placeNameHi : null;
    final h = stored ?? (placeId == null ? null : ChartDb.hindiPlace?.call(placeId!));
    if (h != null && h.isNotEmpty) return h;
    // none stored (''), or no place id (imported and older charts: the atlas place of that name at those
    // coordinates): a real Hindi name given since, else the English name
    final at = tzZone != 'manual' ? ChartDb.hindiPlaceAt?.call(placeId, placeName, lat, lon) : null;
    return at ?? placeName.replaceFirst(RegExp(r',\s*[A-Z]{2}$'), '');
  }
}

/// A chart's place in the UI language (header, rail, lists, Now chart, reports): see [ChartRecord.placeFor].
String placeTextOf(Terms t, ChartRecord r) => r.placeFor(hindi: t.hindi);

String _now() => DateTime.now().toUtc().toIso8601String();

final _deva = RegExp('[\u0900-\u097F]');

/// Random (version 4) UUID.
String newId() {
  final r = Random.secure();
  final b = List.generate(16, (_) => r.nextInt(256));
  b[6] = b[6] & 0x0f | 0x40;
  b[8] = b[8] & 0x3f | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class ChartDb {
  static const schemaVersion = 7;

  ChartDb(this.db) {
    // a file from a newer app version may hold columns or meanings this one would overwrite
    final v = db.select('PRAGMA user_version').first.values.first as int;
    if (v > schemaVersion) {
      db.close();
      throw const FormatException('This chart database was made by a newer version of the app; update the app to open it.');
    }
    db.execute('PRAGMA busy_timeout = 3000;'); // a second window on the same file waits instead of failing
    db.execute('PRAGMA foreign_keys = ON;');
    // the whole upgrade in one transaction: a failure part way leaves the file as it was, never half upgraded
    db.execute('BEGIN');
    try {
      db.execute(_schema);
      // version 1 files lack `pinned` (a local flag, not part of the chart record or .kundli.json)
      final cols = db.select('PRAGMA table_info(charts)').map((r) => r['name']).toSet();
      if (!cols.contains('pinned')) db.execute('ALTER TABLE charts ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0');
      // version 2 files lack the Hindi place name: added, then filled from the atlas for charts picked from it
      if (!cols.contains('place_name_hi')) db.execute('ALTER TABLE charts ADD COLUMN place_name_hi TEXT');
      // version 3 files lack the chart a horary question was asked for (the KP view's log)
      if (!db.select('PRAGMA table_info(horary)').any((r) => r['name'] == 'client_id')) {
        db.execute('ALTER TABLE horary ADD COLUMN client_id TEXT');
      }
      // up to version 4 a question's event was whatever the promise panel showed (marriage unless changed), never one
      // chosen for the question: cleared, so the log asks for the event instead of showing another event's verdict
      if (v < 5) db.execute('UPDATE horary SET event = NULL, verdict_cache = NULL');
      // version 6 adds place_names_hi (in _schema): the Hindi names the user gave atlas places
      // version 7 adds the client's phone and e-mail, and report_log (in _schema): the reports given to each client
      for (final c in ['phone', 'email']) {
        if (!cols.contains(c)) db.execute('ALTER TABLE charts ADD COLUMN $c TEXT');
      }
      db.execute('PRAGMA user_version = $schemaVersion');
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
    userPlaceHindi
      ..clear()
      ..addAll({for (final r in db.select('SELECT place_id, name_hi FROM place_names_hi')) r['place_id'] as int: r['name_hi'] as String});
    _fillHindiPlaces();
  }

  /// Charts without a real Hindi place name get the atlas's (or the user's) where there is one: those picked from the
  /// atlas and not looked up yet, and once (settings key `places_hi_v7`) every chart with none, an empty one or a Latin
  /// one (before v1.0.2). Without an atlas now it waits for the next open.
  void _fillHindiPlaces() {
    if (hindiPlace?.call(0) == null) return; // no atlas now
    final once = setting('places_hi_v7') == null;
    final rows = db.select('SELECT id, place_id, place_name, place_name_hi, lat, lon, tz_zone FROM charts'
        '${once ? '' : ' WHERE place_id IS NOT NULL AND place_name_hi IS NULL'}');
    db.execute('BEGIN');
    try {
      for (final r in rows) {
        final old = r['place_name_hi'] as String?, id = r['place_id'] as int?;
        if (old != null && _deva.hasMatch(old)) continue;
        var h = id == null ? null : hindiPlace!(id);
        if (id == null && r['tz_zone'] != 'manual') {
          h = hindiPlaceAt?.call(null, r['place_name'] as String, r['lat'] as double, r['lon'] as double);
        }
        // '' records "the atlas has none" for an atlas place; a Latin name typed before stays unless a real one is found
        if (h != null && h.isNotEmpty || old == null && id != null) {
          db.execute('UPDATE charts SET place_name_hi = ? WHERE id = ?', [h ?? '', r['id']]);
        }
      }
      if (once) setSetting('places_hi_v7', '1');
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// The real Hindi label of a place id ([hindiLabelOf]: the user's, else GeoNames'); '' when it has none, null when
  /// there is no atlas to ask. Set by [Engine].
  static String? Function(int placeId)? hindiPlace;

  /// The atlas's English label ("Jaipur, Rajasthan") of a place id, or without one of the place of that name at
  /// those coordinates; null when there is no atlas or no such place. Set by [Engine].
  static String? Function(int? placeId, String name, double lat, double lon)? englishPlace;

  /// The real Hindi label ([hindiLabelOf]) of a place id, or without one of the place named [name] near those
  /// coordinates. Null when there is no atlas, no such place or no real Hindi name. Set by [Engine].
  static String? Function(int? placeId, String name, double lat, double lon)? hindiPlaceAt;

  /// The atlas place of an id (null: unknown, or no atlas). Set by [Engine].
  static Place? Function(int id)? resolvePlace;

  factory ChartDb.open(String path) => ChartDb(sqlite3.open(path));
  factory ChartDb.memory() => ChartDb(sqlite3.openInMemory());

  final Database db;

  static const _select = "SELECT c.*, (SELECT group_concat(t.name, char(31)) FROM chart_tags ct JOIN tags t "
      "ON t.id = ct.tag_id WHERE ct.chart_id = c.id) AS tags FROM charts c WHERE c.deleted_at IS NULL";

  /// Charts matching every word of [query] in name, place, birth date, tags, folder or notes; pinned first, then by
  /// [sort]. [recent]: only charts opened before, the 20 latest.
  // shortcut: LIKE scan, fine for thousands of charts; switch to FTS5 if search gets slow.
  List<ChartRecord> list({String query = '', String? tag, String? folder, bool pinned = false, bool recent = false,
      ChartSort sort = ChartSort.opened}) {
    final words = query.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final where = [
      for (final _ in words)
        "lower(c.name || ' ' || c.place_name || ' ' || coalesce(c.place_name_hi, '') || ' ' || c.birth_local || ' ' || coalesce(tags, '') || ' ' || "
            "coalesce(c.folder, '') || ' ' || coalesce(c.notes, '')) LIKE ?",
      if (tag != null) "c.id IN (SELECT ct.chart_id FROM chart_tags ct JOIN tags t ON t.id = ct.tag_id WHERE t.name = ?)",
      if (folder != null) 'c.folder = ?',
      if (pinned) 'c.pinned = 1',
      if (recent) 'c.opened IS NOT NULL',
    ];
    final order = recent
        ? 'c.opened DESC LIMIT 20'
        : 'c.pinned DESC, ${switch (sort) {
            ChartSort.opened => 'coalesce(c.opened, c.modified) DESC',
            ChartSort.name => 'c.name COLLATE NOCASE',
            ChartSort.born => 'c.birth_local',
            ChartSort.created => 'c.created DESC',
          }}';
    final sql = 'SELECT * FROM ($_select) c${where.isEmpty ? '' : ' WHERE ${where.join(' AND ')}'} ORDER BY $order';
    return db.select(sql, [for (final w in words) '%$w%', ?tag, ?folder]).map((r) => ChartRecord.fromJson(r)).toList();
  }

  /// The chart opened or saved last (not in the trash), or null when there is none.
  ChartRecord? latest() => db
      .select('SELECT * FROM ($_select) c ORDER BY coalesce(c.opened, c.modified) DESC LIMIT 1')
      .map((r) => ChartRecord.fromJson(r))
      .firstOrNull;

  Set<String> pinnedIds() =>
      db.select('SELECT id FROM charts WHERE pinned = 1 AND deleted_at IS NULL').map((r) => r['id'] as String).toSet();

  void setPinned(String id, bool on) => db.execute('UPDATE charts SET pinned = ? WHERE id = ?', [on ? 1 : 0, id]);

  List<String> folders() => db
      .select("SELECT DISTINCT folder FROM charts WHERE deleted_at IS NULL AND coalesce(folder, '') != '' ORDER BY folder")
      .map((r) => r['folder'] as String)
      .toList();

  /// Charts that are probably [c] entered before (see [DuplicateFinder]), [c] itself left out.
  List<ChartRecord> similarTo(ChartRecord c) =>
      DuplicateFinder(list()).find(c.name, c.birthLocal, c.lat, c.lon).where((d) => d.id != c.id).toList();

  /// A copy under a new id, saved; tags, notes and folder kept, "opened" cleared.
  ChartRecord duplicate(ChartRecord c, String name) {
    final d = ChartRecord.fromJson(c.toJson()
      ..['id'] = newId()
      ..['name'] = name
      ..remove('created')
      ..remove('modified')
      ..remove('opened'));
    save(d);
    return d;
  }

  ChartRecord? get(String id) {
    final rows = db.select('$_select AND c.id = ?', [id]);
    return rows.isEmpty ? null : ChartRecord.fromJson(rows.first);
  }

  List<String> tags() => db.select('SELECT name FROM tags ORDER BY name').map((r) => r['name'] as String).toList();

  static String dupKey(String name, String birthLocal) => '${name.trim().toLowerCase()}|$birthLocal';

  /// Every chart id in the file, trashed ones too.
  Set<String> ids() => db.select('SELECT id FROM charts').map((r) => r['id'] as String).toSet();

  /// Insert or replace a chart and its tags.
  void save(ChartRecord c) => saveAll([c]);

  /// [save] for many charts in one transaction: all or none are written (an import never stops half way).
  void saveAll(List<ChartRecord> charts) {
    db.execute('BEGIN');
    try {
      for (final c in charts) {
        // a Hindi name typed or confirmed in the chart form stays; else the place id's real one (the form clears the
        // field when the place changes, so a changed place never keeps the old name)
        if (c.placeNameHi?.isNotEmpty != true) {
          c.placeNameHi = c.placeId == null ? null : hindiPlace?.call(c.placeId!) ?? c.placeNameHi;
        }
        final m = c.toJson()..remove('tags');
        for (final k in ['tz_choice', 'overrides']) {
          m[k] = m[k] == null ? null : jsonEncode(m[k]);
        }
        db.execute('INSERT INTO charts (${_cols.join(',')}) VALUES (${_cols.map((_) => '?').join(',')}) '
            'ON CONFLICT(id) DO UPDATE SET ${_cols.skip(1).map((k) => '$k = excluded.$k').join(', ')}, deleted_at = NULL',
            [for (final k in _cols) m[k]]);
        db.execute('DELETE FROM chart_tags WHERE chart_id = ?', [c.id]);
        for (final t in c.tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toSet()) {
          db.execute('INSERT OR IGNORE INTO tags (name) VALUES (?)', [t]);
          db.execute('INSERT INTO chart_tags SELECT ?, id FROM tags WHERE name = ?', [c.id, t]);
        }
      }
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  void markOpened(String id) => db.execute('UPDATE charts SET opened = ? WHERE id = ?', [_now(), id]);

  /// Move to the trash (kept, hidden from lists).
  void trash(String id) => db.execute('UPDATE charts SET deleted_at = ? WHERE id = ?', [_now(), id]);

  /// Undo [trash].
  void restore(String id) => db.execute('UPDATE charts SET deleted_at = NULL WHERE id = ?', [id]);

  /// Remembers [nameHi] as the Hindi label of atlas place [placeId] for later charts there ('' forgets it).
  void rememberPlaceHindi(int placeId, String nameHi) {
    if (nameHi.isEmpty) {
      db.execute('DELETE FROM place_names_hi WHERE place_id = ?', [placeId]);
      userPlaceHindi.remove(placeId);
    } else {
      db.execute('INSERT OR REPLACE INTO place_names_hi (place_id, name_hi) VALUES (?, ?)', [placeId, nameHi]);
      userPlaceHindi[placeId] = nameHi;
    }
  }

  String? setting(String key) {
    final r = db.select('SELECT value FROM settings WHERE key = ?', [key]);
    return r.isEmpty ? null : r.first['value'] as String;
  }

  void setSetting(String key, String value) =>
      db.execute('INSERT INTO settings VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value', [key, value]);

  /// `.kundli.json`: the charts with the full option set each was computed with.
  String exportJson(List<ChartRecord> charts, Map<String, Object?> Function(ChartRecord) options) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': 'kundli-chart',
        'version': 1,
        'charts': [for (final c in charts) {...c.toJson(), 'options': options(c)}],
      });

  /// The charts of a `.kundli.json`, the whole file validated. Throws FormatException.
  static List<ChartRecord> parseJson(String text) {
    final doc = jsonDecode(text);
    if (doc is! Map || doc['format'] != 'kundli-chart' || doc['version'] != 1 || doc['charts'] is! List) {
      throw const FormatException('not a kundli-chart version 1 file');
    }
    return [for (final c in doc['charts'] as List) ChartRecord.fromJson((c as Map).cast<String, Object?>())];
  }

  /// Imports every chart of a `.kundli.json`; returns how many. Charts whose id already exists are replaced.
  /// Validates the whole file before writing anything.
  int importJson(String text) {
    final charts = parseJson(text);
    charts.forEach(save);
    return charts.length;
  }

  /// A consistent copy of this database at [path] (which must not exist yet), taken while it is open.
  void copyTo(String path) => db.execute('VACUUM INTO ?', [path]);

  /// Records a report given to a client (newest first in [reportsFor]).
  void logReport(ReportSent r) => db.execute(
      'INSERT INTO report_log (chart_id, sent, model, file_name, via, options) VALUES (?, ?, ?, ?, ?, ?)',
      [r.chartId, r.sent, r.model, r.fileName, r.via, jsonEncode(r.options)]);

  /// The reports given for [chartId], newest first.
  List<ReportSent> reportsFor(String chartId) => db
      .select('SELECT * FROM report_log WHERE chart_id = ? ORDER BY sent DESC, id DESC', [chartId])
      .map((r) => ReportSent(chartId: chartId, sent: r['sent'] as String, model: r['model'] as String,
          fileName: r['file_name'] as String, via: r['via'] as String,
          options: (jsonDecode(r['options'] as String) as Map).cast<String, Object?>()))
      .toList();

  /// Saves a KP horary question: [chart] (kind 'horary': its moment and judging place) and its `horary` row, asked
  /// for the chart `h.clientId`. The chart first: a failed row leaves an ordinary horary chart, never a dangling row.
  void saveHorary(ChartRecord chart, HoraryEntry h) {
    save(chart);
    db.execute('INSERT OR REPLACE INTO horary (chart_id, number, question, event, author, verdict_cache, client_id) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)', [chart.id, h.number, h.question, h.event, h.author, h.verdict, h.clientId]);
  }

  /// Sets the event a saved horary question is judged for, with its author and verdict (null: not judged yet).
  void setHoraryEvent(String chartId, String? event, String? author, String? verdict) => db.execute(
      'UPDATE horary SET event = ?, author = ?, verdict_cache = ? WHERE chart_id = ?', [event, author, verdict, chartId]);

  /// The horary questions asked for [clientId], newest first (trashed horary charts left out).
  List<HoraryEntry> horaryFor(String clientId) => db
      .select('SELECT h.*, c.jd_ut, c.lat, c.lon, c.place_name FROM horary h JOIN charts c ON c.id = h.chart_id '
          'WHERE h.client_id = ? AND c.deleted_at IS NULL ORDER BY c.jd_ut DESC', [clientId])
      .map((r) => HoraryEntry(chartId: r['chart_id'] as String, clientId: clientId, number: r['number'] as int,
          question: r['question'] as String? ?? '', event: r['event'] as String?, author: r['author'] as String?,
          verdict: r['verdict_cache'] as String?, jdUt: r['jd_ut'] as double, lat: r['lat'] as double,
          lon: r['lon'] as double, placeName: r['place_name'] as String))
      .toList();
}

/// A KP horary question (table `horary`): number 1-249, the question, the event judged and its verdict; the
/// moment and place are its horary chart's.
class HoraryEntry {
  const HoraryEntry({this.chartId = '', required this.clientId, required this.number, required this.question,
      this.event, this.author, this.verdict, this.jdUt = 0, this.lat = 0, this.lon = 0, this.placeName = ''});
  final String chartId, clientId, question, placeName;
  final int number;
  final String? event, author, verdict;
  final double jdUt, lat, lon;
}

/// A report given to a client (table `report_log`): when (UTC ISO), its model, file name and how it left the app
/// (`whatsapp`, `email`, `share`, `save`); [options] are the builder's choices, to make it again.
class ReportSent {
  ReportSent({required this.chartId, String? sent, required this.model, required this.fileName, required this.via,
      this.options = const {}})
      : sent = sent ?? _now();
  final String chartId, sent, model, fileName, via;
  final Map<String, Object?> options;
}

/// A typed mobile number as `+` and digits: without a country code a 10-digit number (or one with a leading 0) is
/// Indian (+91); `00` reads as `+`. Null when it is not a phone number (8 to 15 digits in all).
String? normalisePhone(String typed) {
  var d = typed.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (d.startsWith('00')) d = '+${d.substring(2)}';
  if (!d.startsWith('+')) {
    d = d.replaceFirst(RegExp('^0'), '');
    d = d.length == 10 ? '+91$d' : (d.length == 12 && d.startsWith('91') ? '+$d' : '');
  }
  return RegExp(r'^\+\d{8,15}$').hasMatch(d) ? d : null;
}

/// An e-mail address as typed, or null when it does not look like one.
String? normaliseEmail(String typed) {
  final e = typed.trim();
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e) ? e : null;
}

enum ChartSort { opened, name, born, created }

/// Finds charts that are probably the same birth entered again: the same birth date and either
/// - a clock time within 30 minutes and a similar name ([sameName]; an edited copy at 06:45 of a 06:30 birth), or
/// - the same clock time to the minute and a place within 30 km.
/// Built once over many charts, so an import checks every row against one read of the database.
class DuplicateFinder {
  DuplicateFinder(Iterable<ChartRecord> charts) {
    for (final c in charts) {
      (_byDate[c.birthLocal.substring(0, 10)] ??= []).add(c);
    }
  }
  final _byDate = <String, List<ChartRecord>>{};

  List<ChartRecord> find(String name, String birthLocal, double lat, double lon) {
    final t = DateTime.tryParse(birthLocal);
    if (t == null) return [];
    bool near(ChartRecord c) {
      final dt = DateTime.parse(c.birthLocal).difference(t).inSeconds.abs();
      return dt <= 1800 && sameName(name, c.name) || dt < 60 && kmBetween(lat, lon, c.lat, c.lon) <= 30;
    }

    return [...?_byDate[birthLocal.substring(0, 10)]?.where(near)];
  }
}

/// Great-circle distance in km.
double kmBetween(double lat1, double lon1, double lat2, double lon2) {
  const d = pi / 180;
  final a = pow(sin((lat2 - lat1) * d / 2), 2) + cos(lat1 * d) * cos(lat2 * d) * pow(sin((lon2 - lon1) * d / 2), 2);
  return 2 * 6371 * asin(sqrt(a));
}

/// Two names of probably the same person: case, spacing and punctuation ignored, Devanagari read as Latin, and every
/// word of the shorter name found in the longer ("Ramesh" ~ "ramesh  KUMAR" ~ "रमेश कुमार").
bool sameName(String a, String b) {
  final x = nameKeys(a), y = nameKeys(b);
  if (x.isEmpty || y.isEmpty) return a.trim().toLowerCase() == b.trim().toLowerCase();
  return x.length <= y.length ? y.containsAll(x) : x.containsAll(y);
}

/// The consonant skeleton of each word of a name, in Latin: vowels, h and doubled letters dropped, so spellings and
/// scripts meet ("Sharma", "Sarma", "शर्मा" -> "srm"; "Bhatt", "भट्ट" -> "bt").
// shortcut: a letter map, not a full transliteration; fine as a hint (the user decides on every match), use the
// glossary's transliteration if it misses real duplicates.
Set<String> nameKeys(String name) => {
      for (final w in name.toLowerCase().split(RegExp(r'[\s.,\-_/]+')))
        if (w.split('').map((ch) => _devaLatin[ch] ?? _foldLatin[ch] ?? ch).join()
                .replaceAll('x', 'ks')
                .replaceAll(RegExp('[^a-z]'), '')
                .replaceAll('w', 'v')
                .replaceAll('f', 'p')
                .replaceAll('z', 'j')
                .replaceAll('q', 'k')
                .replaceAll(RegExp('[aeiouh]'), '')
                .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!)
            case final k when k.isNotEmpty)
          k,
    };

/// Devanagari consonants (and anusvara) as Latin; vowels and signs fall away in [nameKeys].
const _devaLatin = {
  'क': 'k', 'ख': 'k', 'ग': 'g', 'घ': 'g', 'ङ': 'n', 'च': 'c', 'छ': 'c', 'ज': 'j', 'झ': 'j', 'ञ': 'n',
  'ट': 't', 'ठ': 't', 'ड': 'd', 'ढ': 'd', 'ण': 'n', 'त': 't', 'थ': 't', 'द': 'd', 'ध': 'd', 'न': 'n',
  'प': 'p', 'फ': 'p', 'ब': 'b', 'भ': 'b', 'म': 'm', 'य': 'y', 'र': 'r', 'ल': 'l', 'ळ': 'l', 'व': 'v',
  'श': 's', 'ष': 's', 'स': 's', 'ह': 'h', 'ं': 'n', 'ँ': 'n',
};

/// Latin letters with diacritics (IAST and the like) folded to plain ones.
const _foldLatin = {
  'ā': 'a', 'ī': 'i', 'ū': 'u', 'ṛ': 'r', 'ṝ': 'r', 'ḷ': 'l', 'ē': 'e', 'ō': 'o', 'ṃ': 'm', 'ṁ': 'm', 'ḥ': 'h',
  'ṅ': 'n', 'ñ': 'n', 'ṭ': 't', 'ḍ': 'd', 'ṇ': 'n', 'ś': 's', 'ṣ': 's', 'é': 'e', 'è': 'e', 'á': 'a', 'í': 'i',
  'ó': 'o', 'ú': 'u', 'ü': 'u', 'ö': 'o', 'ä': 'a',
};
