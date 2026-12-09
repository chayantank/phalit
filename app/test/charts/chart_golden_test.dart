// Goldens are rendered on macOS; regenerate with `flutter test --update-goldens test/charts`.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_charts.dart';

void main() {
  Future<void> golden(WidgetTester tester, String name, Widget chart,
      {Brightness brightness = Brightness.light, double size = 360}) async {
    tester.view.physicalSize = Size.square(size);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(chart, brightness: brightness, size: size));
    await expectLater(find.byType(KundliChart), matchesGoldenFile('goldens/$name.png'));
  }

  for (final style in ChartStyle.values) {
    final s = style.name;
    testWidgets('$s light', (t) => golden(t, '${s}_light', KundliChart(data: natal, style: style, showDegrees: true)));
    testWidgets('$s dark', (t) => golden(t, '${s}_dark', KundliChart(data: natal, style: style, showDegrees: true),
        brightness: Brightness.dark));
    testWidgets('$s crowded phone', (t) => golden(t, '${s}_crowded_300',
        KundliChart(data: crowded, style: style, showDegrees: true), size: 300));
    testWidgets('$s devanagari', (t) => golden(t, '${s}_devanagari',
        KundliChart(data: natal, style: style, script: ChartScript.devanagari, showDegrees: true)));
    testWidgets('$s transit overlay', (t) => golden(t, '${s}_transit', KundliChart(data: withTransits, style: style)));
  }

  // The spec §6 mockup (design_spec.html "chartspec"): the 520 px Lagna panel with the legend in the title bar
  // and the settings caption under the chart, in every theme and both scripts.
  for (final (name, b, hc) in [('light', Brightness.light, false), ('dark', Brightness.dark, false), ('contrast', Brightness.light, true)]) {
    for (final hi in [false, true]) {
      testWidgets('spec panel $name ${hi ? 'hi' : 'en'}', (t) async {
        t.view.physicalSize = const Size(560, 660);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(b, highContrast: hc, hindi: hi),
          locale: Locale(hi ? 'hi' : 'en'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('hi')],
          home: Builder(builder: (c) => Material(
            color: c.tokens.canvas,
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: PanelFrame(
                title: hi ? 'लग्न कुंडली (D1)' : 'Lagna (D1)',
                actions: const [ChartLegend(data: specChart)],
                child: Column(children: [
                  const AspectRatio(aspectRatio: 1, child: KundliChart(data: specChart, showDegrees: true)),
                  const SizedBox(height: Space.s),
                  ChartCaption([
                    (hi ? 'तुला 29°42′' : 'Li 29°42′', () {}), ('Lahiri 23°43′', () {}),
                    (hi ? 'माध्य ☊' : 'Mean ☊', () {}), (hi ? 'पूर्ण राशि' : 'Whole sign', () {}), ('North', null),
                  ]),
                ]),
              ),
            ),
          )),
        ));
        await expectLater(find.byType(PanelFrame), matchesGoldenFile('goldens/spec_panel_${name}_${hi ? 'hi' : 'en'}.png'));
      });
    }
  }

  testWidgets('legend lists only the markers present', (t) async {
    await t.pumpWidget(host(const ChartLegend(data: specChart)));
    expect(find.text('℞ retro'), findsOneWidget);
    expect(find.text('□ own'), findsOneWidget);
    expect(find.text('↓ debil'), findsNothing);
  });

  testWidgets('north desktop 800, text scale 1.5', (t) => golden(
        t,
        'north_800_textscale',
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: KundliChart(data: crowded, showDegrees: true),
        ),
        size: 800,
      ));
}
