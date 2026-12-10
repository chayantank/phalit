import 'package:material_ui/material_ui.dart';

import '../../charts/kundli_chart.dart';
import '../../data/db.dart' show ChartDb, ChartRecord, HoraryEntry, placeTextOf;
import '../../l10n/app_localizations.dart';
import '../../src/rust/api/kp.dart';
import '../../ui/ui.dart';
import 'kp_cusps.dart';
import 'kp_ephemeris.dart';
import 'kp_panels.dart';
import '../time/time_common.dart' show dateOfJd, jdOf, liveCursor;
import 'kp_promise.dart';

/// The events offered as chips under the horary number (the rest under "More…").
final quickEvents = commonEvents.take(7).toList();

/// The client id of horary questions asked without a client chart (from the Now chart): `horary.client_id` is free
/// text, so they are logged together under this one.
const standaloneQuestions = '';

/// The KP workbench: Placidus always; ayanamsa KP New (default), KP Old or
/// Lahiri, picked in the view; the node from the chart's profile ([trueNode]).
/// Input: the chart's UT Julian day and place, and the time cursor (ruling planets, timing start, horary moment).
/// First tab: ruling planets (live with the cursor), cusps, planets and house significators on one screen.
class KpView extends StatefulWidget {
  const KpView({super.key, required this.jdUt, required this.lat, required this.lon, required this.cursorJd,
      this.style = ChartStyle.north, this.onCursor, this.initialTab = 0, this.trueNode = false, this.db, this.clientId,
      this.horaryRecord, this.pickHoraryPlace, this.clock = DateTime.now});
  final double jdUt, lat, lon, cursorJd;
  final ChartStyle style;
  final bool trueNode;

  /// A timing period was picked, or ↻ (now) pressed: move the time cursor there.
  final ValueChanged<double>? onCursor;
  final int initialTab;

  /// Where horary questions are saved and listed, for the chart [clientId] ([standaloneQuestions]: none); null: no log.
  final ChartDb? db;
  final String? clientId;

  /// The horary chart for a moment at the judging place (its lat/lon are used); null: the chart's place, not saved.
  final ChartRecord Function(double jdUt)? horaryRecord;

  /// Asks for another place to judge new questions at: the horary chart builder for it, or null (cancelled).
  final Future<ChartRecord Function(double jdUt)?> Function(BuildContext context)? pickHoraryPlace;

  /// The time now (tests fix it): a new question's moment is the time of asking, not the time cursor's.
  final DateTime Function() clock;

  @override
  State<KpView> createState() => _KpViewState();
}

class _KpViewState extends State<KpView> {
  String nodeRule = 'ksk', aspectMode = 'sign', rpOrder = 'ksk', sunrise = 'crc', ayanamsa = 'kp_new';
  bool level5 = false;
  final horaryText = TextEditingController(), questionText = TextEditingController();
  int horary = 0;
  HoraryEntry? opened; // a saved question reopened: its moment, place, event and author
  double? asked; // a new question's moment (UT JD): stamped when it is entered, again on save unless [askedSet]
  bool askedSet = false; // the user picked the moment: saving keeps it
  (String, String, KpPromise)? verdict; // the horary promise shown: event, author, judgment (the answer banner)
  String? event; // what the question is about (its verdict is judged for it); null: not chosen yet
  ChartRecord Function(double jdUt)? placeOverride; // new questions judged at a place the user picked
  ChartRecord Function(double jdUt)? get recordAt => placeOverride ?? widget.horaryRecord;

  @override
  void dispose() {
    horaryText.dispose();
    questionText.dispose();
    super.dispose();
  }

  KpInput input({int horary = 0, double? jd, double? lat, double? lon}) => KpInput(jdUt: jd ?? widget.jdUt,
      lat: lat ?? widget.lat, lon: lon ?? widget.lon, horary: horary, nodeRule: nodeRule, aspectMode: aspectMode,
      level5: level5, ayanamsa: ayanamsa, trueNode: widget.trueNode);

  Widget page(List<Widget> children) => ColoredBox(
        color: context.tokens.canvas,
        child: SingleChildScrollView(padding: scrollPad(context), child: stack(children)),
      );

  Map<String, String> ayanamsas(L l) =>
      {'kp_new': l.shellAyanamsaKpNew, 'kp_old': l.shellAyanamsaKpOld, 'lahiri': l.shellAyanamsaLahiri};

  String nodeName(L l) => widget.trueNode ? l.shellNodeTrue : l.shellNodeMean;

  /// The KP settings: houses (locked), node (the chart profile's) and the seven the user picks.
  List<Widget> settings(L l, String aya, void Function(VoidCallback) set) => [
    // KP New (Balachandran) and KP Old (Lang) are the KP ayanamsas with a published formula; Lahiri for those who use it
    OptionChip(label: '${l.ayanamsa} $aya', value: ayanamsa, items: ayanamsas(l), onChanged: (v) => set(() => ayanamsa = v)),
    LockedChip('${l.houses} ${l.shellHousesPlacidus}'),
    LockedChip('${l.node} ${nodeName(l)}', tip: l.kpNodeFromProfile),
    OptionChip(label: l.kpRpOrder, value: rpOrder, items: {'ksk': l.kpKsk, 'popular': l.kpPopular},
        onChanged: (v) => set(() => rpOrder = v)),
    OptionChip(label: l.kpNodeRule, value: nodeRule, items: {'ksk': l.kpKsk, 'all': l.kpNodeAll, 'sign': l.kpNodeSign},
        onChanged: (v) => set(() => nodeRule = v)),
    OptionChip(label: l.kpAspects, value: aspectMode, items: {'sign': l.kpAspectSign, 'orb': l.kpAspectOrb},
        onChanged: (v) => set(() => aspectMode = v)),
    FilterChip(label: Text(l.kpLevel5Toggle), selected: level5, onSelected: (v) => set(() => level5 = v)),
    OptionChip(label: l.sunrise, value: sunrise,
        items: {for (final s in ['crc', 'hindu', 'astronomical']) s: kpSunriseLabel(l, s)},
        onChanged: (v) => set(() => sunrise = v)),
  ];

  Widget hero(L l, String aya, {double? jd, double? lat, double? lon}) {
    final now = widget.onCursor;
    // the chips folded into one muted line; ⚙ opens them all
    final line = [
      '${ayanamsas(l)[ayanamsa]} $aya', l.shellHousesPlacidus, '${l.node} ${nodeName(l)}',
      '${l.kpRpOrder} ${rpOrder == 'ksk' ? l.kpKsk : l.kpPopular}', if (level5) l.kpLevel5Toggle,
    ].join(' · ');
    // at the time cursor, following the clock a minute at a time while it does (no rebuild of the view)
    Widget at(double cursorJd) => KpRulingHero(
      // a phone: one line, the full card a tap away (it took 40 % of the first screen)
      compact: MediaQuery.sizeOf(context).width < 600,
      jdUt: jd ?? cursorJd, lat: lat ?? widget.lat, lon: lon ?? widget.lon, order: rpOrder,
      aspectMode: aspectMode, sunrise: sunrise, ayanamsa: ayanamsa, trueNode: widget.trueNode,
      onNow: now == null || jd != null ? null : () => now(jdOf(DateTime.now())),
      below: [
        Row(children: [
          Flexible(child: Text(line, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: context.tokens.muted))),
          IconButton(
            tooltip: l.settings,
            icon: const Icon(Icons.settings_outlined, size: 18),
            visualDensity: VisualDensity.compact,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => StatefulBuilder(
                builder: (context, redraw) => AlertDialog(
                  title: Text(l.settings),
                  content: Wrap(spacing: Space.m, runSpacing: Space.m, children: settings(l, aya, (f) {
                    setState(f);
                    redraw(() {});
                  })),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(MaterialLocalizations.of(context).closeButtonLabel),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ],
    );
    // one widget type whatever [jd]: a type change here would rebuild the form under it and drop its focus
    return ValueListenableBuilder(
      valueListenable: liveCursor,
      builder: (_, live, _) => at(live == null ? widget.cursorJd : jdOf(live)),
    );
  }

  Widget promise(KpInput i) =>
      KpPromisePanel(input: i, cursorJd: widget.cursorJd, rpOrder: rpOrder, sunrise: sunrise, onCursor: widget.onCursor);

  /// The horary question's promise: always for its own [event], never the वचन tab's or a default one.
  Widget horaryPromise(KpInput i, String event, HoraryEntry? from, bool log) => KpPromisePanel(
      key: ValueKey('${from?.chartId} $event'), input: i, cursorJd: widget.cursorJd, rpOrder: rpOrder, sunrise: sunrise,
      onCursor: widget.onCursor, event: event, author: from?.event == event ? from?.author : null, fixedEvent: true,
      onVerdict: (e, a, p) => judged(e, a, p, log: log));

  /// The panel judged the question: the answer banner shows it (redrawn after the panel's build when it changed), and
  /// a saved one keeps its event's verdict (and the author picked) in the log.
  void judged(String e, String a, KpPromise p, {bool log = true}) {
    // by value: the promise's house lists compare by identity
    String key((String, String, KpPromise)? x) => x == null
        ? ''
        : [x.$1, x.$2, x.$3.verdict, x.$3.subLord, x.$3.supportHits, x.$3.negateHits, x.$3.subLordRetro,
            x.$3.starLordRetro].join('|');
    final was = key(verdict);
    verdict = (e, a, p);
    if (was != key(verdict)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    final v = p.verdict;
    final o = opened;
    if (!log) return;
    if (o == null || o.event != e || (o.author == a && o.verdict == v)) return;
    widget.db!.setHoraryEvent(o.chartId, e, a, v);
    // told during the panel's build: the log redraws after it
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => opened = reload(o.chartId));
    });
  }

  HoraryEntry reload(String chartId) => widget.db!.horaryFor(widget.clientId!).firstWhere((x) => x.chartId == chartId);

  /// The user picked what the question is about from the full list (with search).
  Future<void> chooseEvent() async {
    // the sheet gives focus back to the question field on close: its keyboard would cover Save
    FocusManager.instance.primaryFocus?.unfocus();
    final e = await pickKpEvent(context, current: event);
    FocusManager.instance.primaryFocus?.unfocus();
    if (e == null || !mounted) return;
    setEvent(e);
  }

  /// The question is about [e]; a saved question keeps it (judged again by its panel).
  void setEvent(String e) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      event = e;
      stamp();
      final o = opened;
      if (o != null && o.event != e) {
        widget.db!.setHoraryEvent(o.chartId, e, null, null);
        opened = reload(o.chartId);
      }
    });
  }

  /// Opens a saved question (or, with null, starts a new one at the cursor).
  void reopen(HoraryEntry? h) => setState(() {
    opened = h;
    asked = null;
    askedSet = false;
    horary = h?.number ?? 0;
    event = h?.event;
    horaryText.text = h == null ? '' : '${h.number}';
    questionText.text = h?.question ?? '';
  });

  double now() => jdOf(widget.clock().toUtc());

  /// The question was entered or edited: its moment is now, the first time (or always, until the user sets one).
  void stamp() {
    if (opened == null && !askedSet) asked ??= now();
  }

  /// Lets the user set the moment of asking (a question asked earlier by phone): date, then time, in the home zone.
  Future<void> pickMoment(double jd) async {
    final utc = dateOfJd(jd);
    final local = atHome(utc).local;
    final offset = local.difference(utc);
    final d = await showDatePicker(context: context, initialDate: local, firstDate: DateTime(1900),
        lastDate: DateTime(2200));
    if (d == null || !mounted) return;
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay(hour: local.hour, minute: local.minute));
    if (tm == null || !mounted) return;
    setState(() {
      asked = jdOf(DateTime.utc(d.year, d.month, d.day, tm.hour, tm.minute).subtract(offset));
      askedSet = true;
    });
  }

  void saveHorary() {
    if (!askedSet) asked = now(); // the time of asking is when it is saved, if the user set none
    final jd = asked!;
    // the verdict shown, if it is this event's; the saved question's panel judges it again at the saved moment
    final v = event != null && verdict?.$1 == event ? (verdict!.$1, verdict!.$2, verdict!.$3.verdict) : null;
    final q = questionText.text.trim();
    // a horary chart in the folder Horary (stored data, English); its name is the user's, in the UI language
    final c = ChartRecord.fromJson(recordAt!(jd).toJson()
      ..['name'] = '${L.of(context).v102vHoraryName(horary)}${q.isEmpty ? '' : ': $q'}'
      ..['folder'] = 'Horary');
    final h = HoraryEntry(clientId: widget.clientId!, number: horary, question: q, event: event, author: v?.$2,
        verdict: v?.$3);
    widget.db!.saveHorary(c, h);
    setState(() => opened = reload(c.id)); // the "saved question of ..." tag confirms it
  }

  Widget horaryTab(L l, String aya) {
    final o = opened;
    final jd = o?.jdUt ?? asked ?? widget.cursorJd; // a new question: the time it was entered
    final rec = o == null ? recordAt?.call(jd) : null;
    final (lat, lon) = o != null ? (o.lat, o.lon) : rec != null ? (rec.lat, rec.lon) : (widget.lat, widget.lon);
    // the place in the UI language (the saved chart's, or the one a new question is judged at)
    final placed = o != null ? widget.db?.get(o.chartId) : rec;
    final place = placed == null ? o?.placeName : placeTextOf(Terms.of(context), placed).split(',').first;
    final i = input(horary: horary, jd: jd, lat: lat, lon: lon);
    final canSave = widget.db != null && widget.clientId != null && widget.horaryRecord != null;
    final log = canSave ? widget.db!.horaryFor(widget.clientId!) : const <HoraryEntry>[];
    String verdictText(String? v) => switch (v) {
      'yes' => l.kpVerdictYes,
      'qualified' => l.kpVerdictQualified,
      'no' => l.kpVerdictNo,
      null => '–',
      _ => l.kpVerdictUnknown,
    };
    // "Service: qualified"; a question without its event asks for one rather than show another event's verdict
    String judgment(HoraryEntry h) =>
        h.event == null ? l.v102vEventChoose : '${l.kpEventName(h.event!)}: ${verdictText(h.verdict)}';
    return page([
      hero(l, aya, jd: o?.jdUt ?? asked, lat: lat, lon: lon), // ruling planets at the judgment's moment and place
      Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 240,
          child: TextField(
            controller: horaryText,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l.kpHoraryNumber,
              errorText: horaryText.text.isEmpty || horary > 0 ? null : l.kpHoraryError,
            ),
            onChanged: (s) => setState(() {
              stamp();
              final n = int.tryParse(s.trim()) ?? 0;
              horary = n >= 1 && n <= 249 ? n : 0;
            }),
          ),
        ),
        if (canSave)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: TextField(
              controller: questionText,
              decoration: InputDecoration(labelText: l.kpHoraryQuestion),
              onChanged: (_) => setState(stamp),
            ),
          ),
      ]),
      // what the question is about (the verdict is judged for this event only): the common events one tap away
      Wrap(spacing: Space.s, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
        // one label either way: a picked chip must not move the others
        Text(l.v102vEventChoose, style: Theme.of(context).textTheme.labelLarge),
        for (final id in [...quickEvents, if (event != null && !quickEvents.contains(event)) event!])
          if (kpEventInfos.containsKey(id))
            ChoiceChip(
              key: ValueKey('event $id'),
              label: Text(l.kpEventName(id)),
              selected: event == id,
              onSelected: (_) => setEvent(id),
            ),
        ActionChip(
          key: const ValueKey('horaryEvent'),
          avatar: const Icon(Icons.search, size: 16),
          label: Text(l.uxvEventMore),
          onPressed: chooseEvent,
        ),
      ]),
      // the answer, large, where the question is asked; its reasons and timing are further down
      if (horary > 0 && event != null && verdict?.$1 == event) HoraryAnswer(event!, verdict!.$3),
      Wrap(spacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(place == null ? l.kpHoraryMoment(utDate(jd)) : l.kpHoraryMomentAt(utDate(jd), place),
            style: Theme.of(context).textTheme.labelSmall),
        // a new question's moment stays editable: now again, or a moment the user picks
        if (o == null) ...[
          TextButton.icon(
            onPressed: () => setState(() {
              asked = now();
              askedSet = true;
            }),
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(l.horaryMomentNow),
          ),
          TextButton.icon(
            onPressed: () => pickMoment(jd),
            icon: const Icon(Icons.edit_calendar_outlined, size: 18),
            label: Text(l.horaryMomentChange),
          ),
          if (widget.pickHoraryPlace != null)
            TextButton.icon(
              onPressed: () async {
                final r = await widget.pickHoraryPlace!(context);
                if (r != null && mounted) setState(() => placeOverride = r);
              },
              icon: const Icon(Icons.place_outlined, size: 18),
              label: Text(l.v102vHoraryPlaceChange),
            ),
        ],
      ]),
      if (o == null) Text(l.horaryMomentNote, style: Theme.of(context).textTheme.labelSmall),
      if (canSave)
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (o == null)
            FilledButton.icon(
              onPressed: horary > 0 ? saveHorary : null,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text(l.kpHorarySave),
            )
          else ...[
            StatusTag(l.kpHorarySavedOn(utDate(o.jdUt)), tone: Tone.neutral),
            OutlinedButton.icon(
              onPressed: () => reopen(null),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l.kpHoraryNew),
            ),
          ],
        ]),
      // the chart's past questions under the entry, before the judgment: one tap reopens one
      if (canSave)
        PanelFrame(
          // standalone questions (the Now chart's) belong to no chart
          title: widget.clientId == standaloneQuestions ? l.chart11HoraryLogStandalone : l.kpHoraryLog,
          padding: EdgeInsets.zero,
          child: log.isEmpty
              ? Padding(padding: const EdgeInsets.all(Space.m), child: Text(widget.clientId == standaloneQuestions ? l.chart11HoraryLogStandaloneEmpty : l.kpHoraryLogEmpty))
              : DenseTable(
                  columns: [
                    Col(l.date),
                    Col(l.kpHoraryNo, numeric: true),
                    Col(l.kpHoraryQuestion, fill: true),
                    Col(l.kpVerdict, priority: 1),
                  ],
                  rows: [
                    for (final h in log)
                      DenseRow(
                        [
                          utDate(h.jdUt),
                          '${h.number}',
                          h.question.isEmpty ? '–' : h.question,
                          judgment(h),
                        ],
                        selected: h.chartId == o?.chartId,
                        onTap: () => reopen(h),
                        semanticLabel: '${utDate(h.jdUt)}, ${l.kpHorary} ${h.number}, ${h.question}, '
                            '${judgment(h)}${Terms.of(context).hindi ? '।' : '.'} ${l.kpHoraryOpen}',
                      ),
                  ],
                ),
        ),
      if (horary > 0) ...[
        KpBoard(input: i, style: widget.style),
        if (event case final e?)
          horaryPromise(i, e, o, canSave)
        else
          Notice(l.v102vEventNeeded, tone: Tone.neutral),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final natal = input();
    String aya;
    try {
      aya = dms(kpChart(input: natal).ayanamsa); // below 30°, so the in-sign format is the full value
    } catch (_) {
      aya = ''; // the panels show the error
    }
    return DefaultTabController(
      length: 5,
      initialIndex: widget.initialTab,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
          // a long Hindi label at 200 % text is wider than a 360 dp phone: cap it and ellipsize, full text in the tooltip
            // a phone: short labels, so all five show and none is cut to a letter; the full name in the tooltip
          for (final (s, short) in [
            (l.kpTabOverview, l.uxvKpTabChart),
            (l.kpTabCuspSubLords, l.uxvKpTabCusps),
            (l.kpTabPromise, l.uxvKpTabPromise),
            (l.kpHorary, l.kpHorary),
            (l.kpTabEphemeris, l.uxvKpTabTable),
          ])
            Tab(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
                child: Tooltip(
                  message: s,
                  child: Text(MediaQuery.sizeOf(context).width < 600 ? short : s, maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
        ]),
        Expanded(
          child: TabBarView(children: [
            page([hero(l, aya), KpBoard(input: natal, style: widget.style)]),
            page([KpCuspSubLords(input: natal)]),
            page([hero(l, aya), promise(natal)]),
            horaryTab(l, aya),
            ColoredBox(
              color: context.tokens.canvas,
              child: KpEphemeris(cursorJd: widget.cursorJd, lat: widget.lat, lon: widget.lon, ayanamsa: ayanamsa,
                  trueNode: widget.trueNode),
            ),
          ]),
        ),
      ]),
    );
  }
}
