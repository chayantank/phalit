/// The finished views (lib/views) as the shell hosts them: fed from the focused chart, its profile and the time cursor.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart' show ChartHit;
import '../clients/client_actions.dart' show ClientAvatar;
import '../data/db.dart';
import '../data/engine.dart';
import '../entry/birth_entry_dialog.dart' show showBirthEntry;
import '../onboarding/first_run.dart' show HomePlacePicker;
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart' show AppMode, AppSettings, modeIn;
import '../src/rust/api/rules.dart';
import '../src/rust/api/time.dart' show TimeChart;
import '../ui/ui.dart';
import '../views/kp/kp_view.dart';
import '../views/rules/matchmaking_view.dart';
import '../views/rules/phal_view.dart';
import '../views/rules/rules_browser.dart';
import '../views/slow.dart';
import '../views/strength/ashtakavarga_view.dart';
import '../views/strength/common.dart' show ChartInput;
import '../views/strength/jaimini_view.dart';
import '../views/strength/strength_view.dart';
import '../views/strength/vargas_view.dart';
import '../views/time/dasha_view.dart';
import '../views/time/panchang_view.dart';
import '../views/time/time_common.dart' show timeChartOf, tzOf;
import '../views/time/transit_view.dart';
import 'inspector.dart';
import 'panels.dart';
import 'workspace.dart' show WorkspaceState;

TimeChart _timeChart(Focused n) => timeChartOf(n.rec, n.profile);

ChartInput _input(Focused n) => ChartInput(jdUt: n.rec.jdUt, lat: n.rec.lat, lon: n.rec.lon, sunrise: n.profile.sunrise,
    style: n.chart.style, ayanamsa: n.profile.ayanamsa, trueNode: n.profile.trueNode);

/// State of a view's options belongs to the chart and profile it was opened for.
Key _key(String view, Focused n) => ValueKey('$view ${n.rec.id} ${n.profile.options}');

Widget dashaView(Focused f) {
  final n = f.natal;
  return DashaView(key: _key('dasha', n), chart: _timeChart(n), cursor: f.cursor, year: n.profile.year,
      balance: '${n.profile.options['balance']}', onCursor: f.onCursor);
}

Widget transitView(Focused f) =>
    TransitView(key: _key('transit', f.natal), chart: _timeChart(f.natal), cursor: f.cursor, style: f.chart.style);

Widget panchangView(Focused f, {bool simple = false}) => Builder(
  builder: (context) => PanchangView(key: _key('panchang', f.natal), simple: simple, lat: f.rec.lat, lon: f.rec.lon,
      tz: tzOf(f.rec), cursor: f.cursor, sunrise: f.natal.profile.sunrise,
      natalJd: f.natal.rec.kind == 'now' ? null : f.natal.rec.jdUt, ayanamsa: f.natal.profile.ayanamsa,
      country: f.rec.country, admin1: f.rec.admin1, place: placeTextOf(Terms.of(context), f.rec).split(',').first),
);

// These views follow the chart's ayanamsa and node but count houses by whole sign whatever the profile: the houses
// chip says so with a lock, not a banner over each.
Widget vargasView(Focused f) => VargasView(key: _key('vargas', f.natal), input: _input(f.natal));
Widget strengthView(Focused f) => StrengthView(key: _key('strength', f.natal), input: _input(f.natal));
Widget ashtakavargaView(Focused f) => AshtakavargaView(key: _key('akv', f.natal), input: _input(f.natal));
Widget jaiminiView(Focused f) => JaiminiView(key: _key('jaimini', f.natal), input: _input(f.natal));

/// KP: Placidus always, its own ayanamsa choice (KP New by default), the node from the chart's profile. Horary
/// questions are judged at the home place (KSK: the judging astrologer's latitude), else the chart's,
/// and logged per chart in [db].
Widget kpView(Focused f, [ChartDb? db]) {
  final r = f.natal.rec;
  final home = db == null ? null : AppSettings.homePlaceIn(db);
  // a horary chart at the judging place, its clock time read there as the Now chart does (workspace nowRecord)
  ChartRecord Function(double) horaryAt(Place p) => (jd) {
    final utc = utcFromJd(jd);
    var (off, zone) = (0, p.tz);
    try {
      final t = f.engine.toLocal(naiveSeconds(utc), p);
      (off, zone) = (t.offset.toInt(), t.zoneName);
    } catch (_) {} // no zone data: UT
    return ChartRecord(
      name: '', kind: 'horary', birthLocal: utc.add(Duration(seconds: off)).toIso8601String().substring(0, 19),
      placeName: [p.name, ?p.admin1, ?p.country].join(', '), placeId: p.id == 0 ? null : p.id, lat: p.lat,
      lon: p.lon, country: p.country, admin1: p.admin1, tzZone: p.tz,
      tzChoice: {'label': zone, 'source_rule': 'iana:${p.tz}', 'offset': off}, utcOffsetS: off, jdUt: jd, profileId: 'kp');
  };
  final horary = horaryAt(home ?? Place(id: r.placeId ?? 0, name: r.placeName.split(',').first, admin1: r.admin1,
      country: r.country, lat: r.lat, lon: r.lon, population: 0, tz: r.tzZone));
  // another judging place for new questions (the astrologer away from home)
  Future<ChartRecord Function(double)?> pickPlace(BuildContext context) async {
    final l = L.of(context);
    final p = await showDialog<Place>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.v102vHoraryPlace),
        content: SizedBox(
          width: 420,
          child: HomePlacePicker(engine: f.engine, current: home, onPicked: (p) => Navigator.pop(ctx, p)),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel))],
      ),
    );
    return p == null ? null : horaryAt(p);
  }

  return KpView(key: ValueKey('kp ${r.id}'), jdUt: r.jdUt, lat: r.lat, lon: r.lon, cursorJd: jdFromUtc(f.cursor),
      style: f.chart.style, trueNode: f.natal.profile.trueNode, db: db, clientId: r.kind == 'now' ? standaloneQuestions : r.id,
      horaryRecord: db == null ? null : horary, pickHoraryPlace: db == null ? null : pickPlace,
      initialTab: r.kind == 'now' ? 3 : 0, // the Now chart's KP is where standalone questions (1-249) are asked
      onCursor: f.onCursor == null ? null : (jd) => f.onCursor!(utcFromJd(jd)));
}

Birth birthOf(ChartRecord r) {
  final t = utcFromJd(r.jdUt);
  return Birth(year: t.year, month: t.month, day: t.day,
      hourUt: t.hour + t.minute / 60 + (t.second + t.millisecond / 1000) / 3600, lat: r.lat, lon: r.lon);
}

/// The rule evaluation for a chart (async in the engine, cached here by its inputs).
Widget withRules(Focused f, Widget Function(List<RuleItem>) build) {
  final n = f.natal;
  final b = birthOf(n.rec);
  final o = RulesOptions(
      sex: switch (n.rec.sex) { 'm' => 'male', 'f' => 'female', _ => null },
      karakaScheme: '${n.profile.options['karakas']}', upapadaRule: 'a12', ayanamsa: n.profile.ayanamsa,
      trueNode: n.profile.trueNode);
  // keyed by chart: a switch never shows the previous chart's rules while the new ones compute
  return Slow<List<RuleItem>>(key: ValueKey('rules ${n.rec.id}'), args: ('rules', b, o), call: () => chartRules(birth: b, options: o), builder: build);
}

Widget yogasView(Focused f) => withRules(f, (r) => RulesBrowser(rules: r, phal: phalView(f)));

/// The client readings (the PDF's Readings page) for the chart's ayanamsa and node, the dasha running at the cursor.
Widget phalView(Focused f) {
  final n = f.natal;
  final b = birthOf(n.rec);
  final o = RulesOptions(karakaScheme: '8', upapadaRule: 'a12', ayanamsa: n.profile.ayanamsa, trueNode: n.profile.trueNode);
  final now = jdFromUtc(f.cursor);
  return Slow<List<PhalGroup>>(
    key: ValueKey('phal ${n.rec.id}'),
    args: ('phal', b, o, now, n.profile.year),
    call: () => chartPhal(birth: b, options: o, nowJd: now, year: n.profile.year),
    builder: (g) => PhalView(groups: g, date: (jd) => zoned(atChart(f.engine, n.rec, jd), time: false)),
  );
}

/// Phone: a tap on a chart opens the Inspector for the planet (else the house) as a bottom sheet of about half the
/// height: its facts first, then the rules that involve it.
void showRulesFor(BuildContext context, Focused f, ChartHit hit) {
  final planet = planetOfAbbr(hit.body?.abbr);
  final sel = (planet: planet, house: planet == null ? hit.house : null, dasha: null, varga: hit.varga);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      final h = MediaQuery.sizeOf(ctx).height;
      // its footer (sources, options used) stays above the system navigation bar
      return SafeArea(
        top: false,
        child: SizedBox(
          height: math.min(h * 0.9, math.max(h * 0.5, 360)),
          child: Inspector(Focused(f.chart, f.engine, f.cursor, selected: sel),
              basic: context.findAncestorStateOfType<WorkspaceState>()?.widget.settings.basic ?? false,
              onClose: () => Navigator.pop(ctx)),
        ),
      );
    },
  );
}

/// Matchmaking of the focused chart with another chart from the database, in two slots: वर (groom) and वधू (bride).
/// The open chart takes its slot by its sex; the other slot is the partner's, picked from a sheet that lists the
/// opposite sex first (a same-sex chart stays pickable, after them) or made new. One tap swaps the slots.
/// Never blank: without a partner it says what to do and suggests charts.
class MatchPane extends StatefulWidget {
  const MatchPane(this.f, this.db, {super.key});
  final Focused f;
  final ChartDb db;

  @override
  State<MatchPane> createState() => _MatchPaneState();
}

class _MatchPaneState extends State<MatchPane> {
  String? other;
  bool? _meBride; // null: by the charts' sex; set by a swap

  Future<void> _newPartner() async {
    final c = await showBirthEntry(context, widget.f.engine, profileId: widget.f.rec.profileId, db: widget.db,
        requireSex: true);
    if (c == null) return;
    widget.db.save(c);
    setState(() => other = c.id);
  }

  /// The partner's slot: [others] in the order given (the wanted sex first), "New chart" on top.
  Future<void> _choose(List<ChartRecord> others, String want, String slot) async {
    final title = L.of(context).pol2MatchChoose(slot);
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _PartnerSheet(others: others, want: want, title: title),
    );
    if (!mounted || id == null) return;
    if (id == _PartnerSheet.newChart) return _newPartner();
    setState(() => other = id);
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.f.natal.rec;
    final others = widget.db.list().where((c) => c.id != me.id).toList();
    final o = others.where((c) => c.id == other).firstOrNull;
    final l = L.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    // the bride is whichever chart is female; with the open chart's sex unset, a male partner makes it the bride
    final meBride = _meBride ?? (me.sex == 'f' || (me.sex != 'm' && o?.sex == 'm'));
    final want = meBride ? 'm' : 'f';
    final partnerSlot = meBride ? l.rulesGroom : l.pol2Bride;
    final suggested = [...others]..sort((a, b) => (a.sex == want ? 0 : 1).compareTo(b.sex == want ? 0 : 1));
    void choose() => _choose(suggested, want, partnerSlot);

    Widget slot(String label, ChartRecord? c, {required bool partner}) {
      final row = Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
        child: Row(children: [
          SizedBox(width: 48, child: Text(label, style: tt.labelLarge!.copyWith(color: tok.muted))),
          if (c != null) ...[
            ClientAvatar(c.name, size: 32),
            const SizedBox(width: Space.s),
            Expanded(child: Text(c.name, style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
            if (partner) Icon(Icons.expand_more, color: tok.muted),
          ] else
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                // a keyboard (tablet, desktop): type the name; a phone: the picker sheet
                child: MediaQuery.sizeOf(context).width >= 600
                    ? MatchPartnerPicker(
                        charts: {for (final c in suggested) c.id: c.name},
                        value: null,
                        onChanged: (id) => setState(() => other = id),
                      )
                    : FilledButton.tonalIcon(
                  key: const ValueKey('matchChoose'),
                  onPressed: choose,
                  icon: const Icon(Icons.person_search, size: 18),
                  label: Text(l.pol2MatchChoose(label)),
                ),
              ),
            ),
        ]),
      );
      if (partner && c != null) {
        return Semantics(
          button: true,
          label: '$label: ${c.name}',
          excludeSemantics: true,
          child: InkWell(key: const ValueKey('matchPartner'), onTap: choose, child: row),
        );
      }
      return row;
    }

    final (g, b) = meBride ? (o, me) : (me, o);
    final slots = Padding(
      key: const ValueKey('matchSlots'),
      padding: const EdgeInsets.all(Space.m),
      child: Material(
        color: tok.panel,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: tok.line),
          borderRadius: BorderRadius.circular(Radii.panel),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              slot(l.rulesGroom, g, partner: g != me),
              Divider(height: 1, color: tok.line),
              slot(l.pol2Bride, b, partner: b != me),
            ]),
          ),
          IconButton(
            key: const ValueKey('matchSwap'),
            tooltip: l.rulesSwap,
            icon: const Icon(Icons.swap_vert),
            onPressed: () => setState(() => _meBride = !meBride),
          ),
        ]),
      ),
    );
    if (o == null) {
      return ListView(children: [
        slots,
        Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(children: [
            Text(l.matchPickPartner, textAlign: TextAlign.center, style: tt.bodyMedium!.copyWith(color: tok.muted)),
            const SizedBox(height: Space.m),
            Wrap(spacing: Space.s, runSpacing: Space.s, alignment: WrapAlignment.center, children: [
              for (final c in suggested.take(6))
                ActionChip(
                  key: ValueKey('suggest ${c.id}'),
                  label: Text(c.name),
                  onPressed: () => setState(() => other = c.id),
                ),
              ActionChip(avatar: const Icon(Icons.add, size: 18), label: Text(l.newChart), onPressed: _newPartner),
            ]),
          ]),
        ),
      ]);
    }
    final f = widget.f;
    // both D1 charts in the focused chart's style; सामान्य: the plain result alone
    final simple = modeIn(widget.db) == AppMode.basic;
    Widget? d1(ChartRecord r) =>
        simple ? null : chartOf(context, Focused(OpenChart(r)..style = f.chart.style, f.engine, f.cursor));
    // the slots scroll away with the result: on a phone they would keep a band of the screen
    return MatchmakingScreen(key: ValueKey('${g!.id} ${b!.id}'), groom: birthOf(g), bride: birthOf(b),
        groomName: g.name, brideName: b.name, groomChart: d1(g), brideChart: d1(b), top: slots, simple: simple);
  }
}

/// The partner's charts to pick from: a search, "New chart", then [others] as given (the wanted sex first), each
/// with its sex, birth date and place; the other sex's rows muted. Pops the chart's id, or [newChart].
class _PartnerSheet extends StatefulWidget {
  const _PartnerSheet({required this.others, required this.want, required this.title});
  final List<ChartRecord> others;
  final String want, title;
  static const newChart = '+';

  @override
  State<_PartnerSheet> createState() => _PartnerSheetState();
}

class _PartnerSheetState extends State<_PartnerSheet> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final shown = [
      for (final c in widget.others)
        if (q.isEmpty || c.name.toLowerCase().contains(q) || placeTextOf(t, c).toLowerCase().contains(q)) c,
    ];
    String sex(String? s) => switch (s) {
      'm' => l.male,
      'f' => l.female,
      _ => '',
    };
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), // above the keyboard
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
              child: Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.rulesChooseChart),
                onChanged: (s) => setState(() => q = s.trim().toLowerCase()),
              ),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                ListTile(
                  leading: const Icon(Icons.add),
                  title: Text(l.newChart),
                  onTap: () => Navigator.pop(context, _PartnerSheet.newChart),
                ),
                for (final c in shown)
                  ListTile(
                    key: ValueKey('partner ${c.id}'),
                    leading: ClientAvatar(c.name),
                    title: Text(c.name),
                    subtitle: Text(
                      [
                        if (sex(c.sex).isNotEmpty) sex(c.sex),
                        dmy(naive(c.birthLocal)),
                        placeTextOf(t, c).split(',').first,
                      ].join(' · '),
                      style: c.sex == widget.want ? null : TextStyle(color: tok.muted),
                    ),
                    onTap: () => Navigator.pop(context, c.id),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
