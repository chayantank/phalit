/// Shared bits of the Vargas, Strength, Ashtakavarga and Jaimini views: the chart input and small formatters.
library;

import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/ui.dart';
import '../time/time_common.dart' show en;

/// What every view needs from the host: the birth moment and place, and the settings that change results: the
/// chart's ayanamsa and node (the engine's shadbala chart in them). Houses are whole signs (see [fixedCaption]).
class ChartInput {
  const ChartInput({
    required this.jdUt,
    required this.lat,
    required this.lon,
    this.sunrise = 'crc',
    this.style = ChartStyle.north,
    this.ayanamsa = 'lahiri',
    this.trueNode = false,
  });
  final double jdUt, lat, lon;

  /// lahiri | raman | kp_new | kp_old.
  final String ayanamsa;
  final bool trueNode;

  /// crc | hindu | astronomical (time-based upagrahas, special lagnas).
  final String sunrise;
  final ChartStyle style;
}

const nineBodies = ['sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu'];

/// English chart abbreviation per engine id (charts switch to Devanagari themselves); shell/hosted.dart maps chart
/// hits back with it.
final abbr = {for (final id in ['lagna', ...nineBodies]) id: en.planetAbbr(id)};

String f1(double x) => x.toStringAsFixed(1);
String f2(double x) => x.toStringAsFixed(2);

/// These views count houses by whole sign whatever the profile's house system (their methods are defined on signs):
/// said once, small and muted.
Widget fixedCaption(BuildContext context) => Text(L.of(context).uxCWholeSignHouses,
    style: Theme.of(context).textTheme.labelSmall!.copyWith(color: context.tokens.muted));

/// Runs an engine call; shows its error instead of the view when it fails.
Widget guarded<T>(T Function() call, Widget Function(T) build) {
  final T v;
  try {
    v = call();
  } catch (e) {
    return ErrorState(e);
  }
  return build(v);
}
