import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'rule_tile.dart';
import 'rules_browser.dart' show englishOnlyNotice;

/// Contextual panel (decision 14): the rules present in the chart that involve a planet (engine id, e.g. "mars")
/// and/or a house from the lagna (1-12). For the shell to open from a chart tap ([ChartHit]).
/// "Involves" = the condition names the planet (or it is the lagna lord of a house the condition names) or the house.
class RulesSidePanel extends StatelessWidget {
  const RulesSidePanel({super.key, required this.rules, this.planet, this.house, this.onClose});
  final List<RuleItem> rules;
  final String? planet;
  final int? house;
  final VoidCallback? onClose;

  static List<RuleItem> matching(List<RuleItem> rules, {String? planet, int? house}) => rules
      .where((r) =>
          r.status == RuleStatus.fired &&
          ((planet != null && r.planets.contains(planet)) || (house != null && r.houses.contains(house))))
      .toList();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final hits = matching(rules, planet: planet, house: house);
    final what = [if (planet != null) t.planet(planet!), if (house != null) l.rulesHouseN(house!)].join(' / ');
    final yogas = hits.where((r) => !r.reading).length;
    final english = englishOnlyNotice(context);
    return PanelFrame(
      title: l.rulesInvolving(what),
      padding: EdgeInsets.zero,
      actions: [
        if (onClose != null)
          IconButton(icon: const Icon(Icons.close, size: 18), tooltip: l.close, visualDensity: VisualDensity.compact, onPressed: onClose),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.rulesPresentCounts(yogas, hits.length - yogas), style: Theme.of(context).textTheme.labelMedium),
            if (english != null) ...[const SizedBox(height: Space.s), english],
          ]),
        ),
        Expanded(
          child: hits.isEmpty
              ? EmptyState(l.rulesNoneInvolve)
              : SelectionArea(child: ListView(children: [for (final r in hits) RuleTile(rule: r)])),
        ),
      ]),
    );
  }
}
