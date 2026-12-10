/// Rectification hints: the engine's `boundary_scan` lists when the lagna
/// sign, the navamsa lagna, the Moon's pada and the antardasha lord change near the birth time; "Step to it" moves
/// the birth time there (unsaved until Save time on the time bar).
library;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';
import '../slow.dart';
import 'time_common.dart';

/// "+12.3 min" / "−0.5 मिनट": the window's "±n min" with the sign of [min].
String signedMinutes(L l, double min) =>
    l.rectifyWindowValue(min.abs().toStringAsFixed(1)).replaceFirst('±', min < 0 ? '−' : '+');

class RectificationView extends StatefulWidget {
  const RectificationView({super.key, required this.chart, this.window = 30, required this.onStep});
  final rs.TimeChart chart;

  /// Minutes either side of the birth time (the chart's uncertainty, else 30).
  final int window;

  /// The instant (UT Julian day, just after the change) the user stepped to.
  final ValueChanged<double> onStep;

  @override
  State<RectificationView> createState() => _RectificationViewState();
}

class _RectificationViewState extends State<RectificationView> {
  late int _window = widget.window;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    String value(String kind, String v) => switch (kind) {
          'moon_pada' => '${nakshatraAt(t, int.parse(v) ~/ 4)} ${int.parse(v) % 4 + 1}',
          'antardasha' => t.planet(v),
          _ => t.sign(signIndex(v)),
        };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(l.rectifyHintsNote, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: Space.m),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OptionChip<int>(
          label: l.rectifyWindow,
          value: _window,
          items: {for (final n in {10, 30, 60, 120, widget.window}) n: l.rectifyWindowValue('$n')},
          onChanged: (v) => setState(() => _window = v),
        ),
      ),
      const SizedBox(height: Space.m),
      // off the UI thread, cached by chart and window
      Slow<List<rs.BoundaryEvent>>(
        args: ('boundaryScan', widget.chart, _window),
        call: () => rs.boundaryScan(chart: widget.chart, windowMin: _window.toDouble()),
        builder: (events) => events.isEmpty
            ? Notice(l.rectifyNone('$_window'), tone: Tone.neutral)
            : DenseTable(
                columns: [
                  Col(l.rectifyFactor),
                  Col(l.rectifyChange),
                  Col(l.rectifyAt, numeric: true),
                  const Col('±', numeric: true),
                  Col('', width: 120),
                ],
                rows: [
                  for (final e in events)
                    DenseRow([
                      l.rectifyKind(e.kind),
                      '${value(e.kind, e.from)} → ${value(e.kind, e.to)}',
                      hhmm(wall(e.at), seconds: true),
                      signedMinutes(l, e.offsetMin),
                      TextButton(onPressed: () => widget.onStep(e.at.jd + 1e-7), child: Text(l.rectifyStepTo)),
                    ], semanticLabel: '${l.rectifyKind(e.kind)}: ${value(e.kind, e.from)} → ${value(e.kind, e.to)}, '
                        '${hhmm(wall(e.at), seconds: true)}'),
                ],
              ),
      ),
    ]);
  }
}

/// The hints as a dialog; returns the instant stepped to (UT Julian day), or null.
Future<double?> showRectificationHints(BuildContext context, rs.TimeChart chart, {int? window}) => showDialog<double>(
      context: context,
      builder: (ctx) {
        final l = L.of(ctx);
        return AlertDialog(
          title: Text(l.rectifyHintsTitle),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: RectificationView(chart: chart, window: window ?? 30, onStep: (jd) => Navigator.pop(ctx, jd)),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
        );
      },
    );
