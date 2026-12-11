/// "कुंडली समझें": one page that explains a chart in words, for a client and for the astrologer. Every astrological sentence on it is an existing cited text (content/phal through chartPhal, the
/// yoga rules through chartRules); the rest is data (names, dates, placements) and the page's own labels.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../settings/app_settings.dart';
import '../../settings/practice.dart' show PracticeMark;
import '../../shell/layout.dart' show ViewId;
import '../../src/rust/api/kundli.dart' show ChartDashaRow, PlanetRow;
import '../../src/rust/api/rules.dart';
import '../../ui/ui.dart';
import '../rules/labels.dart';
import '../rules/rules_browser.dart' show englishOnlyNotice;

/// What the page reads: the readings in full (the page cuts them after its filter), the yoga rules, Manglik.
class ExplainData {
  const ExplainData({required this.full, required this.rules, required this.manglik});
  final List<PhalGroup> full;
  final List<RuleItem> rules;

  /// None: the chart has no Mars.
  final ManglikInfo? manglik;
}

// --- Slots for texts being written and reviewed. Empty until they land; the page shows them when set.
typedef Bilingual = ({String en, String hi});

/// E1–E11, by section: 'who', 'dasha', 'dosha', 'yogas', 'now', 'areas'. Until then ⓘ shows the existing cited intro
/// where there is one (the dasha and gochar intros).
const explainers = <String, Bilingual>{};

/// H1–H60, one-line headlines: `lagna_N` (sign 0-11), `moon_N` (sign), `nk_N` (nakshatra 0-26), `maha_planet`.
const headlines = <String, Bilingual>{};

/// Y1–Y30, a plain result line per allow-listed yoga, by yoga id.
const yogaResults = <String, Bilingual>{};

/// The key yogas the page lists when present, in this order; at most five are shown.
const keyYogas = [
  'ruchaka', 'bhadra', 'hamsa', 'malavya', 'sasa', 'gajakesari', 'budha_aditya', 'sunapha', 'anapha', 'durudhara',
  'adhi', 'chandra_mangala', 'lakshmi', 'amala', 'pushkala', 'kalanidhi', 'saraswati', 'neecha_bhanga_sun',
  'neecha_bhanga_moon', 'neecha_bhanga_mars', 'neecha_bhanga_mercury', 'neecha_bhanga_jupiter', 'neecha_bhanga_venus',
  'neecha_bhanga_saturn', 'harsha', 'sarala', 'vimala', 'maha_parivartana',
];

/// Life areas and the content/phal topics in each. Not here: general, transit, timing, intro and longevity.
const areas = {
  'nature': ['personality', 'courage'],
  'career': ['career', 'status'],
  'wealth': ['wealth', 'gains', 'expenditure', 'property'],
  'family': ['marriage', 'family', 'children', 'siblings', 'home', 'relations', 'father'],
  'health': ['health'],
  'education': ['education'],
  'fortune': ['fortune', 'spirituality', 'dharma'],
};

/// PCPNDT: a reading that names a child's sex is never shown here, whatever its flags (content is being reworded).
final _childSex = RegExp(r'\b(sons?|daughters?)\b|पुत्र|बेटा|बेटी|कन्याओं|कन्या के जन्म|कन्या संतान', caseSensitive: false);

/// Whether the page may show [r]: no child-sex text ever; sensitive and longevity readings only with [sensitive].
bool showable(PhalReading r, {required bool sensitive}) =>
    !_childSex.hasMatch(r.text) &&
    !_childSex.hasMatch(r.textHi) &&
    (sensitive || (!r.sensitive && r.topic != 'longevity'));

int _bucket(PhalReading r) => switch (r.tone) { 'favourable' => 1, 'challenging' => 2, 'timing' => 3, _ => 0 };

/// The first two of each kind (general, supports, watch, timing), as the PDF summary cuts a heading. [rs] are the
/// showable ones, so "+n और" counts only what the sheet can show.
List<PhalReading> twoPerKind(List<PhalReading> rs) {
  final seen = <int, int>{};
  return [for (final r in rs) if ((seen[_bucket(r)] = (seen[_bucket(r)] ?? 0) + 1) <= 2) r];
}

/// Vimshottari lords of the nakshatras from Ashvini (BPHS 46).
const _starLords = ['ketu', 'venus', 'sun', 'moon', 'mars', 'rahu', 'jupiter', 'saturn', 'mercury'];

/// The page. [pro]: the astrologer's technical line under each item and links into the views ([open]); otherwise
/// that detail folds behind "विवरण". [client]: "ग्राहक को दिखाएँ" (light, large, no technical lines, sensitive off).
class ExplainView extends StatefulWidget {
  const ExplainView({
    super.key,
    required this.data,
    required this.date,
    this.dasha = const [],
    this.rows = const [],
    this.pro = true,
    this.client = false,
    this.settings,
    this.open,
    this.name = '',
    this.birth = '',
  });

  final ExplainData data;

  /// A date on the chart's clock (DD-MM-YYYY).
  final String Function(double jd) date;

  /// The running maha, antar and pratyantar (the shell's chart view), for the pratyantar's name and dates.
  final List<ChartDashaRow> dasha;

  /// The lagna, then Sun .. Ketu: degrees for the technical lines.
  final List<PlanetRow> rows;
  final bool pro, client;

  /// The practice mark in show-to-client.
  final AppSettings? settings;

  /// Opens a technical view of the chart (pro).
  final void Function(ViewId)? open;

  /// The client's name and birth line, shown in show-to-client.
  final String name, birth;

  @override
  State<ExplainView> createState() => _ExplainViewState();
}

class _ExplainViewState extends State<ExplainView> {
  bool _sensitive = false; // off by default on this page; forced off for a client
  String _area = 'nature';

  bool get _tech => widget.pro && !widget.client;
  bool get _sens => _sensitive && _tech;

  void _showClient() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ExplainView(
        data: widget.data,
        date: widget.date,
        dasha: widget.dasha,
        rows: widget.rows,
        pro: widget.pro,
        client: true,
        settings: widget.settings,
        name: widget.name,
        birth: widget.birth,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!widget.client) return _page(context);
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final mq = MediaQuery.of(context);
    // as Present mode (shell/present.dart): light, 1.5x the reader's text size
    return Theme(
      data: buildTheme(Brightness.light, hindi: hindi),
      child: MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(10) / 10 * 1.5)),
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
          child: Focus(autofocus: true, child: Builder(builder: _clientPage)),
        ),
      ),
    );
  }

  Widget _clientPage(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final s = widget.settings;
    return Scaffold(
      backgroundColor: tok.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(widget.name.isEmpty ? l.undTitle : widget.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('explainExit'),
            tooltip: l.shellExitPresent,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _page(context)),
          if (s != null && s.practiceName.isNotEmpty)
            PositionedDirectional(
              end: Space.m,
              bottom: Space.s,
              child: IgnorePointer(
                child: Opacity(
                  opacity: .8,
                  child: PracticeMark(s, size: 20, title: false, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: tok.muted)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _page(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final tok = context.tokens;
    _shownIds.clear();
    final top = <Widget>[
      if (widget.client && widget.birth.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: Text(widget.birth, style: tt.bodyMedium!.copyWith(color: tok.muted)),
        ),
      if (_tech)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.m),
          child: Wrap(
            spacing: Space.m,
            runSpacing: Space.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                key: const ValueKey('explainSensitive'),
                label: Text(l.rulesSensitive),
                selected: _sensitive,
                onSelected: (v) => setState(() => _sensitive = v),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('explainShowClient'),
                onPressed: _showClient,
                icon: const Icon(Icons.co_present_outlined, size: 18),
                label: Text(l.undShowClient),
              ),
            ],
          ),
        ),
    ];
    return SelectionArea(
      child: ListView(
        key: const ValueKey('explainList'),
        padding: EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, widget.client ? Space.xxl * 2 : Space.xxl),
        children: [
          // prose reads best at a measure of about 120 characters, also on a wide window
          for (final w in [...top, ..._sections(context), _footer(context)])
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: w),
            ),
        ],
      ),
    );
  }

  List<Widget> _sections(BuildContext context) => [
    _who(context),
    _dashaSection(context),
    _doshas(context),
    _yogas(context),
    _now(context),
    _areas(context),
  ];

  // --- building blocks ------------------------------------------------------------------------------------------

  Widget _section(BuildContext context, String id, String title, List<Widget> children, {PhalReading? intro}) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final hi = Terms.of(context).hindi;
    final ex = explainers[id];
    final info = ex != null ? (hi ? ex.hi : ex.en) : intro == null ? null : _txt(context, intro);
    return Padding(
      key: ValueKey('explain_$id'),
      padding: const EdgeInsets.only(bottom: Space.l),
      child: Material(
        color: tok.panel,
        shape: RoundedRectangleBorder(side: BorderSide(color: tok.line), borderRadius: BorderRadius.circular(Radii.panel)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.xl, Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: tt.titleMedium!.copyWith(color: tok.accent)),
                    ),
                  ),
                  if (info != null)
                    IconButton(
                      key: ValueKey('explainInfo_$id'),
                      tooltip: title,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.info_outline, color: tok.muted),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(title),
                          content: SingleChildScrollView(child: Text(info)),
                          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(L.of(ctx).close))],
                        ),
                      ),
                    ),
                ],
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  String _txt(BuildContext context, PhalReading r) => Terms.of(context).hindi && r.textHi.isNotEmpty ? r.textHi : r.text;

  /// A small grey line: the citations (hidden in show-to-client).
  Widget? _source(BuildContext context, Iterable<String> cites) {
    if (widget.client || cites.isEmpty) return null;
    final l = L.of(context);
    return Text(
      cites.map((c) => bookIn(l, c)).toSet().join(' · '),
      style: Theme.of(context).textTheme.labelSmall!.copyWith(color: context.tokens.muted),
    );
  }

  /// The technical detail: shown in pro, folded behind "विवरण" otherwise, left out for a client.
  Widget? _detail(BuildContext context, List<Widget> lines) {
    if (widget.client || lines.isEmpty) return null;
    final body = Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.bodySmall!.copyWith(color: context.tokens.muted),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
      ),
    );
    return widget.pro ? body : _Fold(label: L.of(context).undDetails, child: body);
  }

  Widget _link(BuildContext context, String label, ViewId v) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: ValueKey('explainLink_${v.name}'),
      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Space.s), visualDensity: VisualDensity.compact),
      onPressed: () => widget.open?.call(v),
      child: Text('$label ›'),
    ),
  );

  List<Widget> _links(BuildContext context, List<(String, ViewId)> ls) =>
      _tech && widget.open != null ? [for (final (s, v) in ls) _link(context, s, v)] : const [];

  /// One reading: its text, the source line, and why it applies (technical).
  Widget _reading(BuildContext context, PhalReading r) {
    final t = Terms.of(context);
    final why = t.hindi ? r.reasonHi : r.reason;
    return Padding(
      key: ValueKey(r.id),
      padding: const EdgeInsets.only(top: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_txt(context, r), style: Theme.of(context).textTheme.bodyMedium),
          ?_source(context, r.sources),
          if (why.isNotEmpty) ?_detail(context, [Text('${L.of(context).rulesPhalWhy} $why')]),
        ],
      ),
    );
  }

  /// "+n और": the rest of a list in a sheet.
  Widget? _more(BuildContext context, String title, List<PhalReading> all, int shown) {
    final n = all.length - shown;
    if (n <= 0) return null;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: TextButton(
        key: ValueKey('explainMore_$title'),
        onPressed: () => _sheet(context, title, all),
        child: Text('${L.of(context).undMore(n)} ›'),
      ),
    );
  }

  void _sheet(BuildContext context, String title, List<PhalReading> rs) {
    final mq = MediaQuery.of(context); // the client's larger text comes along
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => MediaQuery(
        data: mq,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          maxChildSize: .95,
          builder: (ctx, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xxl),
            children: [
              Text(title, style: Theme.of(ctx).textTheme.titleMedium),
              for (final r in rs) _reading(ctx, r),
            ],
          ),
        ),
      ),
    );
  }

  /// An item's heading: the label, the value, a status tag; the headline under it when written (H1–H60).
  Widget _head(BuildContext context, String label, String value, {String? headline, (String, Tone)? tag}) {
    final tt = Theme.of(context).textTheme;
    final tok = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.s,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    if (label.isNotEmpty) TextSpan(text: '$label  ', style: TextStyle(color: tok.muted)),
                    if (value.isNotEmpty) TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                style: tt.titleSmall,
              ),
              if (tag != null) StatusTag(tag.$1, tone: tag.$2),
            ],
          ),
          if (headline != null) Text(headline, style: tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String? _headline(BuildContext context, String key) {
    final h = headlines[key];
    return h == null ? null : (Terms.of(context).hindi ? h.hi : h.en);
  }

  // --- data -----------------------------------------------------------------------------------------------------

  List<PhalGroup> get _all => widget.data.full;

  PhalGroup? _g(List<PhalGroup> gs, bool Function(PhalGroup) test) => gs.where(test).firstOrNull;

  List<PhalReading> _ok(Iterable<PhalReading> rs) => [for (final r in rs) if (showable(r, sensitive: _sens)) r];

  PlanetRow? _row(String id) => widget.rows.where((p) => p.name == id).firstOrNull;

  String _deg(PlanetRow p) => dms(p.lon % 30, seconds: false);

  /// Readings of a heading at the summary cut, then "+n और" for the rest.
  List<Widget> _readings(BuildContext context, String title, PhalGroup g, [bool Function(PhalReading)? only]) {
    final all = _ok(g.readings.where((r) => only == null || only(r)));
    final shown = twoPerKind(all);
    return [for (final r in shown) _reading(context, r), ?_more(context, title, all, shown.length)];
  }

  /// Ids the first sections show: the life areas leave them out.
  final _shownIds = <String>{};

  // --- 1. आप कौन हैं ------------------------------------------------------------------------------------------------

  Widget _who(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final lagna = _g(_all, (g) => g.kind == 'lagna');
    final moon = _g(_all, (g) => g.kind == 'planet' && g.planet == 'moon');
    final nk = _g(_all, (g) => g.kind == 'nakshatra');
    final h1 = _g(_all, (g) => g.kind == 'house' && g.house == 1);
    bool moonSign(PhalReading r) => r.id.startsWith('phal_gr_moon_');
    _shownIds
      ..addAll([for (final g in [?lagna, ?nk]) ...twoPerKind(_ok(g.readings)).map((r) => r.id)])
      ..addAll([...twoPerKind(_ok([...?moon?.readings.where(moonSign)])).map((r) => r.id)]);
    final asc = _row('lagna'), mo = _row('moon');
    return _section(context, 'who', l.undWho, [
      if (lagna != null) ...[
        _head(context, l.lagna, t.sign(lagna.sign), headline: _headline(context, 'lagna_${lagna.sign}')),
        ?_detail(context, [
          if (asc != null) Text('${t.sign(asc.sign)} ${_deg(asc)}'),
          if (h1 != null) Text(l.undLagnaLord(t.planet(h1.planet), h1.lordHouse)),
        ]),
        ..._readings(context, '${l.lagna} ${t.sign(lagna.sign)}', lagna),
      ],
      if (moon != null) ...[
        _head(context, l.undMoonSign, t.sign(moon.sign), headline: _headline(context, 'moon_${moon.sign}')),
        ?_detail(context, [
          if (mo != null) Text(l.undPlaced(t.planet('moon'), t.sign(mo.sign), _deg(mo), moon.house)),
        ]),
        ..._readings(context, '${l.undMoonSign} ${t.sign(moon.sign)}', moon, moonSign),
      ],
      if (nk != null) ...[
        _head(context, l.nakshatra, '${t.nakshatraAt(nk.nakshatra)} (${l.pada} ${nk.pada})',
            headline: _headline(context, 'nk_${nk.nakshatra}')),
        ?_detail(context, [Text(l.undNakLord(t.planet(_starLords[nk.nakshatra % 9])))]),
        ..._readings(context, '${l.nakshatra} ${t.nakshatraAt(nk.nakshatra)}', nk),
      ],
    ]);
  }

  // --- 2. अभी की दशा ----------------------------------------------------------------------------------------------

  Widget _dashaSection(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final maha = _g(_all, (g) => g.kind == 'maha');
    final antar = _g(_all, (g) => g.kind == 'antar' && g.current);
    final next = _g(_all, (g) => g.kind == 'antar' && !g.current);
    final pd = widget.dasha.length > 2 ? widget.dasha[2] : null;
    if (maha == null) return _section(context, 'dasha', l.undDasha, [Text(l.outsideCycle)]);
    String level(String id) => t.dashaLevel(id);
    final chain = [maha.planet, ?antar?.planet, ?pd?.lord].map(t.planet).join(' › ');
    Widget period(String lvl, String lord, double end) =>
        Text('${level(lvl)}: ${t.planet(lord)} · ${l.shellUntil(widget.date(end))}', style: tt.bodyMedium);
    final nextLine = next == null ? null : _ok(next.readings).firstOrNull;
    return _section(context, 'dasha', l.undDasha, intro: maha.intro ?? antar?.intro, [
      Padding(
        padding: const EdgeInsets.only(top: Space.s),
        child: Text(chain, style: tt.titleLarge),
      ),
      const SizedBox(height: Space.s),
      period('maha', maha.planet, maha.endJd),
      if (antar != null) period('antar', antar.planet, antar.endJd),
      if (pd != null) period('pratyantar', pd.lord, pd.endJd),
      _head(context, level('maha'), t.planet(maha.planet), headline: _headline(context, 'maha_${maha.planet}')),
      ..._readings(context, '${level('maha')} ${t.planet(maha.planet)}', maha),
      if (antar != null) ...[
        _head(context, level('antar'), '${t.planet(maha.planet)} › ${t.planet(antar.planet)}'),
        ..._readings(context, '${level('antar')} ${t.planet(antar.planet)}', antar),
      ],
      if (next != null) ...[
        _head(context, l.undNext(widget.date(next.startJd), '${t.planet(next.maha)} › ${t.planet(next.planet)}'), ''),
        if (nextLine != null) _reading(context, nextLine),
      ],
      ..._links(context, [(l.undDashaTable, ViewId.dasha)]),
    ]);
  }

  // --- 3. दोष -----------------------------------------------------------------------------------------------------

  RuleItem? _rule(String id) => widget.data.rules.where((r) => r.id == id).firstOrNull;

  Widget _doshas(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final hi = t.hindi;
    final present = (l.undPresent, Tone.warn), absent = (l.undAbsent, Tone.good), cancelled = (l.undCancelled, Tone.good);
    String status(RuleItem r) => r.status == RuleStatus.fired ? l.undPresent : l.undAbsent;
    List<String> cites(RuleItem r) => [for (final s in r.sources) '${bookOf(s)} ${refOf(s)}'];
    Widget line(String s) => Padding(padding: const EdgeInsets.only(top: Space.xs), child: Text(s, style: tt.bodyMedium));
    final rows = <(bool, List<Widget>)>[]; // (present, widgets)

    // Manglik: BPHS 80.47 from the lagna is the verdict; the reading without the lagna is a technical note
    final m = widget.data.manglik;
    final mars = _g(_all, (g) => g.kind == 'planet' && g.planet == 'mars');
    final ma = _row('mars');
    // BPHS 80.47: a benefic's aspect or conjunction relieves the dosha; the tag and the line say "relieved" alike
    final mTag = m == null ? absent : m.present ? present : m.inHouses ? (l.rfRelieved, Tone.good) : absent;
    String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
    rows.add((m?.present ?? false, [
      _head(context, l.v102dManglik, '', tag: mTag),
      line(cap(m == null
          ? l.rulesManglikNoMars
          : m.present
              ? l.rulesManglikYes(m.house)
              : m.inHouses
                  ? l.rulesManglikRelieved(m.house, m.beneficRelief.map((p) => byEn(t, G.graha, p)).join(', '))
                  : l.rulesManglikNo(m.house))),
      // its cancellation in matching (BPHS 80.49) under the verdict when present, not folded
      if (m?.present ?? false) line('${l.matchmaking}: ${l.rulesManglikBoth}'),
      ?_source(context, ['Brihat Parashara Hora Shastra 80.47']),
      ?_detail(context, [
        if (ma != null && mars != null) Text(l.undPlaced(t.planet('mars'), t.sign(ma.sign), _deg(ma), mars.house)),
        if (m != null) Text('${l.rulesManglikVariant}: ${m.variantNoLagna ? l.undPresent : l.undAbsent}'),
        if (!(m?.present ?? false)) Text('${l.matchmaking}: ${l.rulesManglikBoth}'),
      ]),
      ..._links(context, [(l.matchmaking, ViewId.match)]),
    ]));

    // Kemadruma and its cancellation
    final k = _rule('kemadruma'), kb = _rule('kemadruma_bhanga'), bk = _rule('bphs_kemadruma');
    if (k != null) {
      final on = k.status == RuleStatus.fired;
      final broken = on && kb?.status == RuleStatus.fired;
      rows.add((on && !broken, [
        _head(context, ruleTitle(l, k, hi), '', tag: !on ? absent : broken ? cancelled : present),
        line(ruleText(k, hi)),
        if (broken) line('${l.undCancellation}: ${ruleText(kb!, hi)}'),
        ?_source(context, [...cites(k), if (broken) ...cites(kb!)]),
        ?_detail(context, [if (bk != null) Text('${ruleTitle(l, bk, hi)}: ${status(bk)}')]),
        ..._links(context, [(l.yogas, ViewId.yogas)]),
      ]));
    }

    // Kala Sarpa: modern, and our own source says it is not classical
    final ks = _rule('kala_sarpa');
    if (ks != null) {
      final on = ks.status == RuleStatus.fired;
      rows.add((on, [
        _head(context, ruleTitle(l, ks, hi), '', tag: on ? (l.undPresent, Tone.neutral) : absent),
        Text(l.undModernBelief, style: tt.bodySmall!.copyWith(fontStyle: FontStyle.italic, color: context.tokens.muted)),
        line(ruleText(ks, hi)),
        ?_source(context, cites(ks)),
      ]));
    }

    // Sade Sati / dhaiya: Saturn's sign from the natal Moon now, with the existing note
    final sat = _g(_all, (g) => g.kind == 'gochar' && g.planet == 'saturn');
    if (sat != null) {
      final h = sat.house;
      final phase = const {12: 1, 1: 2, 2: 3}[h];
      final dhaiya = h == 4 || h == 8;
      final note = _ok(sat.readings.where((r) => r.id == 'phal_go_saturn_sadesati' || r.id == 'phal_go_saturn_dhaiya'));
      final where = l.undFromMoon(t.planet('saturn'), h, t.sign(sat.sign));
      final until = sat.endJd > 0 ? ' · ${l.shellUntil(widget.date(sat.endJd))}' : '';
      rows.add((phase != null || dhaiya, [
        _head(context, '${l.timeSadeSati} / ${l.undDhaiya}', '', tag: phase != null || dhaiya ? present : absent),
        line(switch (phase) {
          1 => l.timeSadeSati1,
          2 => l.timeSadeSati2,
          3 => l.timeSadeSati3,
          _ => dhaiya ? '${l.undDhaiya}: $where' : where,
        }),
        if (phase != null || dhaiya) line('$where$until'),
        for (final r in note) _reading(context, r),
        ..._links(context, [(l.transit, ViewId.transit)]),
      ]));
    }
    // the ones present first (the reader looks for them); a calm line when there are none
    final ordered = _tech ? rows : [...rows.where((r) => r.$1), ...rows.where((r) => !r.$1)];
    return _section(context, 'dosha', l.undDoshas, [
      if (!rows.any((r) => r.$1))
        Padding(padding: const EdgeInsets.only(top: Space.s), child: Text(l.undNoDosha, style: tt.bodyMedium)),
      for (final r in ordered) ...r.$2,
    ]);
  }

  // --- 4. प्रमुख योग -------------------------------------------------------------------------------------------------

  Widget _yogas(BuildContext context) {
    final l = L.of(context);
    final hi = Terms.of(context).hindi;
    final tt = Theme.of(context).textTheme;
    final fired = [for (final r in widget.data.rules) if (!r.reading && r.status == RuleStatus.fired && (_sens || !r.sensitive)) r];
    final key = [
      for (final id in keyYogas)
        ?fired.where((r) => r.id == id && !r.sensitive).firstOrNull,
    ].take(5);
    return _section(context, 'yogas', l.undYogas, [
      if (key.isEmpty) Padding(padding: const EdgeInsets.only(top: Space.s), child: Text(l.undNoYoga, style: tt.bodyMedium)),
      for (final r in key) ...[
        _head(context, ruleTitle(l, r, hi), '', tag: r.classical ? null : (l.undModern, Tone.neutral)),
        if (yogaResults[r.id] case final y?) Text(hi ? y.hi : y.en, style: tt.bodyMedium),
        ?_source(context, [for (final s in r.sources) '${bookOf(s)} ${refOf(s)}']),
        ?_detail(context, [Text(ruleText(r, hi))]),
      ],
      ..._links(context, [(l.undAllYogas(fired.length), ViewId.yogas)]),
    ]);
  }

  // --- 5. अभी क्या चल रहा है ----------------------------------------------------------------------------------------

  Widget _now(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final maha = _g(_all, (g) => g.kind == 'maha');
    final antar = _g(_all, (g) => g.kind == 'antar' && g.current);
    final pd = widget.dasha.length > 2 ? widget.dasha[2] : null;
    final go = [for (final p in ['saturn', 'jupiter']) ?_g(_all, (g) => g.kind == 'gochar' && g.planet == p)];
    return _section(context, 'now', l.undNow, intro: _g(_all, (g) => g.kind == 'gochar')?.intro, [
      if (maha != null)
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: Text(
            '${[maha.planet, ?antar?.planet, ?pd?.lord].map(t.planet).join(' › ')} · '
            '${l.shellUntil(widget.date(pd?.endJd ?? antar?.endJd ?? maha.endJd))}',
            style: tt.bodyMedium,
          ),
        ),
      for (final g in go) ...[
        _head(context, '', '${l.undFromMoon(t.planet(g.planet), g.house, t.sign(g.sign))}'
            '${g.endJd > 0 ? ' · ${l.shellUntil(widget.date(g.endJd))}' : ''}'),
        // Sade Sati and dhaiya are under दोष
        ..._readings(context, t.planet(g.planet), g,
            (r) => r.id != 'phal_go_saturn_sadesati' && r.id != 'phal_go_saturn_dhaiya'),
      ],
      ..._links(context, [(l.transit, ViewId.transit)]),
    ]);
  }

  // --- 6. जीवन के क्षेत्र --------------------------------------------------------------------------------------------

  String _areaName(L l, String a) => switch (a) {
    'nature' => l.undAreaNature,
    'career' => l.undAreaCareer,
    'wealth' => l.undAreaWealth,
    'family' => l.undAreaFamily,
    'health' => l.undAreaHealth,
    'education' => l.undAreaEducation,
    _ => l.undAreaFortune,
  };

  /// An area's natal readings (lagna, nakshatra, planets, houses) not shown above.
  List<PhalReading> _inArea(List<PhalGroup> gs, String a) => _ok([
    for (final g in gs)
      if (const {'lagna', 'nakshatra', 'planet', 'house'}.contains(g.kind))
        for (final r in g.readings)
          if (areas[a]!.contains(r.topic) && !_shownIds.contains(r.id)) r,
  ]);

  Widget _areas(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final all = _inArea(_all, _area);
    final shown = twoPerKind(all)..sort((a, b) => _bucket(a) - _bucket(b));
    return _section(context, 'areas', l.undAreas, [
      const SizedBox(height: Space.s),
      Wrap(
        spacing: Space.s,
        runSpacing: Space.s,
        children: [
          for (final a in areas.keys)
            ChoiceChip(
              key: ValueKey('explainArea_$a'),
              label: Text(_areaName(l, a)),
              selected: a == _area,
              onSelected: (_) => setState(() => _area = a),
            ),
        ],
      ),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.only(top: Space.m), child: Text(l.rulesPhalNone, style: tt.bodyMedium)),
      for (final r in shown) _reading(context, r),
      if (_area == 'health') Padding(padding: const EdgeInsets.only(top: Space.m), child: Text(l.undHealthNote, style: tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600))),
      ?_more(context, _areaName(l, _area), all, shown.length),
    ]);
  }

  Widget _footer(BuildContext context) {
    final tok = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: Space.s),
                child: Icon(Icons.info_outline, size: 16, color: tok.muted),
              ),
              Expanded(
                child: Text(
                  L.of(context).undDisclaimer,
                  key: const ValueKey('explainDisclaimer'),
                  style: Theme.of(context).textTheme.bodySmall!.copyWith(color: tok.muted),
                ),
              ),
            ],
          ),
          // the Hindi is a draft until reviewed: one small line (always visible in the app)
          ?englishOnlyNotice(context),
        ],
      ),
    );
  }
}

/// Folded detail for the casual reader: "विवरण ▾" opens it.
class _Fold extends StatefulWidget {
  const _Fold({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  bool open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextButton.icon(
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: Space.s), visualDensity: VisualDensity.compact),
        onPressed: () => setState(() => open = !open),
        icon: Icon(open ? Icons.expand_less : Icons.expand_more, size: 18),
        label: Text(widget.label),
      ),
      if (open) widget.child,
    ],
  );
}
