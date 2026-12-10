// A lone planet with two flags in a narrow North side triangle keeps its degree: "Ju 15°49′ ◦□" wraps under the
// abbreviation instead of going to the "°" chip. Every house, phone chart sides, both scripts.
// SHOTS=<dir> also writes the charts there.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/charts/kundli_chart.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_charts.dart';

/// The review chart: Aquarius lagna, Jupiter alone in Sagittarius (vargottama, own sign), Saturn retrograde.
const review = ChartData(ascendantSign: 10, ascendantDegree: 12.07, bodies: [
  ChartBody(abbr: 'Su', sign: 4, degree: 1.33),
  ChartBody(abbr: 'Mo', sign: 5, degree: 8.33),
  ChartBody(abbr: 'Ma', sign: 6, degree: 15.33),
  ChartBody(abbr: 'Me', sign: 2, degree: 22.33),
  ChartBody(abbr: 'Ju', sign: 8, degree: 15.83, states: {BodyState.vargottama, BodyState.ownSign}),
  ChartBody(abbr: 'Ve', sign: 10, degree: 6.33),
  ChartBody(abbr: 'Sa', sign: 0, degree: 13.33, states: {BodyState.retrograde}),
  ChartBody(abbr: 'Ra', sign: 11, degree: 20.33),
  ChartBody(abbr: 'Ke', sign: 5, degree: 27.33),
]);

String _text(LaidCell c) => c.texts.map((x) => x.$1.text!.toPlainText()).join(' ').replaceAll('⁠', '');

void main() {
  final base = buildTheme(Brightness.light).textTheme.bodyMedium!;

  // chart sides on 340, 360 and 412 dp phones (the pager page has 8 dp padding each side)
  for (final script in ChartScript.values) {
    for (final side in [324.0, 344.0, 396.0]) {
      test('lone flagged planet keeps its degree in every house: ${script.name} $side', () {
        for (var h = 1; h <= 12; h++) {
          final d = ChartData(ascendantSign: 10, bodies: [
            ChartBody(abbr: 'Ju', sign: (10 + h - 1) % 12, degree: 15.83,
                states: const {BodyState.vargottama, BodyState.ownSign}),
          ]);
          final l = ChartLayout.compute(data: d, style: ChartStyle.north, side: side, baseStyle: base,
              tokens: Tokens.light, script: script, showDegrees: true);
          final c = l.cells.singleWhere((c) => c.house == h);
          final text = _text(c);
          expect(c.undegreed, isEmpty, reason: 'house $h: $text');
          expect(c.moreRect, isNull, reason: 'house $h');
          expect(text, contains('15°49′'), reason: 'house $h');
          expect(text, contains('◦'), reason: 'house $h');
          final r = c.bodyRects.firstWhere((x) => x.$2.abbr == 'Ju').$1;
          expect(c.bounds.inflate(1).contains(r.topLeft) && c.bounds.inflate(1).contains(r.bottomRight), isTrue,
              reason: 'house $h: $r outside ${c.bounds}');
        }
      });
    }
  }

  test('the review chart: Jupiter in house 11 with its degree, no chip anywhere', () {
    for (final script in ChartScript.values) {
      for (final side in [324.0, 344.0, 396.0]) {
        final l = ChartLayout.compute(data: review, style: ChartStyle.north, side: side, baseStyle: base,
            tokens: Tokens.light, script: script, showDegrees: true);
        expect(_text(l.cells.singleWhere((c) => c.house == 11)), contains('15°49′'), reason: '${script.name} $side');
        for (final c in l.cells) {
          expect(c.moreRect, isNull, reason: '${script.name} $side house ${c.house}: ${_text(c)}');
        }
      }
    }
  });

  final dir = Platform.environment['SHOTS'];
  for (final (name, data) in [('review', review), ('crowded', crowded)]) {
    for (final hi in [false, true]) {
      for (final side in [324.0, 344.0, 396.0]) {
        testWidgets('shot $name ${hi ? 'hi' : 'en'} $side', (t) async {
          t.view.physicalSize = Size.square(side);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(host(
              KundliChart(data: data, showDegrees: true, script: hi ? ChartScript.devanagari : ChartScript.latin),
              size: side));
          expect(t.takeException(), isNull);
          await t.runAsync(() async {
            final root = t.binding.renderViews.first;
            final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size, pixelRatio: 2);
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/chart_${name}_${hi ? 'hi' : 'en'}_${side.round()}.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        }, skip: dir == null);
      }
    }
  }
}
