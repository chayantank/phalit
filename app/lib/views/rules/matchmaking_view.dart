import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/profiles.dart' show optionLabel;
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import '../kp/kp_panels.dart' show caption, panels, stack;
import 'labels.dart';

const ayanamsas = ['lahiri', 'kp_new', 'kp_old'];

/// K1–K8: a plain line per koota for सामान्य's matching, by koota id ('varna' … 'nadi'). Empty until the reviewed
/// texts land (each re-says its cited table entry, MC 6.x); the row shows its line when set.
const kootaLines = <String, ({String en, String hi})>{};

/// The partner for a match: a type-ahead over the chart database (`charts`: id -> name), for the shell's match pane.
class MatchPartnerPicker extends StatelessWidget {
  const MatchPartnerPicker({super.key, required this.charts, required this.value, required this.onChanged});
  final Map<String, String> charts;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return SizedBox(
      width: 280,
      child: Autocomplete<MapEntry<String, String>>(
        key: ValueKey(value), // a new pick from outside resets the field text
        initialValue: TextEditingValue(text: charts[value] ?? ''),
        displayStringForOption: (e) => e.value,
        optionsBuilder: (v) {
          final q = v.text.trim().toLowerCase();
          return charts.entries.where((e) => e.value.toLowerCase().contains(q)).take(12);
        },
        onSelected: (e) => onChanged(e.key),
        fieldViewBuilder: (context, controller, focus, submit) => TextField(
          controller: controller,
          focusNode: focus,
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            isDense: true,
            labelText: l.rulesMatchWith,
            hintText: l.rulesChooseChart,
            prefixIcon: const Icon(Icons.search, size: 18),
          ),
        ),
      ),
    );
  }
}

/// Two births in: ayanamsa option and swap, then [MatchmakingView]. Optional D1 charts are drawn side by side.
class MatchmakingScreen extends StatefulWidget {
  const MatchmakingScreen({
    super.key,
    required this.groom,
    required this.bride,
    this.groomName,
    this.brideName,
    this.groomChart,
    this.brideChart,
    this.top,
    this.simple = false,
  });
  final Birth groom, bride;

  /// सामान्य: [MatchmakingView.simple], and no ayanamsa choice (Lahiri).
  final bool simple;
  final String? groomName, brideName;
  /// The two D1 charts as drawn (the shell's chart widget), or none.
  final Widget? groomChart, brideChart;

  /// Above the result, scrolling away with it: the shell's वर / वधू slots, which then replace the names and swap.
  final Widget? top;

  @override
  State<MatchmakingScreen> createState() => _MatchmakingScreenState();
}

class _MatchmakingScreenState extends State<MatchmakingScreen> {
  String _aya = 'lahiri';
  bool _swapped = false;
  late Future<MatchView> _match = _run();

  Future<MatchView> _run() => _swapped
      ? matchCharts(groom: widget.bride, bride: widget.groom, ayanamsa: _aya)
      : matchCharts(groom: widget.groom, bride: widget.bride, ayanamsa: _aya);

  void _update(VoidCallback f) => setState(() {
        f();
        _match = _run();
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final g0 = widget.groomName ?? l.rulesGroom, b0 = widget.brideName ?? l.pol2Bride;
    final (gName, bName) = _swapped ? (b0, g0) : (g0, b0);
    final (gChart, bChart) = _swapped ? (widget.brideChart, widget.groomChart) : (widget.groomChart, widget.brideChart);
    // the names, swap and ayanamsa scroll away with the result: in a short pane (landscape phone, large text) they
    // would otherwise leave it no room
    final names = Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          // a [top] (the shell's वर / वधू slots) names both and swaps them itself
          if (widget.top == null) ...[
            Text('${l.rulesGroom}: $gName · ${l.pol2Bride}: $bName', style: Theme.of(context).textTheme.labelLarge),
            OutlinedButton.icon(
              onPressed: () => _update(() => _swapped = !_swapped),
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: Text(l.rulesSwap),
            ),
          ],
          if (!widget.simple)
            OptionChip(label: l.ayanamsa, value: _aya, items: {for (final a in ayanamsas) a: optionLabel(l, a)},
                onChanged: (v) => _update(() => _aya = v)),
        ]),
      );
    final header = widget.top == null
        ? names
        : widget.simple
        ? widget.top!
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [widget.top!, names]);
    return FutureBuilder<MatchView>(
      future: _match,
      builder: (context, s) => Stack(fit: StackFit.expand, children: [
        if (s.hasData && !s.hasError)
          MatchmakingView(match: s.data!, groomName: gName, brideName: bName, groomChart: gChart, brideChart: bChart,
              header: header, simple: widget.simple)
        else
          ListView(children: [
            header,
            if (s.hasError)
              ErrorState(s.error!)
            else
              // the first result is on its way: say so where it will appear
              Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Column(children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: Space.m),
                  Text(l.matchComputing),
                ]),
              ),
          ]),
        if (s.hasData && s.connectionState != ConnectionState.done) const LoadingState(),
      ]),
    );
  }
}

/// Kundli milan result: ashtakoota table and total, doshas with their cancellations beside (not
/// changing) the score, Manglik for both, Dashakoota.
class MatchmakingView extends StatelessWidget {
  const MatchmakingView({
    super.key,
    required this.match,
    this.groomName,
    this.brideName,
    this.groomChart,
    this.brideChart,
    this.header,
    this.simple = false,
  });
  final MatchView match;

  /// सामान्य: the score and verdict, the 8 kootas as plain lines ([kootaLines]), the doshas that stand and their
  /// cancellations, Manglik for both, and a closing line; no koota values, source notes or dashakoota.
  final bool simple;
  final String? groomName, brideName;
  final Widget? groomChart, brideChart;

  /// Above the result, scrolling with it (the screen's names, swap and ayanamsa).
  final Widget? header;

  static String pts(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    final m = match;
    final l = L.of(context);
    final t = Terms.of(context);
    final g = groomName ?? l.rulesGroom, b = brideName ?? l.pol2Bride;

    // Values arrive as the glossary's English names (signs, stars, planets) or as table words (varna, yoni ...).
    String value(String koota, String v) => switch (koota) {
          'vashya' || 'bhakoot' => byEn(t, G.rashi, v),
          'tara' => byEn(t, G.nakshatra, v),
          'graha_maitri' => byEn(t, G.graha, v),
          _ => l.rulesKootaValue(v.toLowerCase()),
        };
    final why = {
      'same sign, different star': l.rulesWhySameSign, 'same star, different sign': l.rulesWhySameStar,
      'one lord': l.rulesWhyOneLord, 'sign lords friends': l.rulesWhySignLords,
      'navamsa lords friends': l.rulesWhyNavamsaLords,
      'navamsa lords friends (their strength not checked)': l.rulesWhyNavamsaLordsUnchecked,
      'tara good both ways': l.rulesWhyTara, "bride's sign vashya to groom's": l.rulesWhyVashya,
      'good bhakoot': l.rulesWhyGoodBhakoot,
    };
    // "<reasons> (<citation>)": the reasons translated, the citation kept.
    String cancel(String c) {
      final x = RegExp(r'^(.*) \(([^()]*)\)$').firstMatch(c);
      if (x == null) return c;
      final w = x[1]!;
      return '${why[w] ?? w.split(', ').map((p) => why[p] ?? p).join(', ')} (${x[2]!.replaceFirst('Muhurta Chintamani', l.bookMuhurtaChintamani)})';
    }
    final notes = {
      'Same star and sign, different pada: auspicious (MC 6.36)': l.rulesNoteAuspiciousPada,
      'Same star, sign and pada: condemned (MM vivaha 6)': l.rulesNoteCondemnedPada,
      'Bhakoot dosha cannot be cancelled: same nadi (MC 6.32)': l.rulesNoteBhakootNadi,
      '10th/19th star with a bad bhakoot is forbidden (PD on MC 6.24)': l.rulesNoteTara1019,
    };
    String moon(MoonInfo x) => '${byEn(t, G.rashi, x.sign)}, ${byEn(t, G.nakshatra, x.nakshatra)} ${l.pada} ${x.pada}';
    (String, Tone) manglik(ManglikInfo? x) => x == null
        ? (l.rulesManglikNoMars, Tone.neutral)
        : !x.inHouses
            ? (l.rulesManglikNo(x.house), Tone.good)
            : x.present
                ? (l.rulesManglikYes(x.house), Tone.bad)
                : (l.rulesManglikRelieved(x.house, x.beneficRelief.map((p) => byEn(t, G.graha, p)).join(', ')), Tone.good);
    Widget tagged((String, Tone) v) => ToneText(v.$1, v.$2);
    String yn(bool v) => v ? l.rulesYes : l.rulesNo;

    final tt = Theme.of(context).textTheme;
    // a dosha that stands (or a one-sided Manglik) never sits under a plain green "auspicious": the verdict says so
    final stands = m.doshas.any((d) => d.cancellation == null) || m.manglikDosha;
    final (verdict, verdictTone) = !m.auspicious
        ? (l.uxCMatchBad(pts(m.total)), Tone.bad)
        : stands
            ? (l.uxvMatchDoshaStands(pts(m.total)), Tone.warn)
            : (l.uxCMatchGood(pts(m.total)), Tone.good);
    // score hero: the total first, its verdict as words under it (not a pill), each dosha with whether it stands, the
    // Manglik result, the classical notes, then whose Moon is where
    final hero = PanelFrame(
      key: const ValueKey('matchHero'),
      title: l.rulesTotalMc,
      child: Column(children: [
        Text('${pts(m.total)} / 36',
            style: tt.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: Space.s),
        ToneText(verdict, verdictTone, style: tt.titleMedium),
        if (m.doshas.isNotEmpty) ...[
          const SizedBox(height: Space.s),
          Wrap(alignment: WrapAlignment.center, spacing: Space.s, runSpacing: Space.xs, children: [
            for (final d in m.doshas)
              StatusTag(
                '${l.rulesDoshaOf(l.rulesKoota(d.dosha))}: ${d.cancellation == null ? l.uxCFaultStands : l.rulesCancelled}',
                tone: d.cancellation == null ? Tone.bad : Tone.warn,
              ),
          ]),
        ],
        const SizedBox(height: Space.xs),
        // the subject first: "मांगलिक: किसी में नहीं" reads alone, under the score
        m.manglikCancelled
            ? ToneText('${l.v102dManglik}: ${l.rulesManglikBoth}', Tone.good)
            : m.manglikDosha
                ? ToneText('${l.v102dManglik}: ${l.rulesManglikOne}', Tone.bad)
                : Text('${l.v102dManglik}: ${l.rulesManglikNeither}', style: tt.bodySmall),
        for (final n in m.notes) ...[const SizedBox(height: Space.s), Notice(notes[n] ?? n, tone: Tone.neutral)],
        const SizedBox(height: Space.m),
        KeyValueList([
          ('$g · ${t.planet('moon')}', moon(m.groomMoon)),
          ('$b · ${t.planet('moon')}', moon(m.brideMoon)),
        ]),
      ]),
    );

    String? doshaOf(String koota) => switch (m.doshas.where((d) => d.dosha == koota).firstOrNull) {
          null => null,
          final d => d.cancellation == null ? l.rulesDosha : l.rulesDoshaCancelled,
        };
    // a phone: one row per koota ("Varna · Vaishya / Shudra · 1/1"), every column shown, nothing scrolls sideways
    Widget kootaRow(String name, String values, String score, String? dosha, {bool strong = false}) {
      final st = strong ? tt.bodyMedium!.copyWith(fontWeight: FontWeight.w600) : tt.bodyMedium!;
      return Container(
        constraints: BoxConstraints(minHeight: context.tokens.control),
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.tokens.line))),
        child: Row(children: [
          SizedBox(width: 88, child: Text(name, style: st.copyWith(fontWeight: FontWeight.w600))),
          Expanded(child: Text(values, style: tt.bodySmall)),
          if (dosha != null) ...[
            StatusTag(dosha, tone: dosha == l.rulesDosha ? Tone.bad : Tone.warn),
            const SizedBox(width: Space.s),
          ],
          Text(score, style: st.merge(tabular)),
        ]),
      );
    }
    final kootas = PanelFrame(
      title: l.rulesAshtakoota,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, c) => c.maxWidth < 600
            ? Column(key: const ValueKey('kootaRows'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.xs),
                  child: Text('${l.rulesKootaCol} · $g / $b · ${l.rulesPoints}',
                      style: tt.labelSmall!.copyWith(color: context.tokens.muted)),
                ),
                for (final k in m.kootas)
                  kootaRow(l.rulesKoota(k.id), '${value(k.id, k.groom)} / ${value(k.id, k.bride)}',
                      '${pts(k.points)}/${pts(k.max)}', doshaOf(k.id)),
                kootaRow(l.rulesTotal, '', '${pts(m.total)}/36', null, strong: true),
              ])
            : DenseTable(
          columns: [
            Col(l.rulesKootaCol), Col(g), Col(b), Col(l.rulesPoints, numeric: true),
            Col(l.rulesMax, numeric: true, priority: 1), Col(l.rulesDoshaCol),
          ],
          // the citations are one footnote under the table, not a column of "MC 6.2x"
          rows: [
            for (final k in m.kootas)
              DenseRow([
                l.rulesKoota(k.id), value(k.id, k.groom), value(k.id, k.bride), pts(k.points), pts(k.max),
                doshaOf(k.id) ?? '',
              ]),
            DenseRow([l.rulesTotal, '', '', pts(m.total), '36', ''], strong: true),
          ],
        )),
        caption(context, l.rulesVashyaNote),
      ]),
    );

    final doshas = PanelFrame(
      title: l.rulesDoshas,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (m.doshas.isEmpty) Text(l.rulesNone, style: Theme.of(context).textTheme.bodySmall),
        KeyValueList([
          for (final d in m.doshas)
            (l.rulesDoshaOf(l.rulesKoota(d.dosha)),
                d.cancellation == null ? ToneText(l.uxCFaultStands, Tone.bad) : '${l.rulesCancelled}: ${cancel(d.cancellation!)}'),
        ]),
        if (m.doshas.any((d) => d.cancellation != null)) caption(context, l.rulesCancelNote),
      ]),
    );

    if (simple) {
      final hi = Localizations.localeOf(context).languageCode == 'hi';
      final plainKootas = PanelFrame(
        key: const ValueKey('kootasSimple'),
        title: l.rulesAshtakoota,
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final k in m.kootas)
            kootaRow(l.rulesKoota(k.id), switch (kootaLines[k.id]) { final x? => hi ? x.hi : x.en, null => '' },
                '${pts(k.points)}/${pts(k.max)}', doshaOf(k.id)),
          kootaRow(l.rulesTotal, '', '${pts(m.total)}/36', null, strong: true),
        ]),
      );
      final manglikPlain = PanelFrame(
        title: l.v102dManglik,
        child: KeyValueList([(g, tagged(manglik(m.groomManglik))), (b, tagged(manglik(m.brideManglik)))]),
      );
      return ColoredBox(
        color: context.tokens.canvas,
        child: SelectionArea(
          child: ListView(padding: scrollPad(context), children: [
            ?header,
            Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: stack([
                  hero,
                  plainKootas,
                  doshas,
                  manglikPlain,
                  Notice(l.bscMatchNotAlone, tone: Tone.neutral),
                ]),
              ),
            ),
          ]),
        ),
      );
    }

    final manglikPanel = PanelFrame(
      title: l.rulesManglik,
      child: KeyValueList([
        (g, tagged(manglik(m.groomManglik))),
        (b, tagged(manglik(m.brideManglik))),
        (l.rulesResult, m.manglikCancelled
            ? ToneText(l.rulesManglikBoth, Tone.good)
            : m.manglikDosha
                ? ToneText(l.rulesManglikOne, Tone.bad)
                : l.rulesManglikNeither),
        (l.rulesManglikVariant, '$g ${yn(m.groomManglik?.variantNoLagna == true)}, $b ${yn(m.brideManglik?.variantNoLagna == true)}'),
      ]),
    );

    final dashakoota = PanelFrame(
      title: l.rulesDashakoota,
      padding: EdgeInsets.zero,
      actions: [StatusTag(m.dashakootaPass ? l.rulesPass : l.rulesFail, tone: m.dashakootaPass ? Tone.good : Tone.bad)],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        DenseTable(
          columns: [Col(l.rulesKootaCol), Col(l.rulesVerdict)],
          rows: [
            for (final d in m.dashakoota)
              DenseRow([
                l.rulesDashaItem(d.id),
                switch (d.verdict) {
                  true => l.rulesAgrees,
                  false => d.faultIgnored ? l.rulesFaultIgnored : l.rulesFault,
                  null => l.rulesNoRuling,
                },
              ]),
          ],
        ),
        caption(context, l.rulesDashakootaResult(m.dashakootaAgreements)),
      ]),
    );

    return ColoredBox(
      color: context.tokens.canvas,
      child: SelectionArea(
        child: ListView(padding: scrollPad(context), children: [
          ?header,
          // D1 of A · score hero over the koota table · D1 of B (the kootas above the fold); narrow (a phone), the
          // score and kootas first and the charts after them. Then doshas, Manglik and dashakoota.
          if (groomChart != null && brideChart != null)
            LayoutBuilder(
              builder: (context, c) {
                final (gd1, bd1) =
                    (PanelFrame(title: '$g · D1', child: groomChart!), PanelFrame(title: '$b · D1', child: brideChart!));
                // narrow: every result before the two charts
                return c.maxWidth >= 900
                    ? stack([
                        panels([(2, gd1), (3, stack([hero, kootas])), (2, bd1)]),
                        panels([(1, doshas), (1, stack([manglikPanel, dashakoota]))]),
                      ])
                    : stack([hero, kootas, doshas, manglikPanel, dashakoota, gd1, bd1]);
              },
            )
          else ...[
            stack([hero, kootas]),
            const SizedBox(height: Space.m),
            panels([(1, doshas), (1, stack([manglikPanel, dashakoota]))]),
          ],
        ]),
      ),
    );
  }
}
