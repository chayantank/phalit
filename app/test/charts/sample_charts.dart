// Fonts: test/flutter_test_config.dart loads the app's bundled fonts for every test.
import 'package:app/charts/kundli_chart.dart';
import 'package:app/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Gemini lagna; Rahu retrograde in house 1.
const natal = ChartData(
  ascendantSign: 2,
  ascendantDegree: 4.5,
  title: 'D1 Rasi',
  bodies: [
    ChartBody(abbr: 'Ra', sign: 2, degree: 11.27, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Su', sign: 9, degree: 16.3),
    ChartBody(abbr: 'Me', sign: 9, degree: 1.9, states: {BodyState.combust}),
    ChartBody(abbr: 'Mo', sign: 1, degree: 3.2, states: {BodyState.exalted}),
    ChartBody(abbr: 'Ju', sign: 0, degree: 25.05, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Ve', sign: 10, degree: 8.8),
    ChartBody(abbr: 'Ma', sign: 3, degree: 27.4, states: {BodyState.debilitated, BodyState.vargottama}),
    ChartBody(abbr: 'Sa', sign: 10, degree: 22.6, states: {BodyState.ownSign}),
    ChartBody(abbr: 'Ke', sign: 8, degree: 11.27, states: {BodyState.retrograde}),
  ],
);

/// Seven bodies in Capricorn (house 8 from a Gemini lagna: an edge triangle in North).
const crowded = ChartData(
  ascendantSign: 2,
  ascendantDegree: 4.5,
  title: 'D9 Navamsa',
  bodies: [
    ChartBody(abbr: 'Su', sign: 9, degree: 16.3),
    ChartBody(abbr: 'Me', sign: 9, degree: 1.9, states: {BodyState.combust, BodyState.retrograde}),
    ChartBody(abbr: 'Ve', sign: 9, degree: 8.8),
    ChartBody(abbr: 'Ma', sign: 9, degree: 27.4, states: {BodyState.exalted}),
    ChartBody(abbr: 'Sa', sign: 9, degree: 22.6, states: {BodyState.ownSign, BodyState.vargottama}),
    ChartBody(abbr: 'Ke', sign: 9, degree: 11.27, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Gk', sign: 9, degree: 5.0),
    ChartBody(abbr: 'Ra', sign: 3, degree: 11.27, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Mo', sign: 1, degree: 3.2),
    ChartBody(abbr: 'Ju', sign: 1, degree: 25.05),
  ],
);

final withTransits = ChartData(
  ascendantSign: natal.ascendantSign,
  ascendantDegree: natal.ascendantDegree,
  title: 'Transit 7 Dec 2026',
  bodies: natal.bodies,
  overlay: const [
    ChartBody(abbr: 'Sa', sign: 11, degree: 3.04, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Ju', sign: 3, degree: 2.5),
    ChartBody(abbr: 'Ra', sign: 10, degree: 22.1, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Ke', sign: 4, degree: 22.1, states: {BodyState.retrograde}),
    ChartBody(abbr: 'Mo', sign: 9, degree: 14.0),
  ],
);

/// The design spec's §6 sample (its test native, "Asha Verma"): Libra lagna, four bodies in Cancer, two transits.
const specChart = ChartData(
  ascendantSign: 6,
  ascendantDegree: 29.7153,
  title: 'D1 Rasi',
  bodies: [
    ChartBody(abbr: 'Su', sign: 3, degree: 4.6281),
    ChartBody(abbr: 'Mo', sign: 2, degree: 24.675),
    ChartBody(abbr: 'Ma', sign: 0, degree: 12.1106, states: {BodyState.ownSign}),
    ChartBody(abbr: 'Me', sign: 3, degree: 23.5497),
    ChartBody(abbr: 'Ju', sign: 3, degree: 0.1386, states: {BodyState.exalted, BodyState.combust, BodyState.vargottama}),
    ChartBody(abbr: 'Ve', sign: 2, degree: 7.7447),
    ChartBody(abbr: 'Sa', sign: 8, degree: 27.8006, states: {BodyState.retrograde, BodyState.vargottama}),
    ChartBody(abbr: 'Ra', sign: 9, degree: 14.0692),
    ChartBody(abbr: 'Ke', sign: 3, degree: 14.0692),
  ],
  overlay: [ChartBody(abbr: 'Sa', sign: 11, degree: 13.7), ChartBody(abbr: 'Ju', sign: 4, degree: 2.74)],
);

/// The app's own theme (desktop density), so view tests and goldens look like the app.
ThemeData testTheme(Brightness b) => buildTheme(b);

Widget host(Widget chart, {Brightness brightness = Brightness.light, double size = 360}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: testTheme(brightness),
      home: Builder(
        builder: (context) => ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: Center(child: SizedBox.square(dimension: size, child: chart)),
        ),
      ),
    );
