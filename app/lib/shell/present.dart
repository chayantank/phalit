import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart';
import '../settings/practice.dart';
import '../ui/ui.dart';
import '../views/explain/explain_host.dart';
import 'panels.dart';

/// Present mode: for showing a client. One large chart, the birth data, the key placements
/// and the running dasha; light theme, larger type, no settings or panels. Esc (or the button) leaves it. Beside the
/// chart: the key facts, or "कुंडली समझें" as a client sees it.
class PresentView extends StatefulWidget {
  const PresentView(this.f, {super.key, required this.onExit, this.settings});
  final Focused f;

  /// The practice, its mark small in the bottom corner (clients see it).
  final AppSettings? settings;
  final VoidCallback onExit;

  @override
  State<PresentView> createState() => _PresentViewState();
}

class _PresentViewState extends State<PresentView> {
  bool _explain = false;

  Focused get f => widget.f;
  AppSettings? get settings => widget.settings;

  @override
  Widget build(BuildContext context) {
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final mq = MediaQuery.of(context);
    return Theme(
      data: buildTheme(Brightness.light, hindi: hindi),
      child: MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(10) / 10 * 1.5)),
        child: Builder(builder: _body),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final n = f.natal;
    final r = n.rec;
    final v = n.view;
    PlanetRow? row(String id) => v == null ? null : n.rows.where((p) => p.name == id).firstOrNull;
    String place(PlanetRow? p) => p == null ? '-' : '${t.sign(p.sign)} ${dms(p.lon % 30, seconds: false)}';
    final moon = row('moon');
    final dasha = v?.dasha ?? const [];
    return Material(
      color: context.tokens.panel,
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(r.name, style: tt.titleLarge)),
            SegmentedButton<bool>(
              key: const ValueKey('presentExplain'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(l.shellKeyFacts)),
                ButtonSegment(value: true, label: Text(l.undTab)),
              ],
              selected: {_explain},
              onSelectionChanged: (v) => setState(() => _explain = v.first),
            ),
            const SizedBox(width: Space.l),
            TextButton.icon(onPressed: widget.onExit, icon: const Icon(Icons.close), label: Text('${l.shellExitPresent}  Esc')),
          ]),
          Text('${birthText(r, weekday: Terms.of(context))}  ·  ${placeTextOf(Terms.of(context), r)}',
              style: tt.bodyMedium!.copyWith(color: context.tokens.muted)),
          const SizedBox(height: Space.xl),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: _explain ? 4 : 5, child: Align(alignment: Alignment.topCenter, child: chartOf(context, n))),
              const SizedBox(width: Space.xxl),
              Expanded(
                flex: _explain ? 5 : 4,
                child: _explain ? explainView(f, settings: settings, present: true) : SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SectionHeader(l.shellKeyFacts),
                    KeyValueList([
                      (t.planet('lagna'), place(v?.asc)),
                      (t.planet('moon'), place(moon)),
                      (l.nakshatra, moon == null ? '-' : '${nakshatraOf(t, moon.lon)}, ${l.pada} ${moon.pada}'),
                      (t.planet('sun'), place(row('sun'))),
                      (t.dasha('vimshottari'), dasha.isEmpty ? l.outsideCycle : dmy(atHome(f.cursor).local)),
                      for (final (i, d) in dasha.indexed)
                        (t.dashaLevel(['maha', 'antar', 'pratyantar'][i]),
                            '${t.planet(d.lord)}  ${l.shellUntil(dmy(atChart(f.engine, f.natal.rec, d.endJd).local))}'),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
          if (settings case final s? when s.practiceName.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: PracticeMark(s, size: 24, title: false, style: tt.labelLarge!.copyWith(color: context.tokens.muted)),
            ),
        ]),
      ),
    );
  }
}
