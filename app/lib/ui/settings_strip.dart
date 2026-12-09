import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';

/// One calculation setting shown on a chart: label, value, what a click does, and its key.
class StripItem {
  const StripItem(this.label, this.value, {this.onTap, this.modified = false, this.shortcut, this.anchor});
  final String label, value;
  final VoidCallback? onTap;

  /// Changed from the profile for this chart: shown as a dot before the value (a shape, not only a colour).
  final bool modified;

  /// Key label for the tooltip, e.g. "⇧⌘A"; empty on touch devices.
  final String? shortcut;

  /// Put on the chip, so a key can open its picker right under it.
  final GlobalKey? anchor;
}

/// Decision 6 and spec §4.0: the settings that change results as value chips in the chart header (phone: a strip
/// that scrolls sideways). Each chip shows its value, opens a picker on click, and carries a dot when changed for
/// this chart.
///
///   SettingsStrip([
///     StripItem(l.ayanamsa, 'Lahiri 23°36′', onTap: pickAyanamsa, shortcut: '⇧⌘A'),
///     StripItem(l.node, 'Mean'), StripItem(l.houses, 'Whole sign', modified: true),
///   ])
class SettingsStrip extends StatelessWidget {
  const SettingsStrip(this.items, {super.key, this.scroll = false, this.lead});
  final List<StripItem> items;

  /// Shown first, in line with the chips (the header's running dasha).
  final Widget? lead;

  /// One line that scrolls sideways (phone) instead of wrapping.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    Widget chip(StripItem i) => Tooltip(
          message: [i.label, if (i.modified) L.of(context).frameChangedHere, if (i.shortcut?.isNotEmpty ?? false) i.shortcut!]
              .join('  ·  '),
          child: Material(
            key: i.anchor,
            color: t.panel,
            shape: RoundedRectangleBorder(
                side: BorderSide(color: t.lineStrong), borderRadius: BorderRadius.circular(Radii.control)),
            child: InkWell(
              onTap: i.onTap,
              borderRadius: BorderRadius.circular(Radii.control),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: t.touch ? 48 : 24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (i.modified)
                      Padding(
                        padding: const EdgeInsets.only(right: Space.s),
                        child: Text('●', style: tt.labelSmall!.copyWith(color: t.fg(Tone.warn))),
                      ),
                    Text.rich(TextSpan(children: [
                      TextSpan(text: '${i.label} ', style: tt.bodySmall!.copyWith(color: t.muted)),
                      TextSpan(text: i.value, style: tt.bodySmall!.copyWith(color: t.text, fontWeight: FontWeight.w600)),
                      if (i.onTap != null) TextSpan(text: ' ▾', style: tt.labelSmall),
                    ])),
                  ]),
                ),
              ),
            ),
          ),
        );
    return Semantics(
      container: true,
      label: L.of(context).settingsLine,
      child: scroll
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
              child: Row(children: [
                if (lead != null) Padding(padding: const EdgeInsets.only(right: Space.s), child: lead),
                for (final i in items) Padding(padding: const EdgeInsets.only(right: Space.s), child: chip(i)),
              ]),
            )
          : Wrap(spacing: Space.s, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center,
              children: [?lead, for (final i in items) chip(i)]),
    );
  }
}
