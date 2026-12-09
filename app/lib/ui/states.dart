import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'errors.dart';

/// Nothing to show yet (no chart open, no rows match): a muted line, optionally a next step.
class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.action});
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: context.tokens.muted)),
        if (action != null) Padding(padding: const EdgeInsets.only(top: Space.l), child: action),
      ]),
    );
    // in a short pane (landscape phone, large text) it scrolls rather than overflow
    return Center(
        child: LayoutBuilder(builder: (_, c) => c.maxHeight.isFinite ? SingleChildScrollView(child: body) : body));
  }
}

/// A computation is running: a thin bar along the top of the space it will fill. Put it over the previous result
/// (Stack) rather than blanking the panel.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: LinearProgressIndicator(semanticsLabel: L.of(context).uiComputing),
      );
}

/// The engine refused (an option it lacks, a date out of range): say so in words, never show a substitute; the
/// engine's own text is behind Details.
class ErrorState extends StatelessWidget {
  const ErrorState(this.error, {super.key});
  final Object error;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Space.m),
        child: ErrorDetails(error),
      );
}

/// A one-line note above results: assumptions ("Uses Lahiri, fixed for this view"), warnings, errors.
/// The icon and the words carry the meaning; the tone colours the left rule and background.
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.tone = Tone.warn});
  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final icon = switch (tone) {
      Tone.bad => Icons.error_outline,
      Tone.warn => Icons.warning_amber_outlined,
      Tone.good => Icons.check_circle_outline,
      _ => Icons.info_outline,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      decoration: BoxDecoration(color: t.bg(tone), border: Border(left: BorderSide(color: t.fg(tone), width: 3))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1, right: Space.m), child: Icon(icon, size: 16, color: t.fg(tone))),
        Expanded(child: SelectableText(text, style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}
