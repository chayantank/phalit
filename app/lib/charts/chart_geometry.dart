/// Chart cells in a unit square (0..1). Pure geometry, no Flutter widgets; see README.md for sources.
library;

import 'dart:ui';

import 'chart_data.dart';

/// Outer-ring thickness, relative to the inner chart side.
const ringThickness = 0.13;

class ChartCell {
  const ChartCell({required this.index, required this.polygon, required this.textBoxes, this.numberAt, this.ringBox});

  /// House 1..12 for North; sign 0..11 for South and East.
  final int index;
  final List<Offset> polygon;

  /// Candidate label boxes inside the polygon, tried in turn; the one allowing the largest font wins.
  final List<Rect> textBoxes;

  /// Where North draws the sign number.
  final Offset? numberAt;

  /// Overlay strip outside the chart (South/East), may have negative coordinates.
  final Rect? ringBox;

  Rect get bounds {
    var r = Rect.fromPoints(polygon.first, polygon.first);
    for (final p in polygon) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    return r;
  }

  Offset get centroid => polygon.reduce((a, b) => a + b) / polygon.length.toDouble();
}

List<ChartCell> chartCells(ChartStyle style) => switch (style) {
      ChartStyle.north => _north,
      ChartStyle.south => _south,
      ChartStyle.east => _east,
    };

/// Centre area free for a title (South/East); null for North.
Rect? centreRect(ChartStyle style) => switch (style) {
      ChartStyle.north => null,
      ChartStyle.south => const Rect.fromLTRB(.25, .25, .75, .75),
      ChartStyle.east => const Rect.fromLTRB(1 / 3, 1 / 3, 2 / 3, 2 / 3),
    };

/// Convex polygon containment, edges included (within [eps]).
bool polygonContains(List<Offset> poly, Offset p, {double eps = 1e-9}) {
  var sign = 0;
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final cross = (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
    if (cross.abs() <= eps) continue;
    final s = cross > 0 ? 1 : -1;
    if (sign == 0) sign = s;
    if (s != sign) return false;
  }
  return true;
}

// ---------------------------------------------------------------- North
// Square, both diagonals and the inner diamond. House 1 is the top diamond; houses run counter-clockwise.

const _c = Offset(.5, .5);
const _t = Offset(.5, 0), _r = Offset(1, .5), _b = Offset(.5, 1), _l = Offset(0, .5);
const _tl = Offset(0, 0), _tr = Offset(1, 0), _br = Offset(1, 1), _bl = Offset(0, 1);
const _qtl = Offset(.25, .25), _qtr = Offset(.75, .25), _qbr = Offset(.75, .75), _qbl = Offset(.25, .75);

/// Diamond house: [centre], [n] = unit vector toward the chart centre.
ChartCell _diamond(int house, List<Offset> poly, Offset centre, Offset n) {
  final c = centre - n * .02;
  return ChartCell(
    index: house,
    polygon: poly,
    numberAt: centre + n * .19,
    textBoxes: [
      // extent across n + extent along n = .44 keeps the box inside the rhombus; many shapes, so stacked labels fit
      for (var across = .12; across < .39; across += .02)
        Rect.fromCenter(
          center: c,
          width: n.dx == 0 ? across : .44 - across,
          height: n.dx == 0 ? .44 - across : across,
        ),
    ],
  );
}

/// Edge triangle: base on the outer edge centred at [baseMid], apex 0.25 inward at [apex].
ChartCell _edgeTri(int house, List<Offset> poly, Offset baseMid, Offset apex) {
  final n = (apex - baseMid) / .25; // inward unit vector
  final t = Offset(n.dy.abs(), n.dx.abs()); // along the edge
  return ChartCell(
    index: house,
    polygon: poly,
    numberAt: apex - n * .055,
    textBoxes: [
      for (var d = .05; d < .175; d += .01)
        Rect.fromPoints(baseMid + n * .01 - t * (.24 - d), baseMid + n * d + t * (.24 - d)),
    ],
  );
}

final _north = [
  _diamond(1, [_t, _qtr, _c, _qtl], const Offset(.5, .25), const Offset(0, 1)),
  _edgeTri(2, [_tl, _t, _qtl], const Offset(.25, 0), _qtl),
  _edgeTri(3, [_tl, _qtl, _l], const Offset(0, .25), _qtl),
  _diamond(4, [_l, _qtl, _c, _qbl], const Offset(.25, .5), const Offset(1, 0)),
  _edgeTri(5, [_l, _qbl, _bl], const Offset(0, .75), _qbl),
  _edgeTri(6, [_bl, _qbl, _b], const Offset(.25, 1), _qbl),
  _diamond(7, [_b, _qbl, _c, _qbr], const Offset(.5, .75), const Offset(0, -1)),
  _edgeTri(8, [_b, _qbr, _br], const Offset(.75, 1), _qbr),
  _edgeTri(9, [_br, _qbr, _r], const Offset(1, .75), _qbr),
  _diamond(10, [_r, _qbr, _c, _qtr], const Offset(.75, .5), const Offset(-1, 0)),
  _edgeTri(11, [_r, _qtr, _tr], const Offset(1, .25), _qtr),
  _edgeTri(12, [_tr, _qtr, _t], const Offset(.75, 0), _qtr),
];

// ---------------------------------------------------------------- South
// 4x4 ring, Pisces top-left, Aries next to it, signs clockwise (same table as the spike in main.dart).

/// (row, col) of each sign, Aries = 0.
const southCells = [
  (0, 1), (0, 2), (0, 3), (1, 3), (2, 3), (3, 3),
  (3, 2), (3, 1), (3, 0), (2, 0), (1, 0), (0, 0),
];

final _south = [
  for (var s = 0; s < 12; s++) _southCell(s),
];

ChartCell _southCell(int s) {
  final (row, col) = southCells[s];
  final r = Rect.fromLTWH(col / 4, row / 4, .25, .25);
  const m = ringThickness;
  final Rect ring;
  if (row == 0 || row == 3) {
    final y = row == 0 ? -m : 1.0;
    ring = Rect.fromLTRB(col == 0 ? -m : r.left, y, col == 3 ? 1 + m : r.right, y + m);
  } else {
    final x = col == 0 ? -m : 1.0;
    ring = Rect.fromLTRB(x, r.top, x + m, r.bottom);
  }
  final box = r.deflate(.012);
  return ChartCell(
    index: s,
    polygon: [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft],
    textBoxes: [box],
    ringBox: ring.deflate(.006),
  );
}

// ---------------------------------------------------------------- East
// 3x3 frame, Aries top-centre, signs anti-clockwise; corner squares split by diagonals into two signs each.

const _e = 1 / 3, _f = 2 / 3;

ChartCell _eastRect(int sign, Rect r, Rect ring) => ChartCell(
      index: sign,
      polygon: [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft],
      textBoxes: [r.deflate(.012)],
      ringBox: ring.deflate(.006),
    );

/// Corner triangle with its right angle at [q] and legs to [u], [v].
ChartCell _eastTri(int sign, Offset q, Offset u, Offset v, Rect ring) {
  Rect box(double a, double b) {
    final far = q + (u - q) * a + (v - q) * b;
    final r = Rect.fromPoints(q, far);
    return r.deflate(.008);
  }

  return ChartCell(
    index: sign,
    polygon: [q, u, v],
    textBoxes: [box(.5, .5), box(.36, .64), box(.64, .36)],
    ringBox: ring.deflate(.006),
  );
}

const _m = ringThickness;
final _east = [
  _eastRect(0, const Rect.fromLTRB(_e, 0, _f, _e), const Rect.fromLTRB(_e, -_m, _f, 0)),
  _eastTri(1, const Offset(_e, 0), const Offset(0, 0), const Offset(_e, _e), const Rect.fromLTRB(0, -_m, _e, 0)),
  _eastTri(2, const Offset(0, _e), const Offset(0, 0), const Offset(_e, _e), const Rect.fromLTRB(-_m, 0, 0, _e)),
  _eastRect(3, const Rect.fromLTRB(0, _e, _e, _f), const Rect.fromLTRB(-_m, _e, 0, _f)),
  _eastTri(4, const Offset(0, _f), const Offset(0, 1), const Offset(_e, _f), const Rect.fromLTRB(-_m, _f, 0, 1)),
  _eastTri(5, const Offset(_e, 1), const Offset(0, 1), const Offset(_e, _f), const Rect.fromLTRB(0, 1, _e, 1 + _m)),
  _eastRect(6, const Rect.fromLTRB(_e, _f, _f, 1), const Rect.fromLTRB(_e, 1, _f, 1 + _m)),
  _eastTri(7, const Offset(_f, 1), const Offset(1, 1), const Offset(_f, _f), const Rect.fromLTRB(_f, 1, 1, 1 + _m)),
  _eastTri(8, const Offset(1, _f), const Offset(1, 1), const Offset(_f, _f), const Rect.fromLTRB(1, _f, 1 + _m, 1)),
  _eastRect(9, const Rect.fromLTRB(_f, _e, 1, _f), const Rect.fromLTRB(1, _e, 1 + _m, _f)),
  _eastTri(10, const Offset(1, _e), const Offset(1, 0), const Offset(_f, _e), const Rect.fromLTRB(1, 0, 1 + _m, _e)),
  _eastTri(11, const Offset(_f, 0), const Offset(1, 0), const Offset(_f, _e), const Rect.fromLTRB(_f, -_m, 1, 0)),
];
