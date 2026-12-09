import 'package:material_ui/material_ui.dart';

import '../ui/ui.dart';

/// A form line: the label in a fixed left column, the control(s) beside it on the same text baseline, so every
/// label and every field starts at the same x whatever the control's height. Below [stackBelow] the label goes above.
class FormRow extends StatelessWidget {
  const FormRow(this.label, this.child, {super.key, this.labelWidth = 136, this.stackBelow = 480});
  final String label;
  final Widget child;
  final double labelWidth;

  /// Below this width the label goes above the control (0: always beside it, the narrow docked form).
  final double stackBelow;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, style: Theme.of(context).textTheme.labelMedium);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth < stackBelow
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [text, const SizedBox(height: Space.s), child])
            : Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                SizedBox(width: labelWidth, child: Padding(padding: const EdgeInsets.only(right: Space.m), child: text)),
                Expanded(child: child),
              ]),
      ),
    );
  }
}

/// A label before a control on the same line ("Local time [06:40]"). Give [width] for a text field.
class InlineField extends StatelessWidget {
  const InlineField(this.label, this.child, {super.key, this.width});
  final String label;
  final Widget child;
  final double? width;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: Space.m),
            child: Text(label, style: Theme.of(context).textTheme.labelMedium),
          ),
          SizedBox(width: width, child: child),
        ],
      );
}
