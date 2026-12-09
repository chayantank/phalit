// The one formatting API (lib/ui/format.dart): DD-MM-YYYY with the weekday, zone names, historic IST offsets and DST
// zones on the real engine, y/m/d spans, Indian grouping, and one date per dasha period on Natal and Dasha.
import 'dart:io';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/l10n/terms.dart';
import 'package:app/src/rust/api/kundli.dart' as k;
import 'package:app/src/rust/api/time.dart' as rs;
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/ui/format.dart';
import 'package:app/views/time/time_common.dart' as tc;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_engine.dart' show sampleChart;

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open(
      'rust/target/release/${Platform.isMacOS ? 'librust_lib_app.dylib' : Platform.isWindows ? 'rust_lib_app.dll' : 'librust_lib_app.so'}')));
  final en = lookupL(const Locale('en')), hi = lookupL(const Locale('hi'));

  test('dates DD-MM-YYYY, weekday in the UI language, 24 h time', () {
    final d = DateTime.utc(1985, 3, 12, 8, 45, 7);
    expect(dmy(d), '12-03-1985');
    expect(dmy(d, weekday: const Terms()), '12-03-1985 (Tuesday)');
    expect(dmy(d, weekday: const Terms(hindi: true)), '12-03-1985 (मंगलवार)');
    expect([dateTime(d), dateTime(d, seconds: true), dateTime(d, time: false), hhmm(d)],
        ['12-03-1985 08:45', '12-03-1985 08:45:07', '12-03-1985', '08:45']);
    expect(zoned((local: d, zone: 'IST')), '12-03-1985 08:45 IST');
  });

  test('zone names as short labels', () {
    expect(zoneAbbr('Asia/Kolkata (IST)'), 'IST');
    expect(zoneAbbr('Asia/Kolkata (+0630)', 23400), 'UTC+06:30');
    expect(zoneAbbr('LMT (place longitude)'), 'LMT');
    expect(zoneAbbr('Local mean time (place longitude)'), 'LMT');
    expect(zoneAbbr('Indian Standard Time'), 'IST');
    expect(zoneAbbr('Bombay Time (municipal clocks)'), 'Bombay Time');
    expect(zoneAbbr('UTC+05:30', 19800), 'UTC+05:30');
    expect(zoneAbbr('Asia/Kolkata', 19800), 'UTC+05:30'); // no abbreviation known: the offset
    expect(utcOffset(-18000), '-05:00');
    expect([zoneText('Asia/Kolkata (IST)', 19800), zoneText('Asia/Kolkata (+0630)', 23400)], ['IST (UTC+05:30)', 'UTC+06:30']);
    // the engine's zone warnings in the UI language; rule notes stay as written
    const w = '1942-05-14 23:30 occurs twice (clocks were set back) in Asia/Kolkata; choose one of the alternatives.';
    expect(zoneWarning(hi, w), '14-05-1942 23:30 यहाँ घड़ी पर दो बार आया (घड़ियाँ पीछे की गईं): नीचे एक विकल्प चुनें।');
    expect(zoneWarning(en, '1950-01-01 00:10 never occurred on the clock'), startsWith('01-01-1950 00:10 never showed'));
    expect(zoneWarning(en, 'Bombay kept its own time.'), 'Bombay kept its own time.');
  });

  test('birth moment as typed with its zone; seconds only when given; Hindi drops the country code', () {
    final r = sampleChart();
    expect(birthText(r, weekday: const Terms()), '12-03-1984 (Monday) 06:40 IST');
    r.tzChoice = {'label': 'LMT (place longitude)', 'offset': 17725};
    expect(birthText(ChartRecord.fromJson({...r.toJson(), 'birth_local': '1890-01-01T05:10:30'})), '01-01-1890 05:10:30 LMT');
    expect([placeText(const Terms(), r.placeName), placeText(const Terms(hindi: true), r.placeName)],
        ['Pune, Maharashtra, IN', 'Pune, Maharashtra']);
  });

  test('the engine zone at the place: historic IST offsets and DST zones', () {
    final e = Engine();
    Wall at(DateTime utc, String tz) => atPlace(e, utc, tz, 0, 0);
    expect(zoned(at(DateTime.utc(2026, 12, 7, 6, 30), 'Asia/Kolkata')), '07-12-2026 12:00 IST');
    expect(zoned(at(DateTime.utc(1943, 6, 1, 0, 0), 'Asia/Kolkata')), '01-06-1943 06:30 UTC+06:30'); // war time
    expect(zoned(at(DateTime.utc(1900, 6, 1, 0, 0), 'Asia/Kolkata')), '01-06-1900 05:21 MMT'); // Madras time, before IST
    expect(zoned(at(DateTime.utc(2026, 7, 1, 12), 'America/New_York')), '01-07-2026 08:00 EDT');
    expect(zoned(at(DateTime.utc(2026, 1, 1, 12), 'America/New_York')), '01-01-2026 07:00 EST');
    expect(zoned(at(DateTime.utc(2026, 7, 1, 12), 'Europe/London')), '01-07-2026 13:00 BST');
    expect(zoned(at(DateTime.utc(2026, 7, 1, 12), 'manual')), '01-07-2026 12:00 UT'); // no zone: UT, said so
  });

  test('spans as y/m/d and numbers grouped the Indian way', () {
    expect(yearsSpan(en, 10.3899), '10 y 4 m 20 d');
    expect(yearsSpan(hi, 10.3899), '10 वर्ष 4 मास 20 दिन');
    expect(yearsSpan(en, 0.5), '0 y 6 m 0 d');
    expect([grouped(3124458), grouped(999), grouped(100000)], ['31,24,458', '999', '1,00,000']);
  });

  test('Natal and Dasha show one date for the same period (the chart zone, not UT)', () {
    // 2000-01-01 12:00 UT, Bangalore: the maha dasha start is 1982-09-19 10:32 IST but 05:02 UT; periods that start
    // between 18:30 and 24:00 UT fell on different days before
    final r = ChartRecord(name: 'x', birthLocal: '2000-01-01T17:30:00', placeName: '', lat: 13.0, lon: 77.58,
        tzZone: 'Asia/Kolkata', utcOffsetS: 19800, jdUt: 2451545.0, profileId: 'parashari_lahiri');
    final now = 2461381.0; // 2026-12-07
    final natal = k.compute(jdUt: r.jdUt, lat: r.lat, lon: r.lon, ayanamsa: 'lahiri', trueNode: false, nowJd: now, year: 'saura');
    final chart = rs.TimeChart(jdUt: r.jdUt, lat: r.lat, lon: r.lon, ayanamsa: 'lahiri', trueNode: false, tz: r.tzZone);
    var rows = rs.dasha(chart: chart, system: 'vimshottari', year: 'saura', balance: 'longitude', path: Uint32List(0), atJd: now);
    final path = <int>[];
    for (final d in natal.dasha) {
      final i = rows.rows.indexWhere((x) => x.lord == d.lord && (x.start.jd - d.startJd).abs() < 1e-3);
      expect(i, isNot(-1), reason: d.lord);
      final row = rows.rows[i];
      expect(dmy(atChart(Engine(), r, d.startJd).local), tc.ymd(row.start));
      expect(dmy(atChart(Engine(), r, d.endJd).local), tc.ymd(row.end));
      path.add(i);
      rows = rs.dasha(chart: chart, system: 'vimshottari', year: 'saura', balance: 'longitude',
          path: Uint32List.fromList(path), atJd: now);
    }
  });
}
