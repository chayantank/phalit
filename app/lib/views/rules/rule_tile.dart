import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'labels.dart';

/// One rule, flat on the panel: title with its status and "partial" as text tags, our text, the chart facts it names,
/// and every citation. Nothing is hidden behind an expansion: a pro reads the list as a report.
class RuleTile extends StatelessWidget {
  const RuleTile({super.key, required this.rule});
  final RuleItem rule;

  @override
  Widget build(BuildContext context) {
    final r = rule;
    final l = L.of(context);
    final hi = Terms.of(context).hindi;
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final muted = tt.bodySmall!.copyWith(color: tok.muted);
    final involves = [
      ...r.planets.map(t.planet),
      if (r.houses.isNotEmpty) l.rulesHouses(r.houses.join(', ')),
    ];
    return Container(
      key: ValueKey(r.id),
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tok.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: Space.s, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(ruleTitle(l, r, hi), style: tt.titleSmall),
          if (r.status != RuleStatus.fired)
            StatusTag(r.status == RuleStatus.notFired ? l.rulesNotPresent : l.notComputable,
                tone: r.status == RuleStatus.notFired ? Tone.neutral : Tone.bad),
          // one flag at most: the draft translation is one notice over the list, the other flags
          // are filters
          if (r.partial) StatusTag(l.rulesPartial, tone: Tone.neutral),
        ]),
        const SizedBox(height: Space.xs),
        Text(ruleText(r, hi), style: tt.bodyMedium),
        if (r.status != RuleStatus.fired && (r.status != RuleStatus.notFired || r.reason.isNotEmpty))
          Text(statusLabel(l, r), style: tt.bodySmall),
        if (r.note != null && r.note != 'to confirm') Text('${l.rulesToConfirm}: ${r.note}', style: tt.bodySmall),
        if (involves.isNotEmpty) Text('${l.rulesInvolves}: ${involves.join(', ')}', style: muted),
        Text('${l.rulesSources}: ${r.sources.map((s) => bookIn(l, '${bookOf(s)} ${refOf(s)}')).toSet().join(' · ')}', style: muted),
      ]),
    );
  }
}
