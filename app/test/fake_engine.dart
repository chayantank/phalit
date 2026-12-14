import 'dart:convert';
import 'dart:typed_data';

import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';

const pune = Place(id: 1259229, name: 'Pune', admin1: 'Maharashtra', country: 'IN', lat: 18.51957, lon: 73.85535,
    population: 3124458, tz: 'Asia/Kolkata', nameHi: 'पुणे', admin1Hi: 'महाराष्ट्र');
const kolkata = Place(id: 1275004, name: 'Kolkata', admin1: 'West Bengal', country: 'IN', lat: 22.56263, lon: 88.36304,
    population: 4631392, tz: 'Asia/Kolkata');

/// A canned row: combust as the engine (engine_rs::combust, Surya Siddhanta orbs), the bhava as equal houses from the
/// lagna at [asc] (the canned madhyas below).
PlanetRow _p(String name, double lon, {double sun = 0, double asc = 0}) {
  final orb = const {'moon': 12.0, 'mars': 17.0, 'mercury': 14.0, 'jupiter': 11.0, 'venus': 10.0, 'saturn': 15.0}[name];
  final d = (lon - sun) % 360;
  return PlanetRow(name: name, lon: lon, sign: lon ~/ 30, retro: name == 'saturn', nakshatra: 'rohini', pada: 2,
      starLord: 'moon', subLord: 'venus', combust: orb != null && (d < orb || 360 - d < orb),
      bhava: name == 'lagna' ? 1 : ((lon - asc + 15) % 360) ~/ 30 + 1);
}

/// Canned engine for widget tests (the Rust library is not loaded in `flutter test`).
class FakeEngine extends Engine {
  FakeEngine() {
    atlasReady = true;
  }

  @override
  List<Place> search(String q) => [pune, kolkata]
      .where((p) => p.name.toLowerCase().startsWith(q.toLowerCase()) || (p.nameHi?.startsWith(q) ?? false))
      .toList();

  @override
  Place? resolve(int id) => [pune, kolkata].where((p) => p.id == id).firstOrNull;

  /// Two 1x1 PNG pages and a PDF that says so.
  @override
  Future<ReportPreview> renderReportPreview(ReportSpec spec, {double ppi = 110}) async => (specs..add(spec), ReportPreview(
      pdf: Uint8List.fromList('%PDF-1.7\n1 0 obj << /Type /Page >>\n2 0 obj << /Type /Page >>'.codeUnits),
      pages: [onePixelPng, onePixelPng])).$2;

  /// A page read zoomed: the same 1x1 PNG; the pages asked for, newest last.
  @override
  Future<Uint8List> renderReportPage(int page, double ppi) async => (pageRequests..add(page), onePixelPng).$2;
  final pageRequests = <int>[];

  /// The specs the builder asked for, newest last.
  final specs = <ReportSpec>[];

  /// report_rs::MODELS and PAGES, as the bridge gives them.
  @override
  List<ReportModel> reportModels() => [
        for (final (id, pages) in [
          ('brief', 'birth charts positions dasha_current yogas_key phal'),
          ('technical', 'birth charts positions_lords vargas shadbala ashtakavarga dasha_table kp transit yogas provenance'),
          ('kp', 'birth charts kp dasha_table provenance'),
          ('match', 'match birth'),
          ('traditional', 'cover birth panchang avakhada charts chandra positions dasha_table phal'),
          ('all', 'cover birth charts chandra bhava_chalit positions positions_lords avakhada panchang vargas shadbala ashtakavarga '
              'dasha_current dasha_table kp transit yogas_key yogas phal explain match notes provenance'),
        ])
          ReportModel(id: id, pages: pages.split(' ')),
      ];

  @override
  Avakhada avakhada(double jdUt, double lat, double lon, String ayanamsa) => Avakhada(sign: 1, nakshatra: 3, pada: 2, rows: [
        for (final (id, en, hi) in [('varna', 'Vaishya', 'वैश्य'), ('yoni', 'Serpent', 'सर्प'), ('gana', 'Manushya', 'मनुष्य'),
          ('nadi', 'Antya', 'अन्त्य'), ('tatva', 'Earth', 'पृथ्वी'), ('yunja', 'Purva', 'पूर्व'), ('syllable', 'Va', 'वा'),
          ('sign_lord', 'venus', 'शुक्र'), ('star_lord', 'moon', 'चन्द्र'), ('sign', 'taurus', '')])
          AvakhadaRow(id: id, en: en, hi: hi, source: 'test'),
      ], gaps: ['paya', 'vashya']);

  /// Kolkata on 1942-05-14 23:30 is a real fold (engine test); everything else is a plain IST reading.
  @override
  ToUt toUt(int local, Place p, {String? manual}) {
    Reading r(int off, String zone, String src) =>
        Reading(jdUt: jdFromUtc(fromNaive(local - off)), utc: local - off, offset: off, zoneName: zone, sourceRule: src);
    if (p.id == kolkata.id && fromNaive(local).year == 1942) {
      return ToUt(chosen: null, status: 'ambiguous', warnings: ['1942-05-14 23:30 occurs twice'],
          alternatives: [r(23400, 'Asia/Kolkata (+0630)', 'iana:Asia/Kolkata'), r(19800, 'Asia/Kolkata (IST)', 'iana:Asia/Kolkata')]);
    }
    return ToUt(chosen: r(19800, 'Asia/Kolkata (IST)', 'iana:Asia/Kolkata'), status: 'ok', warnings: [], alternatives: []);
  }

  @override
  LocalTime toLocal(int utc, Place p) => LocalTime(local: utc + 19800, offset: 19800, zoneName: 'IST', warnings: []);

  @override
  ChartView compute(double jdUt, double lat, double lon,
          {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) =>
      ayanamsa == 'raman'
          ? throw 'ayanamsa raman: not in the engine yet'
          : ChartView(
              jdUt: jdUt,
              ayanamsa: 23.6,
              asc: _p('lagna', 312.07),
              planets: [
                for (final (i, n) in ['sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu'].indexed)
                  _p(n, (i * 37.0 + (nowJd - jdUt) * 0.1) % 360, sun: (nowJd - jdUt) * 0.1 % 360, asc: 312.07),
              ],
              dasha: [ChartDashaRow(lord: 'venus', startJd: jdUt, endJd: jdUt + 7305)],
              madhyas: Float64List.fromList([for (var h = 0; h < 12; h++) (312.07 + 30 * h) % 360]),
              sandhis: Float64List.fromList([for (var h = 0; h < 12; h++) (297.07 + 30 * h) % 360]),
            );

  @override
  List<int> vargaSigns(List<double> lons, int n) => [for (final l in lons) (l * n ~/ 30) % 12];

  @override
  BirthPanchang panchang(double jdUt, double lat, double lon, int offsetS, String sunrise, {String ayanamsa = 'lahiri'}) =>
      const BirthPanchang(
      vara: 'monday', tithi: 'shukla_navami', paksha: 'sukla', nakshatra: 'rohini', yoga: 'vishkambha', karana: 'bava',
      sunriseJd: 2445771.55, sunsetJd: 2445772.05);
}

ChartRecord sampleChart({String name = 'Ramesh Kumar', List<String> tags = const ['vip']}) => ChartRecord(
      name: name, sex: 'm', birthLocal: '1984-03-12T06:40:00', placeName: 'Pune, Maharashtra, IN', placeId: pune.id,
      lat: pune.lat, lon: pune.lon, country: 'IN', admin1: 'Maharashtra', tzZone: 'Asia/Kolkata',
      tzChoice: {'label': 'Asia/Kolkata (IST)', 'source_rule': 'iana:Asia/Kolkata', 'offset': 19800},
      utcOffsetS: 19800, jdUt: 2445771.548611, accuracy: 'B', uncertaintyMin: 10, profileId: 'parashari_lahiri',
      folder: 'Clients', notes: 'first visit', tags: tags,
    );

final onePixelPng = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=');
