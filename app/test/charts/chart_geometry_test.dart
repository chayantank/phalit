import 'dart:math' as math;
import 'dart:ui';

import 'package:app/charts/chart_geometry.dart';
import 'package:app/charts/kundli_chart.dart';
import 'package:flutter_test/flutter_test.dart';

double area(List<Offset> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final u = p[i], v = p[(i + 1) % p.length];
    a += u.dx * v.dy - v.dx * u.dy;
  }
  return a.abs() / 2;
}

ChartCell cellAt(ChartStyle s, Offset p) => chartCells(s).singleWhere((c) => polygonContains(c.polygon, p));

/// Angle of a point around the chart centre, clockwise on screen from 12 o'clock, in [0, 2π).
double clockwise(Offset p) => ((p - const Offset(.5, .5)).direction + math.pi / 2) % (2 * math.pi);

/// Same, counter-clockwise.
double counterClockwise(Offset p) => (2 * math.pi - clockwise(p)) % (2 * math.pi);

void main() {
  for (final style in ChartStyle.values) {
    group(style.name, () {
      final cells = chartCells(style);

      test('12 cells tile the square (minus the centre)', () {
        expect(cells.map((c) => c.index).toSet().length, 12);
        final centre = centreRect(style);
        final total = cells.fold(0.0, (a, c) => a + area(c.polygon)) +
            (centre == null ? 0 : centre.width * centre.height);
        expect(total, closeTo(1, 1e-9));
        // Each centroid lies in its own cell only, so cells don't overlap.
        for (final c in cells) {
          expect(cellAt(style, c.centroid).index, c.index);
        }
      });

      test('text boxes stay inside their cell and clear of the sign number', () {
        for (final c in cells) {
          for (final b in c.textBoxes) {
            for (final p in [b.topLeft, b.topRight, b.bottomLeft, b.bottomRight]) {
              expect(polygonContains(c.polygon, p, eps: 1e-6), isTrue, reason: '${style.name} ${c.index} $b');
            }
            if (c.numberAt != null) {
              expect(b.inflate(.015).contains(c.numberAt!), isFalse, reason: '${style.name} ${c.index} $b');
            }
          }
          if (c.ringBox != null) {
            expect(const Rect.fromLTRB(0, 0, 1, 1).overlaps(c.ringBox!), isFalse);
          }
        }
      });
    });
  }

  test('North: house 1 top diamond, 4 left, 7 bottom, 10 right; houses counter-clockwise', () {
    expect(cellAt(ChartStyle.north, const Offset(.5, .25)).index, 1);
    expect(cellAt(ChartStyle.north, const Offset(.25, .5)).index, 4);
    expect(cellAt(ChartStyle.north, const Offset(.5, .75)).index, 7);
    expect(cellAt(ChartStyle.north, const Offset(.75, .5)).index, 10);
    expect(cellAt(ChartStyle.north, const Offset(.25, .05)).index, 2);
    expect(cellAt(ChartStyle.north, const Offset(.75, .05)).index, 12);
    final a = [for (final c in chartCells(ChartStyle.north)) counterClockwise(c.centroid)];
    for (var h = 1; h < 12; h++) {
      expect(a[h], greaterThan(a[h - 1]), reason: 'house ${h + 1}');
    }
  });

  test('South: Pisces top-left, Aries next, signs clockwise', () {
    expect(cellAt(ChartStyle.south, const Offset(.1, .1)).index, 11);
    expect(cellAt(ChartStyle.south, const Offset(.35, .1)).index, 0);
    expect(cellAt(ChartStyle.south, const Offset(.9, .1)).index, 2);
    expect(cellAt(ChartStyle.south, const Offset(.9, .9)).index, 5);
    expect(cellAt(ChartStyle.south, const Offset(.1, .9)).index, 8);
    final cells = chartCells(ChartStyle.south);
    // Angles measured from Aries, so the sequence must climb through all 12 signs.
    double fromAries(int s) => (clockwise(cells[s].centroid) - clockwise(cells[0].centroid)) % (2 * math.pi);
    for (var s = 1; s < 12; s++) {
      expect(fromAries(s), greaterThan(fromAries(s - 1)), reason: signNames[s]);
    }
  });

  test('East: Aries top-centre, signs anti-clockwise, corners split by diagonals', () {
    const e = 1 / 3;
    expect(cellAt(ChartStyle.east, const Offset(.5, .1)).index, 0);
    expect(cellAt(ChartStyle.east, const Offset(e - .05, .05)).index, 1); // Taurus: top-left, upper
    expect(cellAt(ChartStyle.east, const Offset(.05, e - .05)).index, 2); // Gemini: top-left, lower
    expect(cellAt(ChartStyle.east, const Offset(.1, .5)).index, 3);
    expect(cellAt(ChartStyle.east, const Offset(.5, .9)).index, 6);
    expect(cellAt(ChartStyle.east, const Offset(.9, .5)).index, 9);
    expect(cellAt(ChartStyle.east, const Offset(1 - e + .05, .05)).index, 11); // Pisces: top-right, upper
    final cells = chartCells(ChartStyle.east);
    for (var s = 1; s < 12; s++) {
      expect(counterClockwise(cells[s].centroid), greaterThan(counterClockwise(cells[s - 1].centroid)),
          reason: signNames[s]);
    }
  });

  group('ChartData', () {
    const d = ChartData(ascendantSign: 2);
    test('whole-sign houses from the ascendant', () {
      expect(d.signOfHouse(1), 2);
      expect(d.signOfHouse(12), 1);
      expect(d.houseOf(const ChartBody(abbr: 'Su', sign: 1)), 12);
      expect(d.houseOf(const ChartBody(abbr: 'Su', sign: 1, house: 11)), 11);
      expect(d.houseOfSign(2), 1);
    });
    test('KP cusps: sign numbers and intercepted signs', () {
      // Sign 3 holds cusps 2 and 3; sign 5 is intercepted.
      const kp = ChartData(ascendantSign: 2, cuspSigns: [2, 3, 3, 4, 6, 7, 8, 9, 9, 10, 0, 1]);
      expect(kp.signOfHouse(3), 3);
      expect(kp.houseOfSign(3), 2);
      expect(kp.houseOfSign(5), 4); // no cusp: falls back to whole sign
    });
    test('labels and spoken text', () {
      const ra = ChartBody(abbr: 'Ra', sign: 2, degree: 11.27, states: {BodyState.retrograde});
      String plain(String s) => s.replaceAll('\u2060', '').replaceAll('\u2009', ' ');
      expect(plain(ra.label(degrees: true)), 'Ra 11°16′ ℞');
      expect(plain(ra.label()), 'Ra ℞');
      expect(plain(ra.label(script: ChartScript.devanagari)), 'रा व');
      expect(plain(ra.label(style: MarkerStyle.minusPrefix)), '-Ra');
      expect(plain(ra.label(style: MarkerStyle.rSuffix, degrees: true)), 'RaR 11°16′');
      expect(ra.spoken(), 'Rahu 11°16′ retrograde');
      expect(ra.spoken(hindi: true), endsWith('11°16′ वक्री')); // screen readers hear the chart's language
      const sa = ChartBody(
          abbr: 'Sa', sign: 10, states: {BodyState.combust, BodyState.exalted, BodyState.vargottama, BodyState.ownSign});
      expect(plain(sa.label()), 'Sa c ↑ ◦ □'); // apart: never read as one word
      expect(plain(sa.label(script: ChartScript.devanagari)), 'श अ ↑ ◦ □');
      expect(const ChartBody(abbr: 'As', sign: 4, degree: 5.17).spoken(hindi: true), 'लग्न 5°10′');
      expect(markerWord(BodyState.retrograde, ChartScript.devanagari), 'वक्री');
      expect(formatDegree(29.9999), '29°59′');
    });
  });
}
