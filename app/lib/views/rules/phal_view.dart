import 'package:app/l10n/app_localizations.dart';
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'labels.dart';
import 'rules_browser.dart' show englishOnlyNotice;

/// Phal: the client readings of the open chart, grouped as the PDF report's Readings page (report_rs phal, through
/// [chartPhal]): the lagna, each planet in its house and sign, each house with its lord, the running dasha and the next
/// antardashas, then the transits from the natal Moon at the time cursor; the Moon's nakshatra after the lagna. Under each heading: the general reading, then what supports, what to watch (with a fixed word when the
/// texts give both), then timing; a conditional reading first says which chart facts make it apply. Sensitive readings
/// are shown by default with a chip to hide them, as in the rules browser.
class PhalView extends StatefulWidget {
  const PhalView({super.key, required this.groups, required this.date});
  final List<PhalGroup> groups;

  /// A period's date on the chart's clock (DD-MM-YYYY and the zone).
  final String Function(double jd) date;

  @override
  State<PhalView> createState() => _PhalViewState();
}

class _PhalViewState extends State<PhalView> {
  bool _sensitive = true;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final tok = context.tokens;
    final muted = tt.labelSmall!.copyWith(color: tok.muted);
    String txt(PhalReading r) => t.hindi && r.textHi.isNotEmpty ? r.textHi : r.text;
    String why(PhalReading r) => t.hindi ? r.reasonHi : r.reason;
    String house(int n) => l.rulesPhalHouse('$n');
    String heading(PhalGroup g) => switch (g.kind) {
      'lagna' => l.rulesPhalLagna(t.sign(g.sign)),
      'nakshatra' => l.rulesPhalNakshatra(t.nakshatraAt(g.nakshatra), '${g.pada}'),
      'gochar' => g.endJd > 0 ? l.rulesPhalGochar(t.planet(g.planet), widget.date(g.endJd)) : t.planet(g.planet),
      'planet' => l.rulesPhalPlanetIn(t.planet(g.planet), house(g.house), t.sign(g.sign)),
      'house' => l.rulesPhalHouseLord(house(g.house), t.sign(g.sign), t.planet(g.planet), house(g.lordHouse)),
      'maha' => l.rulesPhalMaha(t.planet(g.planet), widget.date(g.startJd), widget.date(g.endJd)),
      _ => l.rulesPhalAntar(t.planet(g.planet), t.planet(g.maha), widget.date(g.startJd), widget.date(g.endJd)),
    };
    String section(PhalGroup g) => switch (g.kind) {
      'lagna' => l.lagna,
      'nakshatra' => l.rulesPhalNakshatraSec,
      'gochar' => l.rulesPhalGocharSec(widget.date(g.startJd)),
      'planet' => l.rulesPhalPlanets,
      'house' => l.rulesPhalHouses,
      'antar' when !g.current => l.rulesPhalNext,
      _ => l.rulesPhalDasha,
    };
    Widget reading(PhalReading r, {bool intro = false}) => Padding(
      key: ValueKey(r.id),
      padding: const EdgeInsets.only(top: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (why(r).isNotEmpty)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: l.rulesPhalWhy,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' ${why(r)}'),
                ],
              ),
              style: tt.bodySmall,
            ),
          Text(txt(r), style: intro ? tt.bodyMedium!.copyWith(color: tok.muted) : tt.bodyMedium),
          Text(r.sources.map((c) => bookIn(l, c)).join(' · '), style: muted),
        ],
      ),
    );
    Widget kind(String title) => Padding(
      padding: const EdgeInsets.only(top: Space.m),
      child: Text(title, style: tt.labelMedium!.copyWith(color: tok.accent)),
    );
    // the readings come in layout order (report_rs phal): general, supports, watch, timing
    List<Widget> body(List<PhalReading> rs) {
      List<PhalReading> of(String tone) => rs.where((r) => r.tone == tone).toList();
      final (fav, watch, timing) = (of('favourable'), of('challenging'), of('timing'));
      return [
        for (final r in rs.where((r) => !['favourable', 'challenging', 'timing'].contains(r.tone))) reading(r),
        if (fav.isNotEmpty) ...[kind(l.rulesPhalSupports), for (final r in fav) reading(r)],
        if (watch.isNotEmpty) ...[kind(l.rulesPhalWatch), for (final r in watch) reading(r)],
        if (fav.isNotEmpty && watch.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(l.rulesPhalBoth, style: tt.bodyMedium!.copyWith(fontStyle: FontStyle.italic)),
          ),
        if (timing.isNotEmpty) ...[kind(l.rulesPhalTiming), for (final r in timing) reading(r)],
      ];
    }

    // flat rows: a section header before each section's first group, then each group with its readings
    final rows = <Widget>[];
    String? last;
    for (final g in widget.groups) {
      final rs = g.readings.where((r) => _sensitive || !r.sensitive).toList();
      final s = section(g);
      if (s != last) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, 0),
            child: Semantics(header: true, child: Text(s, style: tt.labelMedium)),
          ),
        );
        last = s;
      }
      rows.add(
        Container(
          padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.m),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tok.line)),
          ),
          // prose reads best at a measure of about 120 characters, also on a wide window
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(heading(g), style: tt.titleSmall),
                    if (g.current) StatusTag(l.now, tone: Tone.accent),
                  ],
                ),
                if (g.intro != null) reading(g.intro!, intro: true),
                ...body(rs),
                if (g.intro == null && rs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.s),
                    child: Text(l.rulesPhalNone, style: muted),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: Space.m,
                runSpacing: Space.s,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    label: Text(l.rulesSensitive),
                    selected: _sensitive,
                    onSelected: (v) => setState(() => _sensitive = v),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Notice(
                [l.rulesPhalIntro, if (_sensitive) l.rulesSensitiveNote].join(' '),
                tone: Tone.neutral,
              ),
              // the draft-translation note: one small line over the list
              ?englishOnlyNotice(context),
            ],
          ),
        ),
        Expanded(
          child: SelectionArea(child: ListView(children: rows)),
        ),
      ],
    );
  }
}
