import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/kp.dart';
import '../../ui/ui.dart';
import '../rules/labels.dart' show bookIn;
import '../slow.dart';
import 'kp_panels.dart';

/// Validation (our test set) found only marriage reliable: promise 88%, timing 69%.
const reliableEvents = {'marriage'};

/// Short picker labels (book titles stay as published); the full book is cited under the verdict.
const authorLabels = {
  'ksk': 'KSK (Reader III)', 'as2': 'Astro Secrets 2', 'as3': 'Astro Secrets 3', 'as4': 'Astro Secrets 4',
  'as5': 'Astro Secrets 5', 'progeny_romance': 'Progeny & Romance',
};

/// Event promise (cuspal sub lord) with its reason trail and citations, and ranked dasha periods.
class KpPromisePanel extends StatefulWidget {
  const KpPromisePanel({super.key, required this.input, required this.cursorJd, required this.rpOrder,
      required this.sunrise, this.onCursor, this.event, this.author, this.onVerdict, this.fixedEvent = false});
  final KpInput input;

  /// The event is the question's own (a horary question): no event or sensitive chip here.
  final bool fixedEvent;

  /// The event and author to open on (a reopened horary question); null: marriage, its first author.
  final String? event, author;

  /// Told the event, author and judgment shown (the horary log saves them; the प्रश्न tab's answer banner shows it).
  final void Function(String event, String author, KpPromise promise)? onVerdict;

  /// Moment of judgment: ruling planets and the start of the timing range.
  final double cursorJd;
  final String rpOrder, sunrise;

  /// Called with a period's start when the user picks it.
  final ValueChanged<double>? onCursor;

  @override
  State<KpPromisePanel> createState() => _KpPromisePanelState();
}

class _KpPromisePanelState extends State<KpPromisePanel> {
  static final events = kpEventInfos;
  late String event = events.containsKey(widget.event) ? widget.event! : 'marriage';
  late String author = events[event]!.authors.contains(widget.author) ? widget.author! : events[event]!.authors.first;
  String? need; // null: the rule's own
  int years = 5;
  bool useRps = true;
  late bool sensitive = events[event]!.sensitive; // sensitive events stay hidden unless asked for (or reopened)

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final e = events[event]!;
    final shown = events.values.where((x) => sensitive || !x.sensitive || x.id == event);
    final input = widget.input;
    final options = Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (!widget.fixedEvent) ...[
        OptionChip(
          label: l.kpEvent,
          value: event,
          items: {for (final x in shown) x.id: x.secondary ? '${l.kpEventName(x.id)} (${l.kpSecondary})' : l.kpEventName(x.id)},
          onChanged: (v) => setState(() {
            event = v;
            author = events[v]!.authors.first;
          }),
        ),
        FilterChip(label: Text(l.rulesSensitive), selected: sensitive, onSelected: (v) => setState(() {
          sensitive = v;
          if (!v && e.sensitive) {
            event = 'marriage';
            author = events[event]!.authors.first;
          }
        })),
      ],
      OptionChip(label: l.kpAuthor, value: author, items: {for (final a in e.authors) a: authorLabels[a] ?? a},
          onChanged: (v) => setState(() => author = v)),
      OptionChip<String?>(label: l.kpNeedLabel, value: need, items: {null: l.kpNeedRule, 'any': l.kpNeedAny, 'all': l.kpNeedAll},
          onChanged: (v) => setState(() => need = v)),
      if (!reliableEvents.contains(e.id))
        Tooltip(message: l.kpExperimentalTip, child: StatusTag(l.kpExperimental, tone: Tone.warn)),
      if (e.secondary) StatusTag(l.kpToConfirm, tone: Tone.warn),
    ]);

    final from = widget.cursorJd, rpOrder = widget.rpOrder, sunrise = widget.sunrise;
    // off the UI thread, cached by its inputs (the timing scan takes tens of ms, more on a phone)
    final body = Slow<(KpPromise, KpTiming)>(
      args: ('kpPromise', input, e.id, author, need, from, years, useRps, rpOrder, sunrise),
      call: () async => (
        await kpPromise(input: input, event: e.id, author: author, need: need),
        await kpTiming(input: input, event: e.id, author: author, fromJd: from, toJd: from + years * 365.2422,
            rpJd: useRps ? from : null, rpOrder: rpOrder, sunrise: sunrise),
      ),
      builder: (r) {
        final (p, tm) = r;
        widget.onVerdict?.call(e.id, author, p);
        String hs(List<int> h) => h.isEmpty ? l.kpNone : h.join(', ');
        String hits(List<int> h, List<int> hit) => '${hs(h)} → ${l.kpSignified}: ${hs(hit)}';
        final (verdict, tone) = switch (p.verdict) {
          'yes' => (l.kpVerdictYes, Tone.good),
          'qualified' => (l.kpVerdictQualified, Tone.warn),
          'no' => (l.kpVerdictNo, Tone.bad),
          _ => (l.kpVerdictUnknown, Tone.neutral),
        };
        final note = input.horary > 0;
        final promise = PanelFrame(
          title: l.kpPromiseOf(l.kpEventName(e.id)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            KeyValueList([
              (l.kpVerdict, Semantics(liveRegion: true, label: '${l.kpVerdict}: $verdict', child: StatusTag(verdict, tone: tone))),
              if (p.subLord != null) ...[
                (l.kpCuspSubLord, l.kpCuspSubLordValue(p.cusp!, t.planetAbbr(p.subLord!), t.planetAbbr(p.subLordStar!))),
                (l.kpSignifiesHouses, hs(p.signifies)),
                ('${l.kpSupportingHouses} (${l.kpNeedIs(p.need)})', hits(p.support, p.supportHits)),
                (l.kpNegatingHouses, hits(p.negate, p.negateHits)),
                if (p.subLordRetro)
                  ('${t.term('retrograde')}: ${t.planetAbbr(p.subLord!)}', note ? l.kpRetroDeniesHorary : l.kpRetroNatal),
                if (p.starLordRetro)
                  ('${t.term('retrograde')}: ${t.planetAbbr(p.subLordStar!)}', note ? l.kpStarRetroHorary : l.kpRetroNatal),
              ],
            ]),
            if (p.subLord == null) ...[const SizedBox(height: Space.s), Notice(l.kpNoRule, tone: Tone.neutral)],
            if (p.needsPlanet != null) ...[const SizedBox(height: Space.s), Notice(l.kpNeedsPlanet(t.planet(p.needsPlanet!)), tone: Tone.neutral)],
            SectionHeader(l.kpSources),
            KeyValueList([
              for (final c in p.citations)
                (switch (c.role) { 'support' => l.kpSupportingHouses, 'negate' => l.kpNegatingHouses, _ => l.kpRule },
                    '${bookIn(l, c.book)}, ${c.refs}${c.secondary ? ' · ${l.kpSecondary}' : ''}'),
            ]),
          ]),
        );
        final span = [
          OptionChip(label: l.kpSpan, value: years, items: {for (final y in [1, 3, 5, 10, 20]) y: l.kpYears(y)},
              onChanged: (v) => setState(() => years = v)),
          FilterChip(label: Text(l.kpRankByRp), selected: useRps, onSelected: (v) => setState(() => useRps = v)),
        ];
        // on a phone at large text the two controls are wider than the title bar: they go above the table instead
        final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 600;
        final timing = PanelFrame(
          title: l.kpTimingFrom(utDate(widget.cursorJd).substring(0, 10)),
          padding: EdgeInsets.zero,
          actions: narrow ? const [] : span,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (narrow)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, 0),
                child: Wrap(spacing: Space.m, runSpacing: Space.s, children: span),
              ),
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: KeyValueList([
                (l.kpEventSignificators,
                    Semantics(label: said(context, tm.significators), child: tokens(context, tm.significators))),
                if (useRps) (l.kpRpAtCursor, Semantics(label: said(context, tm.ruling), child: tokens(context, tm.ruling))),
              ]),
            ),
            if (tm.periods.isEmpty)
              EmptyState(l.kpNoPeriods)
            else
              DenseTable(
                columns: [
                  for (final d in ['maha', 'antar', 'pratyantar']) lordCol(context, t.dashaLevel(d)),
                  Col(l.kpFrom, numeric: true), Col(l.kpTo, numeric: true), if (useRps) Col(l.kpRpHits, numeric: true),
                ],
                rows: [
                  for (final w in tm.periods)
                    DenseRow(
                      [for (final x in w.lords) PlanetToken(x), dmy(DateTime.parse(w.start)), dmy(DateTime.parse(w.end)), if (useRps) '${w.rpHits}'],
                      semanticLabel: [said(context, w.lords), dmy(DateTime.parse(w.start)), dmy(DateTime.parse(w.end)),
                          if (useRps) '${l.kpRpHits} ${w.rpHits}'].join(', '),
                      onTap: widget.onCursor == null ? null : () => widget.onCursor!(w.startJd),
                    ),
                ],
              ),
          ]),
        );
        return panels([(2, promise), (3, timing)]);
      },
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [options, const SizedBox(height: Space.m), body]);
  }
}

/// The KP events with a rule (an author to judge by), by id.
final kpEventInfos = {for (final e in kpEvents().where((e) => e.authors.isNotEmpty)) e.id: e};

/// The events a horary question is most often about, first in the picker: job, marriage, health, money, property,
/// travel, children, litigation, education.
const commonEvents = [
  'service', 'marriage', 'recovery', 'money_gain', 'property_purchase', 'foreign_travel', 'children',
  'litigation_competition', 'education',
];

/// Asks which event a question is about: a search field, the common events first, then the rest by name. Sensitive
/// events only with their toggle (on when [current] is one). Null: cancelled.
Future<String?> pickKpEvent(BuildContext context, {String? current}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _EventPicker(current),
);

class _EventPicker extends StatefulWidget {
  const _EventPicker(this.current);
  final String? current;

  @override
  State<_EventPicker> createState() => _EventPickerState();
}

class _EventPickerState extends State<_EventPicker> {
  String query = '';
  late bool sensitive = kpEventInfos[widget.current]?.sensitive ?? false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    String name(KpEventInfo e) => e.secondary ? '${l.kpEventName(e.id)} (${l.kpSecondary})' : l.kpEventName(e.id);
    final q = query.trim().toLowerCase();
    final shown = [
      for (final e in kpEventInfos.values)
        if ((sensitive || !e.sensitive) && (q.isEmpty || name(e).toLowerCase().contains(q) || e.id.contains(q))) e,
    ];
    final common = [for (final id in commonEvents) ?shown.where((e) => e.id == id).firstOrNull];
    final rest = shown.where((e) => !commonEvents.contains(e.id)).toList()..sort((a, b) => name(a).compareTo(name(b)));
    Widget head(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.xs),
      child: Semantics(header: true, child: Text(s, style: tt.labelMedium)),
    );
    Widget tile(KpEventInfo e) => ListTile(
      title: Text(name(e)),
      selected: e.id == widget.current,
      trailing: e.id == widget.current ? const Icon(Icons.check) : null,
      onTap: () => Navigator.pop(context, e.id),
    );
    // a bottom sheet: up to 85 % of the height, clear of the system navigation bar and above the keyboard
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
              child: Text(l.v102vEventChoose, style: tt.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: TextField(
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.v102vEventSearch),
                onChanged: (s) => setState(() => query = s),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  label: Text(l.rulesSensitive),
                  selected: sensitive,
                  onSelected: (v) => setState(() => sensitive = v),
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (common.isNotEmpty && q.isEmpty) head(l.v102vEventCommon),
                  for (final e in common) tile(e),
                  if (rest.isNotEmpty && q.isEmpty) head(l.v102vEventAll),
                  for (final e in rest) tile(e),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(Space.s),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

/// The horary question's answer, large and in its colour on the प्रश्न tab: "Marriage: qualified", then one line of
/// why (the cusp's sub lord, the supporting and negating houses it signifies; a retrograde sub lord when it decides).
class HoraryAnswer extends StatelessWidget {
  const HoraryAnswer(this.event, this.promise, {super.key});
  final String event;
  final KpPromise promise;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final p = promise;
    final (word, tone, icon) = switch (p.verdict) {
      'yes' => (l.kpVerdictYes, Tone.good, Icons.check_circle_outline),
      'qualified' => (l.kpVerdictQualified, Tone.warn, Icons.help_outline),
      'no' => (l.kpVerdictNo, Tone.bad, Icons.cancel_outlined),
      _ => (l.kpVerdictUnknown, Tone.neutral, Icons.info_outline),
    };
    String hs(List<int> h) => h.isEmpty ? l.kpNone : h.join(', ');
    final why = p.subLord == null
        ? l.kpNoRule
        : p.subLordRetro
        ? '${t.term('retrograde')} ${t.planet(p.subLord!)}: ${l.kpRetroDeniesHorary}'
        : p.starLordRetro
        ? '${t.term('retrograde')} ${t.planet(p.subLordStar!)}: ${l.kpStarRetroHorary}'
        : l.uxvHoraryReason('${p.cusp}', t.planet(p.subLord!), hs(p.supportHits), hs(p.negateHits));
    return Semantics(
      liveRegion: true,
      container: true,
      label: '${l.kpEventName(event)}: $word${t.hindi ? '।' : '.'} $why', // Hindi ends a sentence with a danda
      excludeSemantics: true,
      child: Container(
        key: const ValueKey('horaryAnswer'),
        padding: const EdgeInsets.all(Space.l),
        decoration: BoxDecoration(
          color: tok.bg(tone),
          border: Border.all(color: tok.fg(tone)),
          borderRadius: BorderRadius.circular(Radii.control * 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: tok.fg(tone), size: 32),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l.kpEventName(event)}: $word',
                    style: tt.headlineSmall!.copyWith(color: tok.fg(tone), fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(why, style: tt.bodyMedium!.copyWith(color: tok.text)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
