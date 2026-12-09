import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';

/// A compact "Label value ▾" option for an options strip: opens a menu of [items]. [modified] marks an option
/// changed from the profile with a `*` (text, not colour). For on/off options use a FilterChip, for 2-4 short
/// choices a SegmentedButton: both are themed to the same height.
///
///   OptionChip(label: l.dashaYear, value: year, items: {'saura': 'Saura 365.2422', ...}, onChanged: setYear)
class OptionChip<T> extends StatelessWidget {
  const OptionChip({super.key, required this.label, required this.value, required this.items, required this.onChanged,
      this.modified = false});
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  final bool modified;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return PopupMenuButton<T>(
      tooltip: label,
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [for (final e in items.entries) PopupMenuItem(value: e.key, height: t.control, child: Text(e.value))],
      child: Container(
        constraints: BoxConstraints(minHeight: t.control),
        padding: const EdgeInsets.only(left: Space.m, right: Space.xs),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: t.lineStrong),
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('$label ', style: tt.bodySmall!.copyWith(color: t.muted)),
          Flexible(child: Text('${items[value] ?? value}${modified ? ' *' : ''}', style: tt.labelLarge, overflow: TextOverflow.ellipsis)),
          Icon(Icons.arrow_drop_down, color: t.muted),
        ]),
      ),
    );
  }
}

/// A short status word with a tinted background: "favourable", "R", "pass", "unverified". The text carries the
/// meaning; [tone] only reinforces it (A3).
class StatusTag extends StatelessWidget {
  const StatusTag(this.text, {super.key, this.tone = Tone.neutral});
  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s),
      decoration: BoxDecoration(color: t.bg(tone), borderRadius: BorderRadius.circular(Radii.control)),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: t.fg(tone), fontWeight: FontWeight.w600)),
    );
  }
}

/// Text in a tone's colour (e.g. a dignity or a tara verdict inside a table cell). The words must say it too.
class ToneText extends StatelessWidget {
  const ToneText(this.text, this.tone, {super.key, this.style});
  final String text;
  final Tone tone;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: (style ?? Theme.of(context).textTheme.bodySmall!).copyWith(color: context.tokens.fg(tone)));
}

/// A [SegmentedButton] of 2-4 short [options] that stands up (one segment per line) when its labels would not fit
/// the width side by side: large text, Hindi, a narrow phone.
///
///   Segments(value: theme, options: {AppTheme.light: l.themeLight, ...}, onChanged: (v) => s.theme = v)
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final style = Theme.of(context).textTheme.labelLarge!;
        final scaler = MediaQuery.textScalerOf(context);
        double width(String s) =>
            (TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr, textScaler: scaler)
                  ..layout())
                .width;
        // each segment: its label, the theme's padding (Space.m a side) and a border, with a little to spare
        final need = options.values.fold(0.0, (a, s) => a + width(s) + 2 * Space.l + 2);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<T>(
            direction: need <= c.maxWidth ? Axis.horizontal : Axis.vertical,
            segments: [for (final e in options.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {value},
            showSelectedIcon: false,
            onSelectionChanged: (v) => onChanged(v.first),
          ),
        );
      });
}

/// The running period's mark: the 11 px 600-weight accent word "now".
class NowMark extends StatelessWidget {
  const NowMark({super.key});

  @override
  Widget build(BuildContext context) => Text(L.of(context).now.toLowerCase(),
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.tokens.accent));
}
