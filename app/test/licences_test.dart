import 'dart:io';

import 'package:app/settings/licences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the notices file parses into licence entries for the crates and the bundled data', () async {
    final entries = await parseNotices(File('assets/licenses/third_party_notices.txt').readAsStringSync()).toList();
    final packages = {for (final e in entries) ...e.packages};
    expect(packages, containsAll(['GeoNames place data', 'tzdata (IANA time zone database)', 'typst 0.15.1']));
    expect(packages.any((p) => p.startsWith('Swiss Ephemeris')), isTrue);
    for (final e in entries) {
      expect(e.paragraphs.map((p) => p.text).join().trim(), isNotEmpty, reason: '${e.packages}');
    }
  });
}
