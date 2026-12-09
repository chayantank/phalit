import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'labels.dart';
import 'rule_tile.dart';

enum RulesTab { yogas, readings, notComputable, catalogue, phal }

/// Loads the rules for a birth and shows [RulesBrowser]. Rules use the engine's rule chart (Lahiri, mean node,
/// whole-sign houses, CRC sunrise) whatever the chart's own profile.
class ChartRulesView extends StatelessWidget {
  const ChartRulesView({super.key, required this.birth, this.options});
  final Birth birth;
  final RulesOptions? options;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<RuleItem>>(
        future: chartRules(
          birth: birth,
          options: options ?? const RulesOptions(karakaScheme: '8', upapadaRule: 'a12', ayanamsa: 'lahiri', trueNode: false),
        ),
        builder: (context, s) => s.hasError
            ? ErrorState(s.error!)
            : s.hasData
                ? RulesBrowser(rules: s.data!)
                : const LoadingState(),
      );
}

/// In the Hindi UI: rule names and texts stay English until the bridge passes name_hi / text_hi.
Widget? englishOnlyNotice(BuildContext context) =>
    Terms.of(context).hindi ? Notice(L.of(context).rulesEnglishOnly, tone: Tone.neutral) : null;

/// Yogas & readings browser over the result of [chartRules] (design 3.14). Broad and sensitive rules are shown by
/// default (decision 11); chips hide them.
class RulesBrowser extends StatefulWidget {
  const RulesBrowser({super.key, required this.rules, this.phal});
  final List<RuleItem> rules;

  /// The Phal tab's content (PhalView for the same chart), built when the tab opens; null = no Phal tab.
  final Widget? phal;

  @override
  State<RulesBrowser> createState() => _RulesBrowserState();
}

class _RulesBrowserState extends State<RulesBrowser> {
  RulesTab _tab = RulesTab.yogas;
  // the lists reached from the Filters' list chip, not from the tabs
  static const _listed = {RulesTab.notComputable, RulesTab.catalogue};
  static const _defaults = {'classical', 'nonClassical', 'primary', 'secondary', 'broad', 'sensitive'};
  final _on = {..._defaults};
  String? _group, _book;
  String _query = '';
  bool _filters = false, _noticeClosed = false;

  static bool _inTab(RulesTab tab, RuleItem r) => switch (tab) {
        RulesTab.yogas => !r.reading && r.status == RuleStatus.fired,
        RulesTab.readings => r.reading && r.status == RuleStatus.fired,
        RulesTab.notComputable => r.status == RuleStatus.notComputable || r.status == RuleStatus.needs,
        RulesTab.catalogue => true,
        RulesTab.phal => false,
      };

  bool _passes(L l, RuleItem r) {
    if (!_on.contains(r.classical ? 'classical' : 'nonClassical')) return false;
    if (!_on.contains(r.primary ? 'primary' : 'secondary')) return false;
    if (_on.contains('verified') && !r.verified) return false;
    if (_on.contains('complete') && r.partial) return false;
    if (r.broad && !_on.contains('broad')) return false;
    if (r.sensitive && !_on.contains('sensitive')) return false;
    if (_group != null && r.group != _group) return false;
    if (_book != null && !r.sources.any((s) => bookOf(s) == _book)) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return [r.name, r.text, r.nameHi, r.textHi, r.id, r.group, l.rulesGroup(r.group), ...r.sources.map((s) => '${s.book} ${s.reference}')]
        .any((s) => s.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final inTab = widget.rules.where((r) => _inTab(_tab, r)).toList();
    final shown = inTab.where((r) => _passes(l, r)).toList()..sort((a, b) => a.group.compareTo(b.group));
    final groups = {for (final r in inTab) r.group}.toList()..sort();
    final books = {for (final r in inTab) ...r.sources.map(bookOf)}.toList()..sort();
    final counts = {for (final tab in RulesTab.values) tab: widget.rules.where((r) => _inTab(tab, r)).length};
    final perGroup = <String, int>{};
    for (final r in shown) {
      perGroup[r.group] = (perGroup[r.group] ?? 0) + 1;
    }
    // Flat rows: a group header before each group's first rule.
    final rows = <Object>[];
    for (final r in shown) {
      if (rows.isEmpty || (rows.last is RuleItem && (rows.last as RuleItem).group != r.group)) rows.add(r.group);
      rows.add(r);
    }
    final filters = {
      'classical': l.rulesClassical, 'nonClassical': l.rulesNonClassical, 'primary': l.rulesPrimary,
      'secondary': l.rulesSecondary, 'verified': l.rulesVerifiedOnly, 'complete': l.rulesCompleteOnly,
      'broad': l.rulesBroad, 'sensitive': l.rulesSensitive,
    };
    final notes = {
      'broad': l.rulesBroadNote, 'sensitive': l.rulesSensitiveNote, 'verified': l.rulesVerifiedNote,
      'complete': l.rulesCompleteNote,
    }.entries.where((e) => _on.contains(e.key)).map((e) => e.value);
    final english = englishOnlyNotice(context);
    String tabLabel(RulesTab tab) => '${switch (tab) {
          RulesTab.yogas => l.yogas,
          RulesTab.readings => l.rulesReadings,
          RulesTab.notComputable => l.notComputable,
          RulesTab.catalogue => l.rulesCatalogue,
          RulesTab.phal => l.rulesPhal,
        }}${tab == RulesTab.phal ? '' : ' ${counts[tab]}'}';
    void pickTab(RulesTab tab) => setState(() {
          _tab = tab;
          _group = null;
          _book = null;
        });
    // the yogas first: one row of the two lists, search and a Filters button; the other lists,
    // the chips and their notes open under it
    final changed = _on.difference(_defaults).length + _defaults.difference(_on).length +
        (_group == null ? 0 : 1) + (_book == null ? 0 : 1) + (_listed.contains(_tab) ? 1 : 0);
    final phal = _tab == RulesTab.phal && widget.phal != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SegmentedButton<RulesTab>(
              segments: [
                for (final tab in [RulesTab.yogas, RulesTab.readings, if (widget.phal != null) RulesTab.phal])
                  ButtonSegment(value: tab, label: Text(tabLabel(tab))),
              ],
              selected: {if (!_listed.contains(_tab)) _tab},
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              onSelectionChanged: (s) => pickTab(s.firstOrNull ?? RulesTab.yogas),
            ),
            if (!phal) SizedBox(
              width: 300,
              child: TextField(
                decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search, size: 18), hintText: l.rulesSearch),
                onChanged: (q) => setState(() => _query = q.trim()),
              ),
            ),
            if (!phal) OutlinedButton.icon(
              onPressed: () => setState(() => _filters = !_filters),
              icon: Icon(_filters ? Icons.expand_less : Icons.expand_more, size: 18),
              label: Text(changed == 0 ? l.uxCFilters : '${l.uxCFilters} ($changed)'),
            ),
          ]),
          if (_filters && !phal) ...[
          const SizedBox(height: Space.s),
          Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OptionChip<RulesTab>(
              label: l.uxCList,
              value: _tab,
              items: {for (final tab in RulesTab.values.where((t) => t != RulesTab.phal)) tab: tabLabel(tab)},
              onChanged: pickTab,
            ),
            for (final f in filters.entries)
              FilterChip(
                label: Text(f.value),
                selected: _on.contains(f.key),
                onSelected: (v) => setState(() => v ? _on.add(f.key) : _on.remove(f.key)),
              ),
            OptionChip<String?>(
              label: _tab == RulesTab.readings ? l.rulesTopic : l.rulesCategory,
              value: _group,
              items: {null: l.rulesAll, for (final g in groups) g: l.rulesGroup(g)},
              onChanged: (g) => setState(() => _group = g),
            ),
            OptionChip<String?>(
              label: l.rulesSourceBook,
              value: _book,
              items: {null: l.rulesAll, for (final b in books) b: b},
              onChanged: (b) => setState(() => _book = b),
            ),
          ]),
          if (notes.isNotEmpty) ...[const SizedBox(height: Space.s), Notice(notes.join(' '), tone: Tone.neutral)],
          ],
          // the draft-translation note once, closable (not a tag on every rule)
          if (english != null && !_noticeClosed && !phal) ...[
            const SizedBox(height: Space.s),
            Stack(children: [
              english,
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => setState(() => _noticeClosed = true),
                ),
              ),
            ]),
          ],
        ]),
      ),
      if (phal) Expanded(child: widget.phal!) else ...[
      Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
        decoration: BoxDecoration(color: tok.sunken, border: Border.symmetric(horizontal: BorderSide(color: tok.line))),
        child: Row(children: [
          Expanded(
              child: Semantics(liveRegion: true, child: Text(l.rulesShown(shown.length, inTab.length), style: tt.labelMedium))),
          // the rules count houses by whole sign, whatever the profile's house system (said once, small)
          Flexible(child: Text(l.uxCWholeSignHouses, style: tt.labelSmall, textAlign: TextAlign.end)),
        ]),
      ),
      Expanded(
        child: rows.isEmpty
            ? EmptyState(l.rulesNoMatch)
            : SelectionArea(
                child: ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    return row is String
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, Space.xs),
                            child: Semantics(
                              header: true,
                              child: Text('${l.rulesGroup(row)} · ${perGroup[row]}', style: tt.labelMedium),
                            ),
                          )
                        : RuleTile(rule: row as RuleItem);
                  },
                ),
              ),
      ),
      ],
    ]);
  }
}
