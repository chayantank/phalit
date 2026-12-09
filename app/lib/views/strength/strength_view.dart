import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/strength.dart' as rs show StrengthView;
import '../../src/rust/api/strength.dart' hide StrengthView;
import '../../ui/ui.dart';
import '../slow.dart';
import '../time/time_common.dart' show cellWidth, nakshatraOf, tagWidth;
import 'common.dart';

/// Planet strengths: shadbala, bhava bala, ishta/kashta, upagrahas.
class StrengthView extends StatefulWidget {
  const StrengthView({super.key, required this.input});
  final ChartInput input;
  @override
  State<StrengthView> createState() => _StrengthViewState();
}

class _StrengthViewState extends State<StrengthView> {
  String cheshta = 'surya_siddhanta', paksha = 'verse', ayana = 'verse';
  bool doubleSun = false, sthanaOpen = false, kalaOpen = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.input;
    final l = L.of(context);
    return Slow(
        args: ('shadbala', w.jdUt, w.lat, w.lon, cheshta, paksha, ayana, doubleSun, w.sunrise, w.ayanamsa, w.trueNode),
        call: () => strengthView(
            jdUt: w.jdUt, lat: w.lat, lon: w.lon, cheshta: cheshta, pakshaRule: paksha, ayanaMethod: ayana,
            doubleSunAyana: doubleSun, sunrise: w.sunrise, ayanamsa: w.ayanamsa, trueNode: w.trueNode), builder: (v) {
      final idle = [
        if (!v.pakshaRuleMatters) l.strengthPaksha,
        if (!v.ayanaMethodMatters) l.strengthAyana,
        if (!v.doubleSunAyanaMatters) l.strengthDoubleSunAyana,
      ];
      return PanelFrame(
        title: l.strength,
        padding: EdgeInsets.zero,
        child: DefaultTabController(
          length: 4,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  OptionChip(label: l.strengthCheshta, value: cheshta,
                      items: {'surya_siddhanta': l.strengthSuryaSiddhanta, 'modern': l.strengthModern},
                      onChanged: (x) => setState(() => cheshta = x)),
                  OptionChip(label: l.strengthPaksha, value: paksha, items: {'verse': l.strengthVerse, '3.11': 'BPHS 3.11'},
                      onChanged: (x) => setState(() => paksha = x)),
                  OptionChip(label: l.strengthAyana, value: ayana,
                      items: {'verse': l.strengthVerse, 'declination': l.strengthDeclination},
                      onChanged: (x) => setState(() => ayana = x)),
                  FilterChip(label: Text(l.strengthDoubleSunAyana), selected: doubleSun,
                      onSelected: (x) => setState(() => doubleSun = x)),
                  fixedCaption(context),
                ]),
                const SizedBox(height: Space.s),
                Notice('${l.strengthWarNotApplied}${idle.isEmpty ? '' : ' ${l.strengthNoEffect(idle.join(', '))}'}',
                    tone: Tone.neutral),
              ]),
            ),
            TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
              Tab(text: l.strengthShadbala), Tab(text: l.strengthBhavaBala), Tab(text: l.strengthIshtaKashta),
              Tab(text: l.strengthUpagrahas),
            ]),
            Expanded(
              child: TabBarView(children: [
                _shadbala(context, l, v.planets),
                _bhava(context, l, v),
                _ishta(context, l, v.planets),
                _upagrahas(context, l, v.upagrahas),
              ]),
            ),
          ]),
        ),
      );
    });
  }

  Widget _shadbala(BuildContext context, L l, List<ShadbalaRow> ps) {
    final t = Terms.of(context);
    final sthanaParts = [l.strengthUchcha, l.strengthSaptavargaja, l.strengthOjayugma, l.strengthKendradi, l.strengthDrekkana];
    final kalaParts = [l.strengthNathonnata, l.strengthPaksha, l.strengthTribhaga, l.strengthVmdh, l.strengthAyana];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Wrap(spacing: Space.m, runSpacing: Space.s, children: [
          FilterChip(label: Text(l.strengthSthanaParts), selected: sthanaOpen, onSelected: (x) => setState(() => sthanaOpen = x)),
          FilterChip(label: Text(l.strengthKalaParts), selected: kalaOpen, onSelected: (x) => setState(() => kalaOpen = x)),
        ]),
      ),
      Expanded(
        child: DenseTable(
          columns: [
            Col(l.strengthPlanet, width: cellWidth(context, nineBodies.map(t.planet).toList(), l.strengthPlanet)),
            if (sthanaOpen) for (final c in sthanaParts) Col(c, numeric: true),
            Col(l.strengthSthana, numeric: true), Col(l.strengthDig, numeric: true),
            if (kalaOpen) for (final c in kalaParts) Col(c, numeric: true),
            Col(l.strengthKala, numeric: true), Col(l.strengthCheshta, numeric: true), Col(l.strengthNaisargika, numeric: true),
            Col(l.strengthDrik, numeric: true), Col(l.strengthTotalVirupas, numeric: true), Col(l.strengthRupas, numeric: true),
            Col(l.strengthRequired, numeric: true), Col(l.strengthRatio, numeric: true), Col(l.strengthRank, numeric: true),
            Col(l.strengthVerdict, width: tagWidth(context, [l.strengthStrong, l.strengthWeak, l.strengthUnknown])),
          ],
          rows: [
            for (final p in ps)
              DenseRow([
                PlanetCell(p.planet, full: true),
                if (sthanaOpen) ...p.sthanaParts.map(f1),
                f1(p.sthana),
                f1(p.dig),
                if (kalaOpen) ...p.kalaParts.map(f1),
                f1(p.kala),
                p.cheshta == null ? '–' : f1(p.cheshta!),
                f1(p.naisargika),
                f1(p.drik),
                f1(p.total),
                f2(p.rupas),
                f1(p.required_),
                f2(p.ratio),
                '${p.rank}',
                switch (p.strong) {
                  true => StatusTag(l.strengthStrong, tone: Tone.good),
                  false => StatusTag(l.strengthWeak, tone: Tone.bad),
                  null => StatusTag(l.strengthUnknown),
                },
              ]),
          ],
        ),
      ),
      _foot(context, l.strengthShadbalaNote),
    ]);
  }

  Widget _bhava(BuildContext context, L l, rs.StrengthView v) {
    final t = Terms.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: DenseTable(
          columns: [Col(l.strengthHouse, numeric: true), Col(l.strengthMadhya, numeric: true),
              Col(l.strengthTotalVirupas, numeric: true), Col(l.strengthRank, numeric: true)],
          rows: [for (final b in v.bhavas) DenseRow(['${b.house}', signDms(t, b.madhya), f1(b.total), '${b.rank}'])],
        ),
      ),
      _foot(context, l.strengthBirthPeriod(v.birthPeriod == 'day' ? l.strengthDay : v.birthPeriod == 'night'
          ? l.strengthNight : v.birthPeriod)),
    ]);
  }

  Widget _ishta(BuildContext context, L l, List<ShadbalaRow> ps) {
    final t = Terms.of(context);
    return DenseTable(
      columns: [Col(l.strengthPlanet, width: cellWidth(context, nineBodies.map(t.planet).toList(), l.strengthPlanet)), Col(l.strengthUchchaRasmi, numeric: true), Col(l.strengthCheshtaRasmi, numeric: true),
          Col(l.strengthIshta, numeric: true), Col(l.strengthKashta, numeric: true)],
      rows: [
        for (final p in ps) DenseRow([PlanetCell(p.planet, full: true), f2(p.uchchaRasmi), f2(p.cheshtaRasmi), f2(p.ishta), f2(p.kashta)]),
      ],
    );
  }

  Widget _upagrahas(BuildContext context, L l, List<Upagraha> us) {
    final t = Terms.of(context);
    return DenseTable(
      columns: [Col(l.strengthUpagraha), Col(l.strengthLongitude, numeric: true), Col(l.nakshatra), Col(l.pada, numeric: true)],
      rows: [
        for (final u in us)
          DenseRow([t.upagraha(u.name), signDms(t, u.lon), nakshatraOf(t, u.lon).$1, '${nakshatraOf(t, u.lon).$2}']),
      ],
    );
  }

  Widget _foot(BuildContext context, String s) =>
      Padding(padding: const EdgeInsets.all(Space.m), child: Text(s, style: Theme.of(context).textTheme.labelSmall));
}
