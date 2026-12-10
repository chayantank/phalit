// Crowded houses: labels never below 11 px (Devanagari 1.08×), degrees 11 px, crowded 9 px;
// two columns, smaller degrees, then a "°" or "+N" chip whose tooltip lists them with their degrees.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_charts.dart';

/// 15 Aug 1947 00:00 Delhi: Taurus lagna, five bodies in Cancer.
const india = ChartData(ascendantSign: 1, ascendantDegree: 7.77, bodies: [
  ChartBody(abbr: 'Su', sign: 3, degree: 27.99),
  ChartBody(abbr: 'Mo', sign: 3, degree: 3.98, states: {BodyState.ownSign}),
  ChartBody(abbr: 'Ma', sign: 2, degree: 7.46),
  ChartBody(abbr: 'Me', sign: 3, degree: 13.67, states: {BodyState.combust}),
  ChartBody(abbr: 'Ju', sign: 6, degree: 25.88),
  ChartBody(abbr: 'Ve', sign: 3, degree: 22.56, states: {BodyState.combust}),
  ChartBody(abbr: 'Sa', sign: 3, degree: 20.47, states: {BodyState.combust}),
  ChartBody(abbr: 'Ra', sign: 1, degree: 5.07, states: {BodyState.retrograde}),
  ChartBody(abbr: 'Ke', sign: 7, degree: 5.07, states: {BodyState.retrograde}),
]);

void main() {
  final base = buildTheme(Brightness.light).textTheme.bodyMedium!;
  for (final (name, data) in [('1947', india), ('stellium', crowded)]) {
    for (final style in ChartStyle.values) {
      for (final script in ChartScript.values) {
        for (final side in [230.0, 300.0, 335.0, 428.0, 548.0]) {
          test('$name ${style.name} ${script.name} $side', () {
            final l = ChartLayout.compute(
                data: data, style: style, side: side, baseStyle: base, tokens: Tokens.light, script: script, showDegrees: true);
            final floor = ChartLayout.minFont * (script == ChartScript.devanagari ? 1.08 : 1);
            for (final c in l.cells) {
              for (final (tp, _) in c.texts) {
                tp.text!.visitChildren((s) {
                  final size = s.style?.fontSize;
                  if (size == null) return true;
                  expect(size, greaterThanOrEqualTo(ChartLayout.crowdedDegreeFont - 1e-9)); // crowded degrees go to 9 px
                  final abbr = (s.style!.fontWeight?.value ?? 400) >= 600 && (s as TextSpan).text != null &&
                      !s.text!.startsWith(' ');
                  if (abbr) expect(size, greaterThanOrEqualTo(floor - 1e-9), reason: '${s.text} in house ${c.house}');
                  return true;
                });
              }
              // every body is drawn or listed by the chip, and drawn ones stay inside their cell
              final here = [
                if (c.isLagna) 'As',
                for (final b in data.bodies)
                  if (style == ChartStyle.north ? data.houseOf(b) == c.house : b.sign == c.sign) b.abbr,
              ];
              expect({for (final r in c.bodyRects) r.$2.abbr, for (final h in c.hidden) h.$1.abbr}, here.toSet());
              expect(c.hidden.isEmpty, c.moreRect == null || c.undegreed.isNotEmpty);
              for (final (r, b, _) in c.bodyRects) {
                expect(c.bounds.inflate(1).contains(r.topLeft) && c.bounds.inflate(1).contains(r.bottomRight), isTrue,
                    reason: '${b.abbr} $r outside ${c.bounds}');
              }
            }
          });
        }
      }
    }
  }

  test('1947 at 300 px North: Cancer keeps all five planets, none hidden', () {
    final l = ChartLayout.compute(
        data: india, style: ChartStyle.north, side: 300, baseStyle: base, tokens: Tokens.light, showDegrees: true);
    final cancer = l.cells.singleWhere((c) => c.house == 3);
    expect(cancer.bodyRects.length, 5);
    expect(cancer.hidden, isEmpty);
  });

  // the review chart on a phone: four planets in house 12 keep their degrees (South), or show "°" for them (North at
  // 340 px); none hidden, the flags apart ("व अ", not "वअ")
  test('crowded house on a phone: degrees kept or a "°" chip, never dropped silently', () {
    const review = ChartData(ascendantSign: 4, ascendantDegree: 5.17, bodies: [
      ChartBody(abbr: 'Su', sign: 3, degree: 28.5),
      ChartBody(abbr: 'Mo', sign: 3, degree: 10.86, states: {BodyState.ownSign}),
      ChartBody(abbr: 'Ma', sign: 3, degree: 19.77, states: {BodyState.combust, BodyState.debilitated}),
      ChartBody(abbr: 'Me', sign: 3, degree: 21.53, states: {BodyState.retrograde, BodyState.combust}),
      ChartBody(abbr: 'Sa', sign: 6, degree: 29.1, states: {BodyState.exalted}),
      ChartBody(abbr: 'Ke', sign: 6, degree: 19.52, states: {BodyState.retrograde}),
    ]);
    for (final style in [ChartStyle.north, ChartStyle.south]) {
      for (final side in [340.0, 420.0]) {
        final l = ChartLayout.compute(data: review, style: style, side: side, baseStyle: base, tokens: Tokens.light,
            script: ChartScript.devanagari, showDegrees: true);
        final cancer = l.cells.singleWhere((c) => c.sign == 3), libra = l.cells.singleWhere((c) => c.sign == 6);
        final text = cancer.texts.map((x) => x.$1.text!.toPlainText()).join(' ').replaceAll('\u2060', '');
        expect(cancer.hidden, isEmpty, reason: '${style.name} $side');
        expect(cancer.bodyRects.length, 4);
        expect(text, contains('बु'));
        expect(text, isNot(contains('वअ')));
        if (cancer.undegreed.isEmpty) {
          expect(RegExp('°').allMatches(text).length, 4, reason: '${style.name} $side: $text');
        } else {
          expect(cancer.moreRect, isNotNull);
        }
        expect(libra.undegreed, isEmpty, reason: 'two planets keep their degrees');
        expect(libra.texts.map((x) => x.$1.text!.toPlainText()).join().replaceAll('\u2060', ''), contains('29°06′'));
      }
    }
    // South at 340 has room for all four with their degrees
    final south = ChartLayout.compute(data: review, style: ChartStyle.south, side: 340, baseStyle: base,
        tokens: Tokens.light, showDegrees: true);
    expect(south.cells.singleWhere((c) => c.sign == 3).undegreed, isEmpty);
  });

  testWidgets('"+N" lists the hidden bodies on tap', (t) async {
    t.view.physicalSize = const Size.square(230);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(const KundliChart(data: crowded, showDegrees: true), size: 230));
    final tip = find.byType(Tooltip);
    expect(tip, findsOneWidget);
    await t.tap(tip);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Gk'), findsOneWidget);
  });

  // a 140 px varga thumbnail never draws a label past its own square
  for (final style in ChartStyle.values) {
    test('100-160 px ${style.name}: every label inside the square', () {
      for (final (data, side) in [for (final d in [india, crowded]) for (final s in [100.0, 124.0, 140.0, 160.0]) (d, s)]) {
        final l = ChartLayout.compute(data: data, style: style, side: side, baseStyle: base, tokens: Tokens.light);
        final square = Rect.fromLTWH(0, 0, side, side).deflate(2);
        for (final c in l.cells) {
          for (final (tp, at) in c.texts) {
            final r = at & tp.size;
            expect(square.inflate(.01).contains(r.topLeft) && square.inflate(.01).contains(r.bottomRight), isTrue,
                reason: '$side house ${c.house}: $r');
          }
        }
      }
    });
  }

  // one abbreviation size per chart (12 px at least, crowded houses may go to the floor); transits the same
  test('one label size per chart; transits at the natal size', () {
    const d = ChartData(ascendantSign: 0, bodies: [
      ChartBody(abbr: 'Su', sign: 3, degree: 4), ChartBody(abbr: 'Me', sign: 3, degree: 5),
      ChartBody(abbr: 'Ju', sign: 3, degree: 6), ChartBody(abbr: 'Ke', sign: 3, degree: 7),
      ChartBody(abbr: 'Sa', sign: 8, degree: 1),
    ], overlay: [ChartBody(abbr: 'Ve', sign: 0, degree: 7)]);
    final l = ChartLayout.compute(data: d, style: ChartStyle.north, side: 420, baseStyle: base, tokens: Tokens.light,
        showDegrees: true);
    final sizes = <double>{};
    for (final c in l.cells) {
      for (final (tp, _) in c.texts) {
        tp.text!.visitChildren((s) {
          final t = (s as TextSpan).text;
          if (t != null && RegExp(r'^t?[A-Z][a-z]$').hasMatch(t)) sizes.add(s.style!.fontSize!);
          return true;
        });
      }
    }
    expect(sizes.length, 1, reason: '$sizes');
    expect(sizes.single, greaterThanOrEqualTo(12));
  });
}
