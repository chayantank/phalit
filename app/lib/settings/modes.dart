/// The two modes, सामान्य (basic) and ज्योतिषी (pro): the one list of what सामान्य hides. Every screen asks [AppSettings.shows]; nothing is deleted, and switching back to ज्योतिषी restores everything.
library;

import 'package:material_ui/material_ui.dart';

import '../data/db.dart' show ChartDb;
import '../l10n/app_localizations.dart';
import '../shell/layout.dart' show PaneCol, Preset, ViewId, defaultLayout;
import '../ui/ui.dart';
import 'app_settings.dart';

enum AppMode { basic, pro }

/// The mode as chosen in [db]; null = never chosen (read as ज्योतिषी).
AppMode? modeChoiceIn(ChartDb db) => AppMode.values.where((v) => v.name == db.setting('mode')).firstOrNull;

/// For code that holds only the database (a pane): unset is ज्योतिषी.
AppMode modeIn(ChartDb db) => modeChoiceIn(db) ?? AppMode.pro;

/// What सामान्य hides that is not a view.
enum ProOnly {
  /// KP horary (with the KP views).
  horary,
  /// The natal + transit chart, the transit chip and the time bar's chart.
  transitChart,
  /// The time pill and the desktop time bar.
  timeCursor,
  /// The ayanamsa / node / houses chips and the calculation profiles.
  calculation,
  /// The phone's KP third tab and its first-run switch.
  kpTab,
  /// Vargas beyond D1 (no D9 in सामान्य v1).
  vargaPages,
  /// आपकी प्रैक्टिस: the letterhead, logo and signature.
  practice,
  /// The client's phone and e-mail, .jhd/CSV import: the client-management extras.
  clients,
  /// Desktop layouts: presets other than [basicPresets], editing panes.
  layouts,
  /// The home rows' running dasha.
  homeDasha,
}

/// The views सामान्य hides. It keeps the chart (D1), the running dasha in words, matching and the panchang.
/// P2 adds `ViewId.explain` (कुंडली समझें), shown in both modes, so it is not listed here.
const basicHiddenViews = {
  ViewId.positions, ViewId.dasha, ViewId.transit, ViewId.facts, ViewId.vargas, ViewId.strength, ViewId.ashtakavarga,
  ViewId.kp, ViewId.jaimini, ViewId.yogas, ViewId.varga, ViewId.transitPositions, ViewId.compare, ViewId.transitChart,
};

/// The desktop layouts सामान्य keeps (Classic is where a single view opens, its tabs filtered).
const basicPresets = {Preset.natal, Preset.match, Preset.classic};

/// [x] (a [ViewId], [ProOnly] or [Preset]) is shown in [mode].
bool modeShows(AppMode mode, Object x) =>
    mode == AppMode.pro ||
    switch (x) {
      ViewId v => !basicHiddenViews.contains(v),
      Preset p => basicPresets.contains(p),
      _ => false,
    };

/// सामान्य's desktop layouts (fixed): the birth chart over the running dasha beside कुंडली समझें (no wider than its
/// 760 px text column and padding: a wide screen gives the rest to the chart); the others as their defaults.
List<PaneCol> basicLayout(Preset p) => p == Preset.natal
    ? [PaneCol([ViewId.chart, ViewId.running], 45), PaneCol([ViewId.explain], 55, 0, 800)]
    : defaultLayout(p);

String modeName(L l, AppMode m) => m == AppMode.basic ? l.modeBasic : l.modePro;

/// Switch modes at once (no restart) and say so in a snackbar.
void switchMode(BuildContext context, AppSettings s, AppMode m) {
  s.mode = m;
  final l = L.of(context);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l.modeSwitched(modeName(l, m)))));
}

/// The ⋮ item that switches to the other mode: "ज्योतिषी मोड पर जाएँ".
(String, VoidCallback) modeMenuItem(BuildContext context, AppSettings s) {
  final other = s.basic ? AppMode.pro : AppMode.basic;
  return (L.of(context).modeSwitchTo(modeName(L.of(context), other)), () => switchMode(context, s, other));
}

/// Settings' first row: the mode as two segments, each with its one-line description below.
class ModeChoice extends StatelessWidget {
  const ModeChoice({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), tt = Theme.of(context).textTheme;
    final m = settings.mode;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<AppMode>(
          key: const ValueKey('modeChoice'),
          showSelectedIcon: false,
          segments: [
            for (final v in AppMode.values)
              ButtonSegment(value: v, label: Text(modeName(l, v), maxLines: 1, softWrap: false)),
          ],
          selected: {m},
          onSelectionChanged: (v) => switchMode(context, settings, v.first),
        ),
      ),
      const SizedBox(height: Space.s),
      Text(m == AppMode.basic ? l.modeBasicHelp : l.modeProHelp,
          style: tt.bodySmall!.copyWith(color: context.tokens.muted)),
    ]);
  }
}
