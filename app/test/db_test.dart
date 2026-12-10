import 'dart:convert';

import 'package:app/data/db.dart';
import 'dart:io';

import 'package:app/settings/profiles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'fake_engine.dart';

void main() {
  test('save, get, list, search, tags, trash', () {
    final db = ChartDb.memory();
    final a = sampleChart();
    final b = sampleChart(name: 'Priya S.', tags: ['family']);
    db.save(a);
    db.save(b);
    expect(jsonEncode(db.get(a.id)!.toJson()), jsonEncode(a.toJson()));
    expect(db.list().length, 2);
    expect(db.list(query: 'priya').single.name, 'Priya S.');
    expect(db.list(query: '1984 pune').length, 2);
    expect(db.list(query: 'vip').single.id, a.id); // tags are searchable
    expect(db.list(tag: 'family').single.id, b.id);
    expect(db.tags(), ['family', 'vip']);
    db.trash(a.id);
    expect(db.list().single.id, b.id);
    expect(db.get(a.id), isNull);
    db.setSetting('theme', 'dark');
    expect(db.setting('theme'), 'dark');
  });

  test('.kundli.json export -> import round trip', () {
    final src = ChartDb.memory();
    final a = sampleChart();
    src.save(a);
    final text = src.exportJson(src.list(), (c) => profileById(c.profileId).options);
    final doc = jsonDecode(text) as Map;
    expect(doc['format'], 'kundli-chart');
    expect((doc['charts'] as List).single['options']['ayanamsa'], 'lahiri');

    final dst = ChartDb.memory();
    expect(dst.importJson(text), 1);
    final b = dst.get(a.id)!;
    expect(jsonEncode(b.toJson()), jsonEncode(a.toJson()));
    expect(b.tzChoice!['offset'], 19800);
  });

  test('charts saved with the old year-length ids load with the new ones', () {
    final db = ChartDb.memory();
    final a = sampleChart()..overrides = {'year': 'jh_sidereal', 'ayanamsa': 'kp_new'};
    db.save(a);
    expect(db.get(a.id)!.overrides, {'year': 'sidereal_year', 'ayanamsa': 'kp_new'});
    expect(ChartRecord.fromJson({...a.toJson(), 'overrides': {'year': 'jh_tropical'}}).overrides['year'], 'tropical_year');
  });

  test('import rejects bad files without writing', () {
    final db = ChartDb.memory();
    expect(() => db.importJson('{"format": "other"}'), throwsFormatException);
    final good = jsonDecode(ChartDb.memory().exportJson([sampleChart()], (_) => {})) as Map;
    (good['charts'] as List).add({'id': 'x', 'name': 'no other fields'});
    expect(() => db.importJson(jsonEncode(good)), throwsFormatException);
    expect(db.list(), isEmpty);
  });

  test('notes and folder search, pins, folders, sort, recent, restore, duplicate', () {
    final db = ChartDb.memory();
    final a = sampleChart()..notes = 'twin brother';
    final b = sampleChart(name: 'Anil')..folder = 'Family';
    db.save(a);
    db.save(b);
    expect(db.list(query: 'twin').single.id, a.id);
    expect(db.list(query: 'family').single.id, b.id);
    expect(db.folders(), ['Clients', 'Family']);
    expect(db.list(folder: 'Family').single.id, b.id);
    expect(db.list(sort: ChartSort.name).map((c) => c.name), ['Anil', 'Ramesh Kumar']);
    db.setPinned(a.id, true);
    expect(db.list(sort: ChartSort.name).first.id, a.id); // pinned first
    expect(db.list(pinned: true).single.id, a.id);
    expect(db.pinnedIds(), {a.id});
    expect(db.list(recent: true), isEmpty);
    db.markOpened(b.id);
    expect(db.list(recent: true).single.id, b.id);
    db.save(a..notes = 'edited'); // saving keeps the pin
    expect(db.pinnedIds(), {a.id});
    db.trash(a.id);
    db.restore(a.id);
    expect(db.get(a.id)!.notes, 'edited');
    expect(db.similarTo(sampleChart(name: 'ramesh  KUMAR')).map((c) => c.id), contains(a.id));
    final d = db.duplicate(a, 'Ramesh copy');
    expect(d.id, isNot(a.id));
    expect(db.get(d.id)!.tags, a.tags);
    expect(db.list().length, 3);
  });

  test('a version 1 file gains the pinned column; copyTo makes a usable copy', () {
    final dir = Directory.systemTemp.createTempSync('kundli_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final v1 = sqlite3.open('${dir.path}/old.db')
      ..execute('CREATE TABLE charts (id TEXT PRIMARY KEY, kind TEXT NOT NULL DEFAULT \'natal\', name TEXT NOT NULL, '
          'sex TEXT, birth_local TEXT NOT NULL, place_name TEXT NOT NULL, place_id INTEGER, lat REAL NOT NULL, '
          'lon REAL NOT NULL, country TEXT, admin1 TEXT, tz_zone TEXT NOT NULL, tz_choice TEXT, utc_offset_s INTEGER '
          'NOT NULL, jd_ut REAL NOT NULL, accuracy TEXT, uncertainty_min INTEGER, profile_id TEXT NOT NULL, overrides '
          'TEXT NOT NULL DEFAULT \'{}\', folder TEXT, notes TEXT, created TEXT NOT NULL, modified TEXT NOT NULL, '
          'opened TEXT, summary_cache TEXT, deleted_at TEXT)');
    v1.close();
    final db = ChartDb.open('${dir.path}/old.db');
    final a = sampleChart();
    db.save(a);
    db.setPinned(a.id, true);
    db.copyTo('${dir.path}/new.db');
    expect(() => db.copyTo('${dir.path}/new.db'), throwsA(anything)); // never overwrites
    expect(ChartDb.open('${dir.path}/new.db').pinnedIds(), {a.id});
  });

  test('Hindi place names: old files are filled from the atlas, saves follow the place id, unsaved charts look up', () {
    FakeEngine(); // the atlas lookup
    final dir = Directory.systemTemp.createTempSync('kundli_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = sampleChart();
    final v2 = sqlite3.open('${dir.path}/v2.db')
      ..execute('CREATE TABLE charts (id TEXT PRIMARY KEY, kind TEXT NOT NULL DEFAULT \'natal\', name TEXT NOT NULL, '
          'sex TEXT, birth_local TEXT NOT NULL, place_name TEXT NOT NULL, place_id INTEGER, lat REAL NOT NULL, '
          'lon REAL NOT NULL, country TEXT, admin1 TEXT, tz_zone TEXT NOT NULL, tz_choice TEXT, utc_offset_s INTEGER '
          'NOT NULL, jd_ut REAL NOT NULL, accuracy TEXT, uncertainty_min INTEGER, profile_id TEXT NOT NULL, overrides '
          'TEXT NOT NULL DEFAULT \'{}\', folder TEXT, notes TEXT, created TEXT NOT NULL, modified TEXT NOT NULL, '
          'opened TEXT, summary_cache TEXT, deleted_at TEXT, pinned INTEGER NOT NULL DEFAULT 0)')
      ..execute('INSERT INTO charts (id, name, birth_local, place_name, place_id, lat, lon, tz_zone, utc_offset_s, jd_ut, '
          'profile_id, created, modified) VALUES (?, ?, ?, ?, ?, 0, 0, ?, 0, 0, ?, ?, ?)',
          [a.id, a.name, a.birthLocal, a.placeName, a.placeId, a.tzZone, a.profileId, a.created, a.modified]);
    v2.close();
    final db = ChartDb.open('${dir.path}/v2.db');
    final c = db.get(a.id)!;
    expect((c.placeNameHi, c.placeFor(hindi: true), c.placeFor(hindi: false)),
        ('पुणे, महाराष्ट्र', 'पुणे, महाराष्ट्र', 'Pune, Maharashtra, IN'));
    // the chart form clears the Hindi name when the place changes
    db.save(ChartRecord.fromJson(c.toJson()..['place_id'] = kolkata.id..['place_name'] = 'Kolkata, West Bengal, IN'..['place_name_hi'] = null));
    expect(db.get(a.id)!.placeNameHi, ''); // the atlas has no Hindi name for it: the English name, never a guess
    expect(db.get(a.id)!.placeFor(hindi: true), 'Kolkata, West Bengal'); // no guessed spelling
    expect(db.list(query: 'पुणे'), isEmpty);
    final now = ChartRecord.fromJson(sampleChart().toJson()..['kind'] = 'now'); // never saved
    expect(now.placeFor(hindi: true), 'पुणे, महाराष्ट्र');
  });

  test('saveAll is one transaction; duplicate keys and ids in one query each', () {
    final db = ChartDb.memory();
    final a = sampleChart(), b = sampleChart(name: 'Priya Sharma');
    final bad = ChartRecord.fromJson({...sampleChart(name: 'Bad').toJson(), 'jd_ut': double.nan}); // stored as NULL: NOT NULL fails
    expect(() => db.saveAll([a, b, bad]), throwsA(anything));
    expect(db.list(), isEmpty); // none written
    db.saveAll([a, b]);
    expect(db.ids(), {a.id, b.id});
    expect(ChartDb.dupKey(' ramesh KUMAR ', a.birthLocal), ChartDb.dupKey('Ramesh Kumar', a.birthLocal));
    expect(db.db.select("SELECT 1 FROM sqlite_master WHERE name = 'charts_birth'"), isNotEmpty);
  });

  test('a file from a newer app version is refused, not rewritten', () {
    final dir = Directory.systemTemp.createTempSync('kundli_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    sqlite3.open('${dir.path}/new.db')
      ..execute('PRAGMA user_version = ${ChartDb.schemaVersion + 1}')
      ..close();
    expect(() => ChartDb.open('${dir.path}/new.db'), throwsFormatException);
    final raw = sqlite3.open('${dir.path}/new.db');
    expect(raw.select('PRAGMA user_version').first.values.first, ChartDb.schemaVersion + 1);
    expect(raw.select("SELECT 1 FROM sqlite_master WHERE name = 'charts'"), isEmpty); // untouched
    raw.close();
  });

  test('KP horary log: a version 3 file gains client_id; questions per chart, newest first', () {
    final raw = sqlite3.openInMemory()
      ..execute('CREATE TABLE horary (chart_id TEXT PRIMARY KEY, number INTEGER, question TEXT, event TEXT, author TEXT, '
          'verdict_cache TEXT)')
      ..execute('PRAGMA user_version = 3');
    final db = ChartDb(raw);
    expect(raw.select('PRAGMA table_info(horary)').map((r) => r['name']), contains('client_id'));
    final client = sampleChart();
    db.save(client);
    for (final (n, jd) in [(100, 2461381.75), (37, 2461382.5)]) {
      db.saveHorary(ChartRecord.fromJson(sampleChart().toJson()..['id'] = newId()..['kind'] = 'horary'..['jd_ut'] = jd),
          HoraryEntry(clientId: client.id, number: n, question: 'Test $n', event: 'marriage', verdict: 'yes'));
    }
    final log = db.horaryFor(client.id);
    expect([for (final h in log) (h.number, h.question, h.verdict)], [(37, 'Test 37', 'yes'), (100, 'Test 100', 'yes')]);
    expect(db.get(log.first.chartId)!.kind, 'horary');
    db.trash(log.first.chartId);
    expect(db.horaryFor(client.id).single.number, 100); // a trashed horary chart leaves the log
  });

  test('KP horary: a version 4 file loses the events it never chose; a picked event is kept', () {
    final raw = sqlite3.openInMemory()
      ..execute('CREATE TABLE horary (chart_id TEXT PRIMARY KEY, number INTEGER, question TEXT, event TEXT, author TEXT, '
          'verdict_cache TEXT, client_id TEXT)')
      // version 4: the promise panel's event (marriage by default) was saved with every question
      ..execute("INSERT INTO horary VALUES ('h1', 137, 'Naukri kab milegi', 'marriage', 'ksk', 'qualified', 'c1')")
      ..execute('PRAGMA user_version = 4');
    final db = ChartDb(raw);
    expect(raw.select('PRAGMA user_version').first.values.first, ChartDb.schemaVersion);
    final row = raw.select('SELECT event, author, verdict_cache FROM horary').single;
    expect((row['event'], row['author'], row['verdict_cache']), (null, 'ksk', null));
    // the question's own event, set once picked, survives the next open
    db.setHoraryEvent('h1', 'service', 'ksk', 'yes');
    ChartDb(raw);
    expect(raw.select('SELECT event, verdict_cache FROM horary').single.values, ['service', 'yes']);
  });

  test('duplicates: similar name within 30 minutes, or the same moment within 30 km', () {
    expect(sameName('Ramesh Kumar', ' ramesh   KUMAR'), isTrue);
    expect(sameName('Ramesh Kumar', 'रमेश कुमार'), isTrue);
    expect(sameName('Sunita Verma', 'सुनीता वर्मा'), isTrue);
    expect(sameName('Ramesh', 'Ramesh Kumar'), isTrue); // one name is part of the other
    expect(sameName('Laxmi Bhatt', 'लक्ष्मी भट्ट'), isTrue);
    expect(sameName('Ramesh Kumar', 'Rakesh Kumar'), isFalse);
    expect(sameName('Priya Sharma', 'Sunita Verma'), isFalse);
    final a = sampleChart(); // Pune, 1984-03-12 06:40
    ChartRecord at(String name, String local, {double lat = 18.51957, double lon = 73.85535}) =>
        ChartRecord.fromJson(sampleChart(name: name).toJson()..['birth_local'] = local..['lat'] = lat..['lon'] = lon);
    final f = DuplicateFinder([a]);
    List<ChartRecord> find(ChartRecord c) => f.find(c.name, c.birthLocal, c.lat, c.lon);
    expect(find(at('रमेश कुमार', '1984-03-12T06:48:00')), [a]); // 8 minutes, other script
    expect(find(at('Ramesh Kumar', '1984-03-12T06:55:00')), [a]); // 15 minutes: an edited copy
    expect(find(at('Ramesh Kumar', '1984-03-12T07:10:00')), [a]); // 30 minutes
    expect(find(at('Ramesh Kumar', '1984-03-12T07:11:00')), isEmpty); // 31 minutes
    expect(find(at('Priya Sharma', '1984-03-12T06:55:00')), isEmpty); // another name
    expect(find(at('Ramesh Kumar', '1984-03-13T06:40:00')), isEmpty); // another day
    expect(find(at('R. K.', '1984-03-12T06:40:00', lat: 18.6, lon: 73.9)), [a]); // same moment, ~10 km
    expect(find(at('R. K.', '1984-03-12T06:40:00', lat: 19.07, lon: 72.88)), isEmpty); // Mumbai, ~120 km
    expect(kmBetween(18.51957, 73.85535, 19.07, 72.88), closeTo(118, 5));
  });

  test('a chart without a place id (imported) still shows the atlas Hindi name of its place', () {
    FakeEngine();
    final c = ChartRecord.fromJson(sampleChart().toJson()..['place_id'] = null);
    expect(c.placeFor(hindi: true), 'पुणे, महाराष्ट्र');
    final far = ChartRecord.fromJson(c.toJson()..['lat'] = 0.0); // another place of that name: the stored one
    expect(far.placeFor(hindi: true), 'Pune, Maharashtra');
  });
}
