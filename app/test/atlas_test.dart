// Place search in Devanagari and the Hindi place label, against the real atlas asset. Needs the host library (see
// test/views/time_views_test.dart).
import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/src/rust/api/atlas.dart' show atlasOpen;
import 'package:app/src/rust/frb_generated.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Devanagari place search and Hindi labels', () async {
    await RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib'));
    atlasOpen(path: 'assets/atlas/places_ship.sqlite');
    final e = Engine()..atlasReady = true;
    final jaipur = e.search('जयपुर').first;
    expect(jaipur.name, 'Jaipur');
    expect(placeLabel(jaipur, hindi: true), 'जयपुर, राजस्थान');
    expect(placeLabel(jaipur), 'Jaipur, Rajasthan');
    expect(e.search('जयपु').first.id, jaipur.id); // while typing
    expect(e.search('लंदन').map((p) => p.name), contains('London')); // no Hindi tag, a Devanagari alternate name
    expect(e.resolve(jaipur.id)!.nameHi, 'जयपुर');
    // a place stored in Devanagari reads in English in the English UI, with or without its id (UX r2 F-25)
    final r = ChartRecord(name: 'x', birthLocal: '1990-07-21T14:35:00', placeName: 'जयपुर, राजस्थान, IN',
        lat: jaipur.lat, lon: jaipur.lon, tzZone: 'Asia/Kolkata', utcOffsetS: 19800, jdUt: 2448094.0,
        profileId: 'parashari_lahiri');
    expect(r.placeFor(hindi: false), 'Jaipur, Rajasthan');
    expect((r..placeId = jaipur.id).placeFor(hindi: false), 'Jaipur, Rajasthan');
  });
}
