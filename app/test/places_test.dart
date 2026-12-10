// Place labels in Hindi: real names only (GeoNames, or given by the user and remembered per place), never a guess.
import 'dart:io';

import 'package:app/data/backup.dart';
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_engine.dart';

void main() {
  test('Latin place names read in Devanagari', () {
    for (final (en, hi) in [
      ('Fīrozābād', 'फ़ीरोज़ाबाद'),
      ('Bhopalwala', 'भोपलवाला'),
      ('Rājkot', 'राजकोट'),
      ('Morādābād', 'मोरादाबाद'),
      ('Indore', 'इंदोर'),
      ('Jhānsi', 'झांसी'),
      ('Guna', 'गुना'),
      ('Pratāpgarh', 'प्रतापगढ़'),
      ('Ujjain', 'उज्जैन'),
      ('Uttar Pradesh', 'उत्तर प्रदेश'),
      ('Shivājī Nagar', 'शिवाजी नगर'),
      ('Datia', 'दतिया'),
      ('Sehore', 'सेहोर'),
    ]) {
      expect(devanagariOf(en), hi, reason: en);
    }
    expect(devanagariOf('Москва'), 'Москва'); // not Latin: unchanged
  });

  test('placeLabel: a real Hindi name only, else the English label; the suggestion is the guess', () {
    const pk = Place(id: 1, name: 'Bhopalwala', admin1: 'Punjab', country: 'PK', lat: 32.4, lon: 74.4, population: 0,
        tz: 'Asia/Karachi', admin1Hi: 'पंजाब');
    expect(placeLabel(pk, hindi: true), 'Bhopalwala, Punjab, PK'); // no GeoNames Hindi name: never a guess
    expect(hindiGuessOf(pk), 'भोपलवाला, पंजाब, पाकिस्तान');
    const fz = Place(id: 2, name: 'Fīrozābād', admin1: 'Uttar Pradesh', country: 'IN', lat: 27.15, lon: 78.4,
        population: 0, tz: 'Asia/Kolkata', admin1Hi: 'उत्तर प्रदेश');
    expect(placeLabel(fz, hindi: true), 'Fīrozābād, Uttar Pradesh');
    expect(hindiGuessOf(fz), 'फ़ीरोज़ाबाद, उत्तर प्रदेश');
    const lahore = Place(id: 4, name: 'Lahore', admin1: 'Punjab', country: 'PK', lat: 31.5, lon: 74.3, population: 0,
        tz: 'Asia/Karachi', nameHi: 'लाहौर', admin1Hi: 'पंजाब');
    expect(placeLabel(lahore, hindi: true), 'लाहौर, पंजाब, पाकिस्तान'); // real names, the country in Hindi
    const london = Place(id: 3, name: 'London', admin1: 'England', country: 'GB', lat: 51.5, lon: 0, population: 0,
        tz: 'Europe/London');
    expect(placeLabel(london, hindi: true), 'London, England, GB');
    expect(hindiGuessOf(london), null); // nothing to suggest outside South Asia
    // a name the user gave the place is real: shown, for this place id only
    userPlaceHindi[fz.id] = 'फ़िरोज़ाबाद, उत्तर प्रदेश';
    addTearDown(userPlaceHindi.clear);
    expect(placeLabel(fz, hindi: true), 'फ़िरोज़ाबाद, उत्तर प्रदेश');
  });

  test('a saved chart whose place has no Hindi name shows the English name; a remembered one is reused', () {
    FakeEngine();
    final db = ChartDb.memory();
    addTearDown(userPlaceHindi.clear);
    final r = ChartRecord.fromJson(sampleChart().toJson()
      ..['place_id'] = kolkata.id
      ..['place_name'] = 'Kolkata, West Bengal, IN'
      ..['place_name_hi'] = ''
      ..['lat'] = kolkata.lat
      ..['lon'] = kolkata.lon);
    db.save(r);
    expect(db.get(r.id)!.placeFor(hindi: true), 'Kolkata, West Bengal');
    // the user names the place once (chart form): later charts at that place, and older ones, read it
    db.rememberPlaceHindi(kolkata.id, 'कोलकाता, पश्चिम बंगाल');
    expect(db.get(r.id)!.placeFor(hindi: true), 'कोलकाता, पश्चिम बंगाल');
    final next = ChartRecord.fromJson(sampleChart(name: 'Anil').toJson()
      ..['id'] = 'n2'
      ..['place_id'] = kolkata.id
      ..['place_name_hi'] = null);
    db.save(next);
    expect(db.get('n2')!.placeNameHi, 'कोलकाता, पश्चिम बंगाल');
    // a name typed in the form for this chart stays as typed
    db.save(next..placeNameHi = 'कलकत्ता');
    expect(db.get('n2')!.placeFor(hindi: true), 'कलकत्ता');
  });

  test('migration: a version 5 file gains place_names_hi in the same open; names survive a reopen', () {
    final dir = Directory.systemTemp.createTempSync('kundli_places');
    addTearDown(() => dir.deleteSync(recursive: true));
    addTearDown(userPlaceHindi.clear);
    final path = '${dir.path}/v5.db';
    ChartDb.open(path).db
      ..execute('DROP TABLE place_names_hi')
      ..execute('PRAGMA user_version = 5')
      ..close();
    final db = ChartDb.open(path);
    expect(db.db.select('PRAGMA user_version').first.values.first, ChartDb.schemaVersion);
    db.rememberPlaceHindi(42, 'फ़िरोज़ाबाद, उत्तर प्रदेश');
    db.db.close();
    userPlaceHindi.clear();
    ChartDb.open(path);
    expect(userPlaceHindi[42], 'फ़िरोज़ाबाद, उत्तर प्रदेश');
  });

  test('CSV export: a dated file name, the place in the UI language', () {
    FakeEngine();
    expect(csvFileName(DateTime(2026, 12, 10)), 'phalit-charts-2026-12-10.csv');
    expect(exportCsv([sampleChart()], hindi: true).split('\r\n')[1], contains('"पुणे, महाराष्ट्र"'));
    expect(exportCsv([sampleChart()]).split('\r\n')[1], contains('"Pune, Maharashtra, IN"'));
  });
}
