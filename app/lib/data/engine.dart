import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'db.dart';
import '../src/rust/api/atlas.dart' as atlas;
import '../src/rust/api/atlas.dart' show Place, ToUt, LocalTime;
import '../src/rust/api/import.dart' as imp;
import '../src/rust/api/import.dart' show ImportItem, CsvResult;
import '../src/rust/api/kp.dart' as kp;
import '../src/rust/api/report.dart' as rep;
import '../src/rust/api/report.dart' show ReportSpec, ReportPreview, ReportModel;
import '../src/rust/api/rules.dart' as rules;
import '../src/rust/api/rules.dart' show Avakhada;
import '../src/rust/api/kundli.dart' as k;
import '../src/rust/api/kundli.dart' show ChartView, BirthPanchang;
import '../src/rust/frb_generated.dart';

export '../src/rust/api/atlas.dart' show Place, Reading, ToUt, LocalTime;
export '../src/rust/api/kundli.dart' show ChartView, PlanetRow, ChartDashaRow, BirthPanchang;
export '../src/rust/api/import.dart' show ImportItem, CsvResult;
export '../src/rust/api/report.dart' show ReportSpec, ReportPreview, ReportPartner, ReportModel;
export '../src/rust/api/rules.dart' show Avakhada, AvakhadaRow;

/// The Rust core as the UI sees it. Tests subclass this with canned answers (no native library in widget tests).
class Engine {
  /// The chart database looks up Hindi place names through this engine's atlas ([ChartRecord.placeFor]).
  Engine() {
    ChartDb.hindiPlace = (id) => !atlasReady
        ? null
        : switch (resolve(id)) {
            final p? when p.nameHi != null => placeLabel(p, hindi: true),
            _ => '',
          };
    ChartDb.englishPlace = (id, name, lat, lon) {
      final p = id != null ? resolve(id) : _placeAt(name, lat, lon);
      return p == null ? null : placeLabel(p);
    };
    ChartDb.hindiPlaceAt = (name, lat, lon) => switch (_placeAt(name, lat, lon)) {
          final p? when p.nameHi != null => placeLabel(p, hindi: true),
          _ => null,
        };
  }

  /// The atlas place named [name] ("Fīrozābād, Uttar Pradesh") at about [lat], [lon]; looked up once per chart place.
  Place? _placeAt(String name, double lat, double lon) {
    if (!atlasReady) return null;
    return _at.putIfAbsent('$name $lat $lon', () {
      try {
        return search(name.split(',').first.trim())
            .where((p) => (p.lat - lat).abs() < 0.1 && (p.lon - lon).abs() < 0.1)
            .firstOrNull;
      } catch (_) {
        return null;
      }
    });
  }

  final _at = <String, Place?>{};

  bool atlasReady = false;

  /// Loads the Rust library and opens the bundled atlas (copied out of the assets on first run).
  static Future<Engine> start() async {
    await RustLib.init();
    // Swiss Ephemeris files are compiled into the core and written here on first use; throws if that fails.
    k.initEphemeris(dir: (await getApplicationSupportDirectory()).path);
    final e = Engine();
    try {
      final f = File('${(await getApplicationSupportDirectory()).path}/places_ship.sqlite');
      // a new app version ships a new atlas (columns change too): copy again when the size differs
      final data = await rootBundle.load('assets/atlas/places_ship.sqlite');
      if (!f.existsSync() || f.lengthSync() != data.lengthInBytes) {
        await f.parent.create(recursive: true);
        await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      }
      atlas.atlasOpen(path: f.path);
      e.atlasReady = true;
    } catch (_) {
      // no atlas in this build: the entry dialog falls back to manual coordinates and offset
    }
    return e;
  }

  /// Place search; Devanagari works too (जयपुर), through the Hindi names and a Latin reading.
  List<Place> search(String q) => atlasReady ? atlas.atlasSearch(query: q, limit: 12) : const [];

  /// The atlas entry of a saved place id (for its Hindi name); null when unknown or no atlas.
  Place? resolve(int id) => atlasReady ? atlas.atlasResolve(id: id) : null;

  /// Wall-clock [local] (see [naiveSeconds]) at [p] -> UT. [manual]: "LMT", "+05:30" or an override rule id.
  ToUt toUt(int local, Place p, {String? manual}) => atlas.localToUt(local: local, place: p, manual: manual);

  LocalTime toLocal(int utc, Place p) => atlas.utToLocal(utc: utc, place: p);

  ChartView compute(double jdUt, double lat, double lon,
          {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) =>
      k.compute(jdUt: jdUt, lat: lat, lon: lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);

  List<int> vargaSigns(List<double> lons, int n) => k.vargaSigns(lons: lons, n: n);

  /// Placidus house (1-12) by body name ('lagna', 'sun', ...), KP New: the houses the KP profile shows.
  Map<String, int> placidusHouses(double jdUt, double lat, double lon) {
    final c = kp.kpChart(input: kp.KpInput(jdUt: jdUt, lat: lat, lon: lon, horary: 0, nodeRule: 'ksk', aspectMode: 'sign', level5: false, ayanamsa: 'kp_new', trueNode: false));
    return {'lagna': 1, for (final p in c.planets) p.name: p.house};
  }

  /// The panchang at birth; [ayanamsa] (the chart's) places its nakshatra and yoga.
  BirthPanchang panchang(double jdUt, double lat, double lon, int offsetS, String sunrise, {String ayanamsa = 'lahiri'}) =>
      k.birthPanchang(jdUt: jdUt, lat: lat, lon: lon, utcOffsetS: offsetS, sunrise: sunrise, ayanamsa: ayanamsa);

  /// One `.jhd` birth file; throws the reason when it is not one.
  Future<ImportItem> importJhd(List<int> bytes, String fileName) => imp.importJhd(bytes: bytes, fileName: fileName);

  /// A CSV of charts; throws only for a whole-file problem (a bad row carries its own error).
  Future<CsvResult> importCsv(List<int> bytes) => imp.importCsv(bytes: bytes);

  /// The report as PDF bytes, rendered off the UI thread.
  Future<Uint8List> renderReport(ReportSpec spec) => rep.renderReport(spec: spec);

  /// The built-in report models (id, pages in order), then "all" with every page id.
  List<ReportModel> reportModels() => rep.reportModels();

  /// The PDF plus every page as a PNG at [ppi] (the builder's preview), off the UI thread.
  Future<ReportPreview> renderReportPreview(ReportSpec spec, {double ppi = 110}) =>
      rep.renderReportPreview(spec: spec, ppi: ppi);

  /// Page [page] (from 0) of the last preview as a PNG at [ppi], without compiling again: the page read zoomed.
  Future<Uint8List> renderReportPage(int page, double ppi) => rep.renderReportPage(page: page, ppi: ppi);

  /// Avakhada chakra of a birth: rows with their sources, and the attributes left out for want of one.
  Avakhada avakhada(double jdUt, double lat, double lon, String ayanamsa) =>
      rules.avakhada(jdUt: jdUt, lat: lat, lon: lon, ayanamsa: ayanamsa);
}

/// A place as shown: in Hindi the atlas's Hindi names when it has them, and no country code for India.
String placeLabel(Place p, {bool hindi = false}) => [
      hindi ? p.nameHi ?? p.name : p.name,
      ?(hindi ? p.admin1Hi ?? p.admin1 : p.admin1),
      if (p.country != 'IN') ?p.country,
    ].join(', ');

/// Wall-clock or UTC date-time <-> naive seconds since 1970-01-01, as the atlas bridge uses.
int naiveSeconds(DateTime t) =>
    DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second).millisecondsSinceEpoch ~/ 1000;
DateTime fromNaive(int s) => DateTime.fromMillisecondsSinceEpoch(s * 1000, isUtc: true);

double jdFromUtc(DateTime utc) => utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
DateTime utcFromJd(double jd) => DateTime.fromMillisecondsSinceEpoch(((jd - 2440587.5) * 86400000).round(), isUtc: true);
