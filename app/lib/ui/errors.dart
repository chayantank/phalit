import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/error_log.dart';
import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'states.dart' show Notice;

// Raw exceptions never reach the user as the message: a sentence in the UI language,
// and the engine's or platform's text behind "Details" for support.

/// The sentence shown for a failed computation.
String friendlyError(L l, Object error) => l.uiErrorCompute;

/// [message] (default: the computation failed) with the raw [error] behind a Details toggle.
class ErrorDetails extends StatefulWidget {
  const ErrorDetails(this.error, {super.key, this.message});
  final Object error;
  final String? message;

  @override
  State<ErrorDetails> createState() => _ErrorDetailsState();
}

class _ErrorDetailsState extends State<ErrorDetails> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    ErrorLog.add(widget.error); // engine errors reach the user here
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Notice(widget.message ?? friendlyError(l, widget.error), tone: Tone.bad),
      Wrap(children: [
        TextButton.icon(
          onPressed: () => setState(() => _open = !_open),
          icon: Icon(_open ? Icons.expand_less : Icons.expand_more, size: 16),
          label: Text(l.uiDetails),
        ),
        if (_open) CopyButton('${widget.error}'),
      ]),
      if (_open)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          child: SelectableText('${widget.error}', style: Theme.of(context).textTheme.labelSmall),
        ),
    ]);
  }
}

/// "Copy details": puts [text] on the clipboard and says so.
class CopyButton extends StatelessWidget {
  const CopyButton(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return TextButton.icon(
      onPressed: () async {
        final m = ScaffoldMessenger.maybeOf(context);
        await Clipboard.setData(ClipboardData(text: text));
        m?.showSnackBar(SnackBar(content: Text(l.dataCopied)));
      },
      icon: const Icon(Icons.copy, size: 16),
      label: Text(l.dataCopyDetails),
    );
  }
}

/// A snack bar with [message]; the raw [error] opens from its Details action. The error is logged.
SnackBar errorSnack(ScaffoldMessengerState m, String message, Object error) {
  ErrorLog.add(error);
  return SnackBar(
      content: Text(message),
      action: SnackBarAction(
        label: L.of(m.context).uiDetails,
        onPressed: () => showDialog<void>(
          context: m.context,
          builder: (c) => AlertDialog(
            title: Text(message),
            content: SelectableText('$error'),
            actions: [CopyButton('$error'), TextButton(onPressed: () => Navigator.pop(c), child: Text(L.of(c).close))],
          ),
        ),
      ),
    );
}
