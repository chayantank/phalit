import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/kp.dart';
import '../../ui/ui.dart';
import 'kp_panels.dart';

/// Cuspal sub lords: each cusp's sign, degree, star, sub and sub-sub lords and the houses
/// its sub lord signifies; a tapped cusp shows the chain (the sub lord through its star lord and itself) with the
/// sources. KSK, Reader III: the sub lord of a cusp decides whether the matters of that house fructify (printed
/// pp.136, 144-145); a planet signifies the houses its star lord and it occupy and own (pp.144-146); significator
/// levels p.182. Houses come from the engine (kp_significators); nothing is judged here.
class KpCuspSubLords extends StatefulWidget {
  const KpCuspSubLords({super.key, required this.input});
  final KpInput input;

  @override
  State<KpCuspSubLords> createState() => _KpCuspSubLordsState();
}

class _KpCuspSubLordsState extends State<KpCuspSubLords> {
  int cusp = 1;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final KpChart c;
    final KpSignificators s;
    try {
      c = kpChart(input: widget.input);
      s = kpSignificators(input: widget.input);
    } catch (e) {
      return ErrorState(e);
    }
    final pad = context.tokens.touch ? Space.l : Space.m;
    final pillW = pillWidth(context);
    List<int> signifies(String p) => s.planets.firstWhere((x) => x.planet == p).houses;
    KpPoint planet(String p) => c.planets.firstWhere((x) => x.name == p);
    // at most 6 pills a line: the column stays narrow, a long list wraps inside its row
    final housesW = (6 * pillW + 5 * Space.xs + 2 * pad).ceilToDouble();
    final table = PanelFrame(
      title: l.kpCuspSubLordsTitle,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) => DenseTable(
          columns: [
            // a phone: the cusp number and the degree in the sign's column (one column fewer)
            if (box.maxWidth < 560) signDegreeCol(context, t, l, house: true) else ...[
              Col(l.kpCusp),
              Col(l.sign),
              Col(l.degree, numeric: true, priority: 2),
            ],
            lordCol(context, box.maxWidth < 560 ? l.uxvKpStarShort : l.starLord),
            lordCol(context, box.maxWidth < 560 ? l.uxvKpSubShort : l.subLord),
            lordCol(context, box.maxWidth < 560 ? l.uxvKpSubSubShort : l.kpSubSubLord, priority: 1),
            Col(l.kpSubLordSignifies, width: housesW),
          ],
          rows: [
            for (final p in c.cusps)
              DenseRow(
                [
                  if (box.maxWidth < 560)
                    signOverDegree(context, t, p, house: true)
                  else ...['${p.house}', signText(t, p.sign), kdms(p.lon)],
                  PlanetToken(p.starLord),
                  PlanetToken(p.subLord),
                  PlanetToken(p.subsubLord),
                  roomy(context, SizedBox(width: housesW - 2 * pad, child: housePills(context, signifies(p.subLord)))),
                ],
                selected: p.house == cusp,
                onTap: () => setState(() => cusp = p.house),
                semanticLabel: '${l.kpCuspN(p.house)}: ${t.sign(p.sign)} ${kdms(p.lon)}; ${l.starLord} '
                    '${t.planet(p.starLord)}, ${l.subLord} ${t.planet(p.subLord)}, ${l.kpSubSubLord} '
                    '${t.planet(p.subsubLord)}; ${l.kpSubLordSignifies} ${signifies(p.subLord).join(', ')}',
              ),
          ],
        )),
        caption(context, l.kpCuspTapHint),
      ]),
    );

    // the chain of the picked cusp
    final p = c.cusps[cusp - 1];
    final sub = p.subLord, star = planet(sub).starLord;
    List<int> owns(String q) => [for (final x in c.cusps) if (x.signLord == q) x.house];
    String hs(List<int> h) => h.isEmpty ? l.kpNone : h.join(', ');
    String chain(String q) => l.kpOccupiesOwns(planet(q).house, hs(owns(q)));
    final levels = [l.kpLevel1, l.kpLevel2, l.kpLevel3, l.kpLevel4, l.kpLevel5].take(s.houses.first.levels.length);
    // a node gives the results of the planets it acts for (R3 p. 130): shown for a node star or sub lord
    List<String>? agents(String q) => switch (q) { 'rahu' => s.rahuAgents, 'ketu' => s.ketuAgents, _ => null };
    (String, Object)? actsFor(String q) => agents(q) == null
        ? null
        : (l.kpActsFor(t.planet(q)), Semantics(label: said(context, agents(q)!), child: tokens(context, agents(q)!)));
    final detail = PanelFrame(
      title: l.kpCuspChain(p.house),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KeyValueList([
          (l.kpCusp, '${t.sign(p.sign)} ${kdms(p.lon)}'),
          (l.kpSignLord, PlanetToken(p.signLord)),
          (l.starLord, PlanetToken(p.starLord)),
          (l.subLord, PlanetToken(sub)),
          (l.kpSubSubLord, PlanetToken(p.subsubLord)),
          (l.kpSubInStarOf(t.planet(sub)), PlanetToken(star)),
          (l.kpThroughStarLord(t.planet(star)), chain(star)),
          ?actsFor(star),
          (l.kpItself(t.planet(sub)), chain(sub)),
          ?actsFor(sub),
          (l.kpSubLordSignifies, Semantics(label: hs(signifies(sub)), child: housePills(context, signifies(sub)))),
        ]),
        const SizedBox(height: Space.s),
        Text(l.kpByLevel, style: Theme.of(context).textTheme.labelMedium),
        KeyValueList([
          for (final (i, name) in levels.indexed)
            (name, hs([for (final h in s.houses) if (h.levels[i].contains(sub)) h.house])),
        ]),
        const SizedBox(height: Space.s),
        Text('${l.kpSources}: ${l.kpCuspSubSources}', style: Theme.of(context).textTheme.labelSmall),
      ]),
    );
    // a phone: a card per cusp, two to a row, in place of the wide table
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    Widget card(KpPoint p, double w) => SizedBox(
      width: w,
      child: Semantics(
        selected: p.house == cusp,
        button: true,
        label: '${l.kpCuspN(p.house)}: ${t.sign(p.sign)} ${kdms(p.lon)}; ${l.starLord} ${t.planet(p.starLord)}, '
            '${l.subLord} ${t.planet(p.subLord)}, ${l.kpSubSubLord} ${t.planet(p.subsubLord)}; '
            '${l.kpSubLordSignifies} ${signifies(p.subLord).join(', ')}',
        excludeSemantics: true,
        child: Material(
          color: p.house == cusp ? tok.selection : tok.panel,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: p.house == cusp ? tok.accent : tok.line),
            borderRadius: BorderRadius.circular(Radii.panel),
          ),
          child: InkWell(
            onTap: () => setState(() => cusp = p.house),
            child: Padding(
              padding: const EdgeInsets.all(Space.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.xs,
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${p.house}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: '${signText(t, p.sign)} ${kdms(p.lon)}'),
                    ]),
                    style: tt.bodyMedium!.merge(tabular),
                  ),
                  tokens(context, [p.starLord, p.subLord, p.subsubLord], strong: {p.subLord}),
                  housePills(context, signifies(p.subLord)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final cards = PanelFrame(
      key: const ValueKey('cuspCards'),
      title: l.kpCuspSubLordsTitle,
      child: LayoutBuilder(
        builder: (context, box) {
          // two to a row while a card keeps 150 dp of text width
          final two = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 300 + Space.s;
          final w = two ? (box.maxWidth - Space.s) / 2 : box.maxWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${l.starLord} · ${l.subLord} · ${l.kpSubSubLord}', style: tt.labelSmall!.copyWith(color: tok.muted)),
              const SizedBox(height: Space.s),
              Wrap(spacing: Space.s, runSpacing: Space.s, children: [for (final p in c.cusps) card(p, w)]),
              caption(context, l.kpCuspTapHint),
            ],
          );
        },
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => panels([(3, box.maxWidth < 600 ? cards : table), (2, detail)]),
    );
  }
}
