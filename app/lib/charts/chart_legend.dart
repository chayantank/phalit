/// The two small texts around a chart: the marker legend for the panel title bar and the settings
/// caption under the chart.
library;

import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import 'chart_data.dart';

/// "℞ retro · c combust · ↑ exalt": only the markers present in [data] (bodies and overlay), 11 px muted, for the
/// right side of the chart panel's title bar. Hover a marker for its full word. Empty when nothing is marked.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.data, this.script, this.markerStyle = MarkerStyle.glyphs});
  final ChartData data;

  /// Null follows the UI language, as [KundliChart] does.
  final ChartScript? script;
  final MarkerStyle markerStyle;

  @override
  Widget build(BuildContext context) {
    final sc = script ??
        (Localizations.maybeLocaleOf(context)?.languageCode == 'hi' ? ChartScript.devanagari : ChartScript.latin);
    final present = {for (final b in [...data.bodies, ...data.overlay]) ...b.states};
    final style = Theme.of(context).textTheme.labelSmall;
    final transit = context.tokens.transit;
    final items = [
      // transits: their names underlined in the transit colour, as drawn
      if (data.overlay.isNotEmpty)
        Text(
          sc == ChartScript.devanagari ? 'गोचर' : 'transit',
          style: style?.copyWith(color: transit, decoration: TextDecoration.underline, decorationColor: transit),
          maxLines: 1,
        ),
      for (final s in BodyState.values)
        if (present.contains(s))
          Tooltip(
            message: markerName(s, sc),
            child: Text('${marker(s, sc, markerStyle)} ${markerWord(s, sc)}', style: style, maxLines: 1),
          ),
    ];
    return Wrap(
      spacing: Space.xs,
      children: [
        for (final (i, w) in items.indexed) ...[if (i > 0) Text('·', style: style), w],
      ],
    );
  }
}

/// One clickable part of a [ChartCaption]: its text and what a click opens (null: not clickable).
typedef CaptionPart = (String text, VoidCallback? onTap);

/// The settings caption under a chart: `Li 29°42′ · Lahiri 23°43′ · Mean ☊ · Whole sign · North`, 11 px muted,
/// centred, each part clickable (dotted underline). The parts' texts come from the caller (format.dart, Terms).
class ChartCaption extends StatelessWidget {
  const ChartCaption(this.parts, {super.key});
  final List<CaptionPart> parts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(context).textTheme.labelSmall;
    final link = style?.copyWith(
        decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: t.lineStrong);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Space.s,
      children: [
        for (final (i, (text, onTap)) in parts.indexed) ...[
          if (i > 0) Text('·', style: style),
          onTap == null
              ? Text(text, style: style)
              : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(Radii.control), child: Text(text, style: link)),
        ],
      ],
    );
  }
}
