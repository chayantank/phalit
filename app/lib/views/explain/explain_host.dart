/// The explain page as the shells host it: fed from the focused chart, its profile and the time cursor.
library;

import 'package:material_ui/material_ui.dart';

import '../../data/db.dart' show placeTextOf;
import '../../data/engine.dart' show jdFromUtc;
import '../../settings/app_settings.dart';
import '../../shell/hosted.dart' show birthOf;
import '../../shell/layout.dart' show ViewId;
import '../../shell/panels.dart' show Focused;
import '../../shell/workspace.dart' show WorkspaceState;
import '../../src/rust/api/rules.dart';
import '../../src/rust/api/time.dart' show TransitView, transits;
import '../../ui/ui.dart';
import '../slow.dart';
import '../time/time_common.dart' show timeChartOf;
import 'explain_view.dart';

/// The page for [f]'s natal chart at the time cursor. [pro]: ज्योतिषी (default: the mode in the settings, unset = pro).
/// [open]: a technical view (default: the desktop's Classic tab). [present]: inside desktop Present mode (the client
/// page without its own frame).
Widget explainView(Focused f, {bool? pro, AppSettings? settings, void Function(ViewId)? open, bool present = false}) {
  final n = f.natal;
  final b = birthOf(n.rec);
  // the rule and reading options of the Yogas and Phal views (shell/hosted.dart)
  final ro = RulesOptions(
      sex: switch (n.rec.sex) { 'm' => 'male', 'f' => 'female', _ => null },
      karakaScheme: '${n.profile.options['karakas']}', upapadaRule: 'a12', ayanamsa: n.profile.ayanamsa,
      trueNode: n.profile.trueNode);
  final po = RulesOptions(karakaScheme: '8', upapadaRule: 'a12', ayanamsa: n.profile.ayanamsa, trueNode: n.profile.trueNode);
  // the day, not the minute: the cursor ticks every minute and the page would recompute each time
  final c = f.cursor.toLocal();
  final now = jdFromUtc(DateTime(c.year, c.month, c.day, 12).toUtc());
  final year = n.profile.year;
  return Builder(
    builder: (context) => Slow<ExplainData>(
      key: ValueKey('explain ${n.rec.id}'),
      args: ('explain', b, ro, po, now, year),
      call: () async {
        final (a, r, m, tr) = await (
          chartPhal(birth: b, options: po, nowJd: now, year: year),
          chartRules(birth: b, options: ro),
          chartManglik(birth: b, ayanamsa: n.profile.ayanamsa),
          // the Transit view's defaults; only the Sade Sati date is read, and the page stands without it
          transits(chart: timeChartOf(n.rec, n.profile), atJd: now, table: 'bphs', vedha: 'pd')
              .then<TransitView?>((v) => v, onError: (_) => null),
        ).wait;
        return ExplainData(full: a, rules: r, manglik: m, sadeSatiChange: tr?.sadeSatiChange?.jd);
      },
      builder: (d) => ExplainView(
        data: d,
        date: (jd) => dmy(atChart(f.engine, n.rec, jd).local),
        dasha: n.view?.dasha ?? const [],
        rows: n.view == null ? const [] : n.rows,
        pro: pro ?? !(_settings(context, settings)?.basic ?? false),
        settings: _settings(context, settings),
        open: open ?? (v) => context.findAncestorStateOfType<WorkspaceState>()?.showView(v.index),
        client: present,
        framed: !present,
        uncertain: uncertainTime(n.rec.accuracy),
        name: n.rec.name,
        birth: '${birthText(n.rec)} · ${placeTextOf(Terms.of(context), n.rec)}',
      ),
    ),
  );
}

AppSettings? _settings(BuildContext context, AppSettings? s) =>
    s ?? context.findAncestorStateOfType<WorkspaceState>()?.widget.settings;
