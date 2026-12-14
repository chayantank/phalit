/// The phone chart page's one compact header, so the chart, the planet strip and the dasha card get the height.
library;

import 'package:material_ui/material_ui.dart';

import '../data/db.dart' show placeTextOf;
import '../l10n/app_localizations.dart';
import '../settings/profiles.dart' show optionLabel, profileById;
import '../ui/ui.dart';
import 'panels.dart';

/// Two lines: when and where, with the settings chip ("⚙ Lahiri ▾", ● when changed for this chart) at the right;
/// then the lagna, the Moon and the running dasha, with the "Transit now" chip (checked while the transit chart is
/// shown, on a tinted header). [onSettings] opens the settings sheet; [onNatal] / [onTransit] switch the chart.
///
/// Large text degrades instead of cutting: the chips shrink to their icons, then each line drops its least needed
/// part (the zone; the Moon's nakshatra, then the lagna's degrees: both are on the planet strip below), and what
/// still does not fit wraps whole parts to a second line. No part (a place, a dasha chain) is ever split.
class ChartHeader extends StatelessWidget {
  const ChartHeader(this.f, {super.key, this.onSettings, this.onNatal, this.onTransit, this.plain = false});
  final Focused f;
  final VoidCallback? onSettings, onNatal, onTransit;

  /// सामान्य: the lagna's sign without its degrees.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final v = f.view;
    final transit = f.chart.parent != null;
    final natal = f.chart.parent ?? f.chart;
    final now = natal.rec.kind == 'now';
    final moon = v?.planets.where((p) => p.name == 'moon').firstOrNull;
    final place = placeTextOf(t, f.rec).split(',').first; // the city: the state would push the line to two
    // when and where as parts: "Transit view", the moment, the place
    List<(String, TextStyle?)> when({bool zone = true, bool label = true}) {
      final s = transit ? zoned(atHome(f.cursor)) : '${now ? '${l.now} ' : ''}${birthText(f.rec)}';
      return [
        if (transit && label) (l.uxvTransitShown, null),
        (zone ? s : s.substring(0, s.lastIndexOf(' ')), null), // the zone is the last word
        (place, null),
      ];
    }

    final dasha = RunningDashaLine.text(context, f);
    String lagna({bool deg = true}) =>
        '${t.planet('lagna')} ${deg ? signDms(t, v!.asc.lon, seconds: false) : t.sign(v!.asc.sign)}';
    String moonText({bool nak = true}) =>
        '${t.planet('moon')} ${t.sign(moon!.sign)}${nak ? ' (${t.nakshatra(moon.nakshatra)} ${moon.pada})' : ''}';
    // large text: the chips shrink to their icons, so the text keeps the width
    final compact = MediaQuery.textScalerOf(context).scale(10) / 10 > 1.1;
    final o = f.profile.options;
    final base = profileById(f.profile.id).options;
    final changed = const ['ayanamsa', 'node', 'houses', 'year'].any((k) => base[k] != o[k]);
    final aya = optionLabel(l, o['ayanamsa']!);
    final settings = [for (final k in const ['ayanamsa', 'node', 'houses']) optionLabel(l, o[k]!)].join(' · ');
    final whenStyle = tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600);
    final dashaStyle = tt.bodySmall!.copyWith(color: tok.accent, fontWeight: FontWeight.w600);
    List<(String, TextStyle?)> facts({bool nak = true, bool deg = true}) => [
      if (v != null) (lagna(deg: deg && !plain), null),
      if (moon != null) (moonText(nak: nak), null),
      if (dasha.isNotEmpty) (dasha, dashaStyle),
    ];
    Widget? settingsChip;
    if (onSettings != null) {
      settingsChip = Semantics(
        button: true,
        label: '${l.settingsLine}: $settings',
        excludeSemantics: true,
        child: Tooltip(
          message: settings,
          child: compact
              ? IconButton(
                  key: const ValueKey('settingsChip'),
                  icon: Badge(isLabelVisible: changed, backgroundColor: tok.fg(Tone.warn), child: const Icon(Icons.tune)),
                  onPressed: onSettings,
                )
              : ActionChip(
                  key: const ValueKey('settingsChip'),
                  avatar: Icon(Icons.tune, size: 16, color: tok.muted),
                  label: Text('${changed ? '● ' : ''}${aya[0].toUpperCase()}${aya.substring(1)} ▾'),
                  labelStyle: tt.labelMedium!.copyWith(color: changed ? tok.fg(Tone.warn) : tok.text),
                  onPressed: onSettings,
                ),
        ),
      );
    }
    final transitChip = now || onTransit == null
        ? null
        : compact
        ? IconButton.filledTonal(
            key: const ValueKey('transitChip'),
            isSelected: transit,
            tooltip: l.uxvTransitNow,
            icon: const Icon(Icons.public),
            onPressed: () => (transit ? onNatal : onTransit)?.call(),
          )
        : FilterChip(
            key: const ValueKey('transitChip'),
            avatar: transit ? null : const Icon(Icons.public, size: 16),
            label: Text(l.uxvTransitNow),
            selected: transit,
            onSelected: (on) => (on ? onTransit : onNatal)?.call(),
          );
    return Container(
      key: const ValueKey('chartHeader'),
      color: transit ? tok.accent.withValues(alpha: .12) : tok.panel,
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.s, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Fit(
                  key: const ValueKey('headerWhen'),
                  style: whenStyle,
                  tries: [
                    when(),
                    when(zone: false),
                    // the transit view without its label: the tint and the checked toggle still say it
                    if (transit && compact) when(zone: false, label: false),
                  ],
                ),
              ),
              ?settingsChip,
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: _Fit(
                    key: const ValueKey('headerFacts'),
                    style: tt.bodySmall!,
                    tries: [facts(), facts(nak: false), facts(nak: false, deg: false)],
                  ),
                ),
              ),
              if (transitChip != null) ...[const SizedBox(width: Space.s), transitChip],
            ],
          ),
        ],
      ),
    );
  }
}

/// The first of [tries] whose parts fit one line, else the first that fits two, else the last; its parts wrap whole,
/// each unbreakable (a dasha chain never splits at its dashes, a place never mid-word).
class _Fit extends StatelessWidget {
  const _Fit({super.key, required this.style, required this.tries});
  final TextStyle style;
  final List<List<(String, TextStyle?)>> tries;

  /// A part as drawn: the separator ends a line rather than starting the next.
  static String _part(List<(String, TextStyle?)> parts, int i) => i == parts.length - 1 ? parts[i].$1 : '${parts[i].$1} · ';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final dir = Directionality.of(context);
      final base = DefaultTextStyle.of(context).style.merge(style);
      // the lines the parts take when wrapped whole into the width
      int lines(List<(String, TextStyle?)> parts) {
        var n = 1;
        var x = 0.0;
        for (var i = 0; i < parts.length; i++) {
          final p = TextPainter(
            text: TextSpan(text: _part(parts, i), style: base.merge(parts[i].$2)),
            textScaler: scaler,
            textDirection: dir,
            maxLines: 1,
          )..layout();
          final w = p.width;
          p.dispose();
          if (x > 0 && x + w > box.maxWidth) {
            n++;
            x = 0;
          }
          x += w;
        }
        return n;
      }

      final counts = [for (final t in tries) lines(t)];
      var pick = counts.indexWhere((n) => n == 1);
      if (pick < 0) pick = counts.indexWhere((n) => n <= 2);
      final parts = tries[pick < 0 ? tries.length - 1 : pick];
      return Wrap(
        children: [
          for (var i = 0; i < parts.length; i++)
            Text(
              _part(parts, i),
              style: style.merge(parts[i].$2),
              softWrap: false,
              overflow: TextOverflow.fade, // only a part wider than the whole line (never at the shipped sizes)
            ),
        ],
      );
    },
  );
}
