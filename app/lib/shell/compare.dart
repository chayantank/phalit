import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../l10n/app_localizations.dart';
import '../settings/profiles.dart';
import '../ui/ui.dart';
import 'panels.dart';

/// Compare (design 3.17, research 3.6): the focused chart A beside B, another open chart or the same chart under
/// another profile. Both follow the shell's time cursor. Side by side, or B's planets in A's houses (bi-wheel);
/// a table of positions and the running dasha, rows that differ in bold, "differences only" hides the rest.
class ComparePane extends StatefulWidget {
  const ComparePane(this.f, {super.key, required this.others, required this.focus});
  final Focused f;
  final List<OpenChart> others;

  /// Builds a chart at the shell's cursor.
  final Focused Function(OpenChart) focus;

  @override
  State<ComparePane> createState() => _ComparePaneState();
}

class _ComparePaneState extends State<ComparePane> {
  String? pick;
  bool overlay = false, diffOnly = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final a = widget.f;
    final choices = <String, String>{
      for (final (i, o) in widget.others.indexed) 'c$i': o.rec.name,
      for (final p in builtinProfiles)
        if (p.id != a.profile.id) 'p${p.id}': '${a.rec.name} · ${p.name}',
    };
    final key = choices.containsKey(pick) ? pick! : choices.keys.first;
    final b = widget.focus(key.startsWith('c')
        ? widget.others[int.parse(key.substring(1))]
        : OpenChart(ChartRecord.fromJson(a.rec.toJson()..['profile_id'] = key.substring(1))));
    final same = a.rec.id == b.rec.id && a.chart.parent == null && b.chart.parent == null;
    String name(Focused f) => '${f.rec.name} · ${f.profile.name}';

    final rows = <DenseRow>[];
    if (a.view != null && b.view != null) {
      for (final (i, ra) in a.rows.indexed) {
        final rb = b.rows[i];
        final differs = ra.sign != rb.sign || ra.nakshatra != rb.nakshatra || ra.pada != rb.pada;
        final d = (rb.lon - ra.lon + 540) % 360 - 180;
        rows.add(DenseRow([
          PlanetCell(ra.name, full: true, retro: ra.retro),
          '${signDms(t, ra.lon, seconds: false)} ${nakshatraOf(t, ra.lon)} ${ra.pada}',
          '${signDms(t, rb.lon, seconds: false)} ${nakshatraOf(t, rb.lon)} ${rb.pada}',
          if (same) '${d < 0 ? '−' : '+'}${dms(d.abs(), seconds: false)}',
        ], strong: differs, semanticLabel: t.planet(ra.name)));
      }
      String dasha(Focused f) => dashaChain([for (final d in f.natal.view?.dasha ?? const []) d.lord], t);
      final da = dasha(a), db = dasha(b);
      rows.add(DenseRow([l.dasha, da, db, if (same) ''], strong: da != db));
    }
    Widget chart(String title, Focused f, {Focused? over}) =>
        Expanded(flex: 2, child: PanelFrame(title: title, child: chartOf(context, f, overlay: over)));
    return ColoredBox(
      color: context.tokens.canvas,
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OptionChip<String>(label: 'B', value: key, items: choices, onChanged: (v) => setState(() => pick = v)),
            FilterChip(label: Text(l.shellOverlay), selected: overlay, onSelected: (v) => setState(() => overlay = v)),
            FilterChip(label: Text(l.shellDifferencesOnly), selected: diffOnly, onSelected: (v) => setState(() => diffOnly = v)),
          ]),
          const SizedBox(height: Space.m),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              chart(overlay ? '${name(a)} + ${name(b)}' : 'A · ${name(a)}', a, over: overlay ? b : null),
              if (!overlay) ...[const SizedBox(width: Space.m), chart('B · ${name(b)}', b)],
              const SizedBox(width: Space.m),
              Expanded(
                flex: 3,
                child: PanelFrame(
                  title: '${l.shellDifferences} · ${zoned(atHome(a.cursor))}',
                  padding: EdgeInsets.zero,
                  child: a.view == null || b.view == null
                      ? ErrorState(a.error ?? b.error!)
                      : DenseTable(
                          columns: [Col(l.body), const Col('A'), const Col('B'), if (same) Col(l.shellDelta, numeric: true, priority: 1)],
                          rows: [for (final r in rows) if (!diffOnly || r.strong) r],
                        ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
