// Localisation gates: every English string has a Hindi one, the generated glossary matches the YAML, and Terms
// picks names by language and names mode.
import 'dart:convert';
import 'dart:io';

import 'package:app/l10n/terms.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/gen_terms.dart' as gen;

Map<String, dynamic> arb(String lang) => json.decode(File('lib/l10n/app_$lang.arb').readAsStringSync());

void main() {
  test('every ARB key has a Hindi translation', () {
    final en = arb('en').keys.where((k) => !k.startsWith('@')).toSet();
    final hi = arb('hi').keys.where((k) => !k.startsWith('@')).toSet();
    expect(en.difference(hi), isEmpty, reason: 'missing in app_hi.arb');
    expect(hi.difference(en), isEmpty, reason: 'only in app_hi.arb');
  });

  test('lib/l10n/glossary.g.dart is up to date (dart run tool/gen_terms.dart)', () {
    expect(File(gen.target).readAsStringSync(), gen.generate(File(gen.source).readAsStringSync()));
  });

  test('Terms: language, names mode, abbreviations, engine ids', () {
    const en = Terms(), sa = Terms(names: Names.sanskrit), hi = Terms(hindi: true);
    expect([en.planet('jupiter'), sa.planet('jupiter'), hi.planet('jupiter')], ['Jupiter', 'Guru', 'गुरु']);
    expect([en.planetAbbr('sun'), hi.planetAbbr('sun'), hi.planetAbbr('lagna')], ['Su', 'सू', 'ल']);
    expect([en.sign(11), en.signAbbr(0), hi.sign(0)], ['Pisces', 'Ar', 'मेष']);
    expect(en.nakshatra('Purva Phalguni'), 'Purva Phalguni');
    expect(hi.nakshatra('purva_phalguni'), 'पूर्वाफाल्गुनी');
    expect([en.tithi(30), hi.tithi(16)], ['Amavasya', 'प्रतिपदा']);
    expect([en.varga(9), hi.varga(9), en.vara('guru'), en.bhava(10), sa.bhava(10)],
        ['Navamsa', 'नवांश', 'Thursday', '10th house', 'Karma']);
    expect([en.upagraha('mandi'), en.upagraha('mandi_pd'), en.karakaAbbr('atmakaraka'), hi.karakaAbbr('atmakaraka')],
        ['Gulika', 'Mandi', 'AK', 'आ.का.']);
    expect(en.dashaLevel('antar'), 'Antardasha');
    expect(en.planet('not_in_glossary'), 'Not In Glossary'); // shown, never dropped
    expect(hi.draft(G.rashi, 'aries'), isTrue);
  });

  test("every engine nakshatra, tithi, yoga, karana, vara and masa spelling has a Hindi name (Hindi audit P0-2)", () {
    const hi = Terms(hindi: true);
    // the engine's own name lists, read from its source so a new spelling there fails here
    List<String> names(String file, String constName) {
      final src = File('../engine_rs/src/$file').readAsStringSync();
      final body = RegExp('const $constName: \\[&str; \\d+\\] = \\[([^\\]]*)\\]').firstMatch(src)![1]!;
      return [for (final m in RegExp('"([^"]+)"').allMatches(body)) m[1]!];
    }
    final devanagari = RegExp(r'^[\u0900-\u097F ()]+$');
    for (final (g, file, name) in [
      (G.nakshatra, 'lib.rs', 'NAKSHATRAS'), (G.nakshatra, 'panchang.rs', 'NAK_NAMES'), (G.tithi, 'panchang.rs', 'TITHI'),
      (G.yoga, 'panchang.rs', 'YOGA'), (G.karana, 'panchang.rs', 'KARANA_MOVABLE'), (G.vara, 'panchang.rs', 'VARA_NAMES'),
      (G.masa, 'panchang.rs', 'MONTHS'), (G.samvatsara, 'panchang.rs', 'SAMVATSARA'),
    ]) {
      final ids = names(file, name);
      expect(ids, isNotEmpty);
      for (final id in ids) {
        expect(hi.name(g, id), matches(devanagari), reason: '$file $name: $id');
      }
    }
    expect([hi.nakshatra('Ashvini'), hi.nakshatra('swati'), hi.name(G.tithi, 'Ekadasi')], ['अश्विनी', 'स्वाति', 'एकादशी']);
  });
}
