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
class ChartHeader extends StatelessWidget {
  const ChartHeader(this.f, {super.key, this.onSettings, this.onNatal, this.onTransit});
  final Focused f;
  final VoidCallback? onSettings, onNatal, onTransit;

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
    final when = transit
        ? '${l.uxvTransitShown} · ${zoned(atHome(f.cursor))}'
        : '${now ? '${l.now} ' : ''}${birthText(f.rec)}';
    final dasha = RunningDashaLine.text(context, f);
    final o = f.profile.options;
    final base = profileById(f.profile.id).options;
    final changed = const ['ayanamsa', 'node', 'houses', 'year'].any((k) => base[k] != o[k]);
    final aya = optionLabel(l, o['ayanamsa']!);
    final settings = [for (final k in const ['ayanamsa', 'node', 'houses']) optionLabel(l, o[k]!)].join(' · ');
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
                child: Text(
                  '$when · $place',
                  key: const ValueKey('headerWhen'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (onSettings != null)
                Semantics(
                  button: true,
                  label: '${l.settingsLine}: $settings',
                  excludeSemantics: true,
                  child: Tooltip(
                    message: settings,
                    child: ActionChip(
                      key: const ValueKey('settingsChip'),
                      avatar: Icon(Icons.tune, size: 16, color: tok.muted),
                      label: Text('${changed ? '● ' : ''}${aya[0].toUpperCase()}${aya.substring(1)} ▾'),
                      labelStyle: tt.labelMedium!.copyWith(color: changed ? tok.fg(Tone.warn) : tok.text),
                      onPressed: onSettings,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (v != null) TextSpan(text: '${t.planet('lagna')} ${signDms(t, v.asc.lon, seconds: false)}'),
                        if (moon != null)
                          TextSpan(
                            text: ' · ${t.planet('moon')} ${t.sign(moon.sign)} (${t.nakshatra(moon.nakshatra)} ${moon.pada})',
                          ),
                        if (dasha.isNotEmpty)
                          TextSpan(
                            text: ' · $dasha',
                            style: TextStyle(color: tok.accent, fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                    key: const ValueKey('headerFacts'),
                    style: tt.bodySmall,
                  ),
                ),
              ),
              if (!now && onTransit != null) ...[
                const SizedBox(width: Space.s),
                FilterChip(
                  key: const ValueKey('transitChip'),
                  avatar: transit ? null : const Icon(Icons.public, size: 16),
                  label: Text(l.uxvTransitNow),
                  selected: transit,
                  onSelected: (on) => (on ? onTransit : onNatal)?.call(),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
