import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart';

/// Chart labels in the order of planetKeys (format.dart); the chart turns them into Devanagari in the Hindi UI.
const latinAbbr = ['As', 'Su', 'Mo', 'Ma', 'Me', 'Ju', 'Ve', 'Sa', 'Ra', 'Ke'];

/// The one place a chart drawing enters the shell. [lons] holds the sidereal longitude of each key of
/// planetKeys (format.dart) (lagna first) for D1; for a varga pass its [signs] too (degrees are then not shown).
/// [retro]: retrograde flags in the same order; [marks], when given, all markers per body (replaces [retro]). [overlay]: a second chart's longitudes (sun first), drawn as the
/// outer ring in this chart's houses (bi-wheel). [hover]: the shared hovered planet; [tooltip] its hover text by
/// planet id; [aspects]: draw its drishti lines. A bhava chart: [bhavas] (1-12 per body, lagna first) and the sign of each
/// bhava's madhya, house 1 first ([madhyaSigns]); North numbers its houses with those signs, South and East draw a body
/// in the box of its bhava's madhya sign.
Widget buildChart(
  BuildContext context, {
  required String title,
  required List<double> lons,
  List<int>? signs,
  required List<bool> retro,
  ChartStyle style = ChartStyle.north,
  ValueChanged<ChartHit>? onTap,
  int? selectedHouse,
  List<double>? overlay,
  List<Set<BodyState>>? marks,
  ValueNotifier<String?>? hover,
  String? Function(String id)? tooltip,
  bool aspects = false,
  List<int>? bhavas,
  List<int>? madhyaSigns,
  bool degrees = true,
}) {
  final s = bhavas != null ? [for (final b in bhavas) madhyaSigns![b - 1]] : signs ?? [for (final l in lons) l ~/ 30 % 12];
  final deg = signs == null && degrees;
  return AspectRatio(
    aspectRatio: 1,
    child: KundliChart(
      data: ChartData(
        ascendantSign: s[0],
        ascendantDegree: deg ? lons[0] % 30 : null,
        title: title,
        cuspSigns: madhyaSigns,
        bodies: [
          for (var i = 1; i < s.length; i++)
            ChartBody(
              abbr: latinAbbr[i],
              sign: s[i],
              house: bhavas?[i],
              degree: deg ? lons[i] % 30 : null,
              // nodes are always retrograde in the mean-node model; marking them would be noise
              states: marks?[i] ?? (retro[i] && i < 8 ? const {BodyState.retrograde} : const {}),
            ),
        ],
        overlay: [
          for (final (i, l) in (overlay ?? const <double>[]).indexed)
            ChartBody(abbr: latinAbbr[i + 1], sign: l ~/ 30 % 12, degree: deg ? l % 30 : null),
        ],
      ),
      style: style,
      onTap: onTap,
      showDegrees: deg,
      selectedHouse: selectedHouse,
      hover: hover,
      tooltip: tooltip == null ? null : (b) => tooltip(planetIds[b.abbr]!),
      aspects: aspects,
    ),
  );
}
