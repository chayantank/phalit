import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart' show aspectedSigns, drishti;
import '../data/engine.dart' show jdFromUtc, utcFromJd;
import '../l10n/app_localizations.dart';
import '../settings/profiles.dart';
import '../src/rust/api/rules.dart' show RuleItem;
import '../src/rust/api/strength.dart' show ashtakavargaView, strengthView, vargasView;
import '../ui/ui.dart';
import '../views/rules/labels.dart' show bookIn, bookOf, refOf, ruleTitle;
import '../views/rules/rules_side_panel.dart';
import '../views/slow.dart';
import 'hosted.dart' show withRules;
import 'panels.dart';

/// Where a dasha year length comes from (engine_rs dasha.rs).
const _yearSource = {
  'saura': 'CRC 1955 pp.198-199',
  'savana': 'SS 1.12-13',
  'sidereal': 'CRC 1955 pp.205-206',
  'sidereal_year': 'Simon et al. 1994 (J2000)',
  'tropical_year': 'Simon et al. 1994 (J2000)',
};

enum _Tab { facts, strength, aspects, hits, yogas }

/// Planets whose transits the Hits tab follows: those whose ingresses the engine's transit view lists.
const _slow = ['mars', 'jupiter', 'saturn', 'rahu', 'ketu'];

/// The selected planet, house or dasha period. The tabs Facts · Strength · Aspects · Hits ·
/// Yogas in one row that scrolls sideways (a house or a dasha period has the tabs that apply), its name (a planet in its
/// colour with ℞ / c) and value, the tab, and the source as a footer under every tab.
class Inspector extends StatefulWidget {
  const Inspector(this.f, {super.key, required this.onClose, this.basic = false});
  final Focused f;

  /// सामान्य: no Strength (shadbala) or Yogas, the views it hides.
  final bool basic;
  final VoidCallback onClose;

  @override
  State<Inspector> createState() => _InspectorState();
}

class _InspectorState extends State<Inspector> {
  _Tab tab = _Tab.facts;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final f = widget.f;
    final s = f.selected;
    final n = f.natal;
    final v = f.view;
    final asc = v?.asc.sign ?? 0;
    String? planet = s?.planet;
    String head = '', value = '';
    Widget? title; // a planet: its name as the tables write it, with its markers
    int? sign; // the sign the Aspects and Hits tabs are about
    var facts = <(String, Object)>[];
    var source = <(String, Object)>[];
    if (v != null && s != null) {
      if (s.planet != null) {
        final r = f.rows.firstWhere((r) => r.name == s.planet);
        final dig = dignities(f)[r.name];
        int? d9;
        try {
          d9 = f.engine.vargaSigns([for (final x in f.rows) x.lon], 9)[f.rows.indexOf(r)];
        } catch (_) {}
        sign = r.sign;
        head = t.planet(r.name);
        title = PlanetCell(r.name, full: true, retro: r.retro, combust: r.combust);
        value = '${dms(r.lon % 30)} ${t.sign(r.sign)} · ${nakshatraOf(t, r.lon)} ${r.pada}';
        facts = [
          (l.shellLongitude, dms(r.lon)),
          (l.shellLord, t.planet(signLords[r.sign])),
          (l.nakshatra, '${nakshatraOf(t, r.lon)}, ${l.pada} ${r.pada}'),
          (l.starLord, t.planet(r.starLord)),
          (l.subLord, t.planet(r.subLord)),
          if (dig != null) (l.strengthDignity, t.term(dig)),
          (l.houseWholeSign, '${(r.sign - asc) % 12 + 1}'),
          if (d9 != null) (t.varga(9), t.sign(d9)),
          if (drishti.containsKey(r.name))
            (l.shellAspectsGiven, [for (final x in aspectedSigns(r.name, r.sign)) (x - asc) % 12 + 1].join(', ')),
        ];
        source = [
          (
            l.shellDerivation,
            '${l.shellLongitude} → ${nakshatraOf(t, r.lon)} ${r.pada} → ${t.planetAbbr(r.starLord)} → ${t.planetAbbr(r.subLord)}',
          ),
          (l.shellSource, l.shellSourceEphemeris),
        ];
      } else if (s.house != null) {
        // the house of the chart it was tapped in: a varga's own lagna and signs, or the Chalit chart's bhavas
        final vn = s.varga ?? 1, h = s.house!;
        List<int>? vs;
        if (vn != 1 && vn != bhavaChalit) {
          try {
            vs = f.engine.vargaSigns([for (final r in f.rows) r.lon], vn);
          } catch (_) {}
        }
        final chalit = vn == bhavaChalit;
        final hs = chalit ? v.madhyas[h - 1] ~/ 30 % 12 : ((vs?.first ?? asc) + h - 1) % 12;
        head = '${vn == 1 ? '' : '${vargaName(t, vn)} · '}${l.shellHouse} $h · ${t.bhava(h)}';
        value = t.sign(hs);
        final here = [
          for (final (i, r) in f.rows.indexed.skip(1))
            if (chalit ? r.bhava == h : (vs?[i] ?? r.sign) == hs) r,
        ];
        facts = [
          (l.sign, t.sign(hs)),
          (l.shellLord, t.planet(signLords[hs])),
          // each occupant on its own line with its degree, sign and nakshatra (a crowded chart house may draw them
          // without their degrees); in a varga, its sign there
          if (here.isEmpty) (l.shellOccupants, '–'),
          for (final r in here)
            (
              [t.planet(r.name), if (r.retro && r.name != 'rahu' && r.name != 'ketu') t.term('retrograde'),
                if (r.combust) t.term('combust')].join(', '),
              vs != null
                  ? 'D1 ${dms(r.lon % 30)} ${t.sign(r.sign)}'
                  : '${dms(r.lon % 30)} ${t.sign(r.sign)} · ${nakshatraOf(t, r.lon)} ${r.pada}',
            ),
          (l.houses, chalit ? t.term('bhava_chalit') : optionLabel(l, 'whole_sign')),
        ];
        source = [(l.shellSource, 'BPHS 3, 7')];
        // the Aspects, Hits and Yogas tabs read the birth chart: only for its houses
        if (vn == 1) sign = hs;
      } else if (n.view != null && s.dasha! < n.view!.dasha.length) {
        final d = n.view!.dasha[s.dasha!];
        planet = d.lord;
        head = '${t.dashaLevel(['maha', 'antar', 'pratyantar'][s.dasha!])} · ${t.planet(d.lord)}';
        value =
            '${zoned(atChart(n.engine, n.rec, d.startJd), time: false)} → ${zoned(atChart(n.engine, n.rec, d.endJd), time: false)}';
        facts = [
          (l.shellStart, zoned(atChart(n.engine, n.rec, d.startJd))),
          (l.shellEnd, zoned(atChart(n.engine, n.rec, d.endJd))),
          (l.dasha, t.dasha('vimshottari')),
          (l.dashaYear, yearLabel(l, n.profile.year)),
        ];
        source = [
          (l.shellDerivation, '${t.planet('moon')} → ${l.nakshatra} → ${l.shellBalance} → ${l.shellPeriods}'),
          (l.shellSource, 'BPHS 46; ${_yearSource[n.profile.year] ?? ''}'),
        ];
      }
    }
    final p = n.profile;
    final base = profileById(p.id).options;
    String opt(String k) =>
        '${k == 'year' ? yearLabel(l, p.options[k]!) : optionLabel(l, p.options[k]!)}${base[k] != p.options[k] ? ' *' : ''}';
    source = [
      ...source,
      (l.shellOptionsUsed, '${profileName(l, p)}: ${opt('ayanamsa')}, ${l.node} ${opt('node')}, ${opt('year')}'),
    ];

    final graha = planet != null && s?.planet != null && planet != 'lagna';
    final pro = !widget.basic;
    final tabs = [
      _Tab.facts,
      if (graha && pro) _Tab.strength,
      if (sign != null) ...[_Tab.aspects, _Tab.hits],
      if ((s?.house == null || (s?.varga ?? 1) == 1) && pro) _Tab.yogas,
    ];
    final shown = tabs.contains(tab) ? tab : _Tab.facts;
    String name(_Tab x) => switch (x) {
      _Tab.facts => l.shellTabFacts,
      _Tab.strength => l.shellTabStrength,
      _Tab.aspects => l.strengthAspects,
      _Tab.hits => l.shellTabHits,
      _Tab.yogas => l.yogas,
    };
    Widget scroll(Widget w) => SingleChildScrollView(child: w);
    final body = switch (shown) {
      _ when head.isEmpty => EmptyState(l.shellInspectorEmpty),
      _Tab.facts => scroll(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [KeyValueList(facts), if (graha && pro) _shadbala(context, f, planet, brief: true)],
        ),
      ),
      _Tab.strength => _strength(context, f, planet!),
      _Tab.aspects => scroll(KeyValueList(_aspects(l, t, f, s?.planet, sign!))),
      _Tab.hits => scroll(_hits(context, f, sign!)),
      _Tab.yogas => withRules(f, (rules) {
        final hits = RulesSidePanel.matching(rules, planet: planet, house: planet == null ? s?.house : null);
        return hits.isEmpty
            ? EmptyState(l.shellNoRules)
            : ListView(children: [for (final r in hits) _rule(context, r)]);
      }),
    };
    final tok = context.tokens;
    final colour = planet != null && s?.dasha == null ? tok.planet(planet) : null;
    return PanelFrame(
      title: l.shellInspector,
      actions: [
        IconButton(
          icon: const Icon(Icons.close, size: 16),
          tooltip: l.close,
          onPressed: widget.onClose,
          visualDensity: tok.touch ? VisualDensity.standard : VisualDensity.compact, // 48 dp on touch
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (head.isNotEmpty) ...[
            DefaultTextStyle(
              style: tt.titleMedium!.copyWith(color: colour),
              child: title ?? Text(head),
            ),
            Text(value, style: tt.bodySmall),
            const SizedBox(height: Space.s),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: Space.xs,
                children: [
                  for (final x in tabs)
                    Semantics(
                      selected: x == shown,
                      button: true,
                      child: InkWell(
                        onTap: () => setState(() => tab = x),
                        borderRadius: BorderRadius.circular(Radii.control),
                        child: Container(
                          constraints: BoxConstraints(minHeight: tok.touch ? tok.control : 0),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                          decoration: BoxDecoration(
                            color: x == shown ? tok.selection : null,
                            border: Border.all(color: x == shown ? tok.accent : tok.line),
                            borderRadius: BorderRadius.circular(Radii.control),
                          ),
                          child: Text(name(x), style: tt.labelLarge!.copyWith(color: x == shown ? tok.text : tok.muted)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.s),
          ],
          Expanded(child: body),
          if (head.isNotEmpty) ...[
            Divider(height: Space.l, color: tok.line),
            Text([for (final (k, v) in source) '$k: $v'].join('\n'), style: tt.labelSmall),
          ],
          // in a sheet drawn to the screen's edge, the footer clears the system navigation bar (3-button or gesture);
          // a host that already keeps clear of it (SafeArea) leaves no padding here
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  /// One rule: its title and citations on one line each; the status tags and full
  /// text stay in the Yogas view.
  Widget _rule(BuildContext context, RuleItem r) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ruleTitle(l, r, Terms.of(context).hindi), style: tt.bodyMedium),
          Text(
            r.sources.map((s) => bookIn(l, '${bookOf(s)} ${refOf(s)}')).toSet().join(' · '),
            style: tt.bodySmall!.copyWith(color: context.tokens.muted),
          ),
        ],
      ),
    );
  }
}

/// Aspects given (the houses and their occupants) and received (BPHS 26.2-5 via [drishti]), by sign.
List<(String, Object)> _aspects(L l, Terms t, Focused f, String? planet, int sign) {
  final asc = f.view!.asc.sign;
  String inSign(int s) {
    final who = [
      for (final r in f.rows.skip(1))
        if (r.sign == s) t.planetAbbr(r.name),
    ];
    return '${(s - asc) % 12 + 1}${who.isEmpty ? '' : ' (${who.join(' ')})'}';
  }

  final by = [
    for (final r in f.rows.skip(1))
      if (r.name != planet && aspectedSigns(r.name, r.sign).contains(sign)) t.planet(r.name),
  ];
  return [
    if (planet != null && drishti.containsKey(planet))
      (l.shellAspectsGiven, [for (final s in aspectedSigns(planet, sign)) inSign(s)].join(', ')),
    (l.shellAspectedBy, by.isEmpty ? '—' : by.join(', ')),
    (l.shellSource, 'BPHS 26.2-5'),
  ];
}

final _hitMemo = <String, List<(String, bool, double, double?)>>{};

/// Transit hits for the 12 months from the time cursor: runs of days when Mars, Jupiter, Saturn,
/// Rahu or Ketu is in [sign] (false) or aspects it by [drishti] (true); `to` null when still running at the end.
List<(String, bool, double, double?)> transitHits(Focused f, int sign) {
  final p = f.natal.profile;
  final r = f.rec;
  final start = jdFromUtc(f.cursor).floorToDouble() + .5;
  final key = '${r.lat} ${r.lon} $sign $start ${p.ayanamsa} ${p.trueNode}';
  if (_hitMemo.length > 16) _hitMemo.clear();
  return _hitMemo[key] ??= () {
    final out = <(String, bool, double, double?)>[];
    final open = <String, (bool, double)>{};
    for (var d = 0; d <= 365; d++) {
      final jd = start + d;
      final v = f.engine.compute(jd, r.lat, r.lon, ayanamsa: p.ayanamsa, trueNode: p.trueNode, nowJd: jd, year: p.year);
      for (final id in _slow) {
        final s = v.planets.firstWhere((x) => x.name == id).sign;
        final kind = d == 365
            ? null
            : s == sign
            ? false
            : aspectedSigns(id, s).contains(sign)
            ? true
            : null;
        final o = open[id];
        if (o != null && kind != o.$1) {
          out.add((id, o.$1, o.$2, d == 365 ? null : jd));
          open.remove(id);
        }
        if (kind != null && !open.containsKey(id)) open[id] = (kind, jd);
      }
    }
    return out..sort((a, b) => a.$3.compareTo(b.$3));
  }();
}

Widget _hits(BuildContext context, Focused f, int sign) {
  final l = L.of(context);
  final t = Terms.of(context);
  final tt = Theme.of(context).textTheme;
  final hits = transitHits(f, sign);
  String day(double jd) => dmy(atHome(utcFromJd(jd)).local);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(l.shellHitsIntro(t.sign(sign)), style: tt.bodySmall!.copyWith(color: context.tokens.muted)),
      const SizedBox(height: Space.s),
      if (hits.isEmpty)
        Text(l.shellNoHits, style: tt.bodySmall)
      else
        KeyValueList([
          for (final (id, aspect, from, to) in hits)
            (
              '${t.planet(id)} · ${aspect ? l.shellHitAspect : l.shellHitIn}',
              '${day(from)} → ${to == null ? '…' : day(to)}',
            ),
        ]),
      const SizedBox(height: Space.s),
      Text('${l.shellSource}: BPHS 26.2-5', style: tt.labelSmall),
    ],
  );
}

/// Shadbala (async), vimshopaka and the planet's own ashtakavarga total, from the engine (the chart's ayanamsa and
/// node, as the views).
Widget _strength(BuildContext context, Focused f, String planet) {
  final l = L.of(context);
  final r = f.natal.rec;
  final p = f.natal.profile;
  final pairs = <(String, Object)>[];
  try {
    final vim = vargasView(
      jdUt: r.jdUt,
      lat: r.lat,
      lon: r.lon,
      d2: 'bphs',
      d3: 'bphs',
      d60: 'bphs',
      ayanamsa: p.ayanamsa,
      trueNode: p.trueNode,
    ).vimshopaka.where((x) => x.planet == planet).firstOrNull;
    if (vim != null) {
      pairs.add((
        '${l.strengthVimshopaka} (20)',
        '${l.strengthShadvarga} ${vim.shadvarga.toStringAsFixed(2)} · ${l.strengthDasavarga} '
            '${vim.dasavarga.toStringAsFixed(2)} · ${l.strengthShodasavarga} ${vim.shodasavarga.toStringAsFixed(2)}',
      ));
    }
    final bav = ashtakavargaView(
      jdUt: r.jdUt,
      lat: r.lat,
      lon: r.lon,
      table: 'bphs',
      ramanRule12: false,
      ayanamsa: p.ayanamsa,
      trueNode: p.trueNode,
    ).bav.where((b) => b.contributor == planet).firstOrNull;
    if (bav != null) pairs.add((l.ashtakavarga, '${bav.total}'));
  } catch (e) {
    return ErrorState(e);
  }
  return SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_shadbala(context, f, planet), KeyValueList(pairs)],
    ),
  );
}

/// The planet's shadbala (async): rupas, required and ratio, or [brief] "6.40 rupas (108 %)" for the Facts tab.
Widget _shadbala(BuildContext context, Focused f, String planet, {bool brief = false}) {
  final l = L.of(context);
  final r = f.natal.rec;
  final p = f.natal.profile;
  return Slow(
    args: ('shadbala', r.jdUt, r.lat, r.lon, 'surya_siddhanta', 'verse', 'verse', false, p.sunrise, p.ayanamsa, p.trueNode),
    call: () => strengthView(
      jdUt: r.jdUt,
      lat: r.lat,
      lon: r.lon,
      cheshta: 'surya_siddhanta',
      pakshaRule: 'verse',
      ayanaMethod: 'verse',
      doubleSunAyana: false,
      sunrise: p.sunrise,
      ayanamsa: p.ayanamsa,
      trueNode: p.trueNode,
    ),
    builder: (v) {
      final s = v.planets.where((x) => x.planet == planet).firstOrNull;
      return s == null
          ? const SizedBox.shrink()
          : KeyValueList([
              (
                l.strengthShadbala,
                brief
                    ? '${s.rupas.toStringAsFixed(2)} ${l.strengthRupas} (${(s.ratio * 100).round()} %)'
                    : '${s.rupas.toStringAsFixed(2)} ${l.strengthRupas} · ${l.strengthRequired} '
                          '${(s.required_ / 60).toStringAsFixed(2)} · ${l.strengthRatio} ${s.ratio.toStringAsFixed(2)}',
              ),
            ]);
    },
  );
}
