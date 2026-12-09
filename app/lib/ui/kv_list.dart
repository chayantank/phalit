import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Label / value pairs (birth facts, panchang, a selected value's details): labels muted in one aligned column,
/// values selectable with tabular digits. A value may be a widget (e.g. a [StatusTag]).
///
///   KeyValueList([(l.sunrise, '06:52'), (l.tithi, t.tithi(5)), (l.ayanamsa, dms(23.6))])
class KeyValueList extends StatelessWidget {
  const KeyValueList(this.pairs, {super.key});
  final List<(String, Object)> pairs;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final label = tt.bodySmall!.copyWith(color: context.tokens.muted);
    Widget cell(Widget w, {double right = 0}) =>
        Padding(padding: EdgeInsets.only(right: right, top: Space.xs, bottom: Space.xs), child: w);
    return Table(
      columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
      defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (final (k, v) in pairs)
          TableRow(children: [
            cell(Text(k, style: label), right: Space.l),
            cell(v is Widget ? Align(alignment: AlignmentDirectional.centerStart, child: v)
                : SelectableText('$v', style: tt.bodySmall)),
          ]),
      ],
    );
  }
}
