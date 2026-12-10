import 'package:app/charts/kundli_chart.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/theme/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_charts.dart';

void main() {

  Future<List<ChartHit>> pump(WidgetTester tester, ChartStyle style, {double size = 400}) async {
    final hits = <ChartHit>[];
    tester.view.physicalSize = Size.square(size);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(KundliChart(data: natal, style: style, showDegrees: true, onTap: hits.add), size: size));
    return hits;
  }

  Offset at(WidgetTester tester, Offset unit) {
    final r = tester.getRect(find.byType(KundliChart));
    return r.topLeft + unit * r.width;
  }

  testWidgets('North: tapping an empty house reports house and sign', (tester) async {
    final hits = await pump(tester, ChartStyle.north);
    await tester.tapAt(at(tester, const Offset(.25, .62))); // house 4, just below the label area
    expect(hits.single.house, 4);
    expect(hits.single.sign, 5); // Virgo, from a Gemini lagna
    expect(hits.single.body, isNull);
  });

  testWidgets('tapping a body label reports the body', (tester) async {
    for (final style in ChartStyle.values) {
      final hits = await pump(tester, style);
      final finder = find.byType(KundliChart);
      final layout = ChartLayout.compute(
        data: natal,
        style: style,
        side: tester.getSize(finder).width,
        baseStyle: Theme.of(tester.element(finder)).textTheme.bodyMedium!,
        tokens: Tokens.light,
        showDegrees: true,
      );
      final cell = layout.cells.singleWhere((c) => c.sign == 9); // Capricorn: Su, Me
      final (rect, body, _) = cell.bodyRects.firstWhere((e) => e.$2.abbr == 'Me');
      expect(body.abbr, 'Me');
      await tester.tapAt(tester.getTopLeft(finder) + rect.center);
      expect(hits.last.body?.abbr, 'Me', reason: style.name);
      expect(hits.last.house, 8);
    }
  });

  testWidgets('Semantics label per house', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, ChartStyle.north);
    expect(
      find.bySemanticsLabel('House 1, Gemini, Ascendant 4°30′, Rahu 11°16′ retrograde'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'^House 8, Capricorn, Sun 16°18′, Mercury 1°54′ combust$')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Hindi UI: the chart and its houses are spoken in Hindi', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size.square(400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('hi'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: const Material(child: KundliChart(data: natal, showDegrees: true)),
    ));
    await tester.pumpAndSettle(); // the Hindi strings load
    expect(find.bySemanticsLabel(RegExp('^उत्तर भारतीय कुंडली, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^भाव 1, मिथुन, लग्न 4°30′, राहु 11°16′ वक्री$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Ascendant|North')), findsNothing);
    handle.dispose();
  });

  testWidgets('Tab walks houses 1..12 in order; Enter activates', (tester) async {
    for (final style in ChartStyle.values) {
      final hits = await pump(tester, style);
      for (var h = 1; h <= 12; h++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(hits.last.house, h, reason: '${style.name} tab $h');
      }
    }
  });
}
