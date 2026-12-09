/// Dasha timeline: a Gantt of the maha dashas, one row per lord on one time axis;
/// the antardashas of the running maha dasha in a strip on that period's own axis; the time cursor as a "now" line;
/// events as ◆. A click on any axis picks that moment.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';
import 'time_common.dart';

class DashaTimeline extends StatelessWidget {
  const DashaTimeline({
    super.key,
    required this.periods,
    this.subs = const [],
    required this.cursor,
    this.events = const [],
    this.onPick,
  });

  /// The maha dashas, in order.
  final List<rs.DashaRow> periods;

  /// The antardashas of the maha dasha running at [cursor] (empty outside the cycle).
  final List<rs.DashaRow> subs;

  /// The time cursor (Julian day, UT).
  final double cursor;

  /// Life events: when and what.
  final List<(DateTime, String)> events;

  /// A moment was clicked (Julian day, UT).
  final ValueChanged<double>? onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final row = scaler.scale(tt.bodySmall!.fontSize! * (tt.bodySmall!.height ?? 1.4)).ceilToDouble(); // one text line: the now line runs unbroken
    // one row per lord, in order of first appearance (Yogini and rasi dashas repeat their lords)
    final lords = {for (final p in periods) p.lord}.toList();
    bool running(rs.DashaRow p) => p.start.jd <= cursor && cursor < p.end.jd;
    final md = periods.where(running).firstOrNull;
    final labelW = scaler.scale(44);

    return LayoutBuilder(
      builder: (context, box) {
        final w = math.max(box.maxWidth - labelW, 40.0);

        /// One lane over [lo, hi): bars, the cursor line, events; a tap picks the moment under it.
        Widget lane(
          double lo,
          double hi,
          double height,
          List<rs.DashaRow> bars, {
          bool labels = false,
          bool marks = false,
        }) {
          double x(double jd) => (jd - lo) / (hi - lo) * w;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onPick == null ? null : (d) => onPick!(lo + d.localPosition.dx / w * (hi - lo)),
            child: SizedBox(
              width: w,
              height: height,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  for (final p in bars)
                    Positioned(
                      left: x(p.start.jd),
                      width: math.max(1, x(p.end.jd) - x(p.start.jd)),
                      top: 1,
                      bottom: 1,
                      child: Tooltip(
                        message: '${lordName(t, p.lord)}: ${l.timeFromTo(ymd(p.start), ymd(p.end))}',
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tok.planet(p.lord).withValues(alpha: running(p) ? 0.45 : 0.22),
                            border: Border.all(color: running(p) ? tok.accent : tok.line, width: running(p) ? 2 : 1),
                            borderRadius: BorderRadius.circular(Radii.control),
                          ),
                          // the lord inside a bar wide enough for it
                          child: labels && x(p.end.jd) - x(p.start.jd) >= 24
                              ? Text(
                                  lordName(t, p.lord, short: true),
                                  maxLines: 1,
                                  overflow: TextOverflow.clip,
                                  softWrap: false,
                                  style: tt.labelSmall!.copyWith(color: tok.text),
                                )
                              : null,
                        ),
                      ),
                    ),
                  if (marks)
                    for (final (d, what) in events)
                      if (jdOf(d) >= lo && jdOf(d) < hi)
                        Positioned(
                          left: x(jdOf(d)) - 6,
                          top: 0,
                          bottom: 0,
                          child: Tooltip(
                            message: '$what · ${dmy(d)}',
                            child: Center(
                              child: Text('◆', style: tt.labelSmall!.copyWith(color: tok.fg(Tone.warn))),
                            ),
                          ),
                        ),
                  if (cursor >= lo && cursor < hi)
                    Positioned(
                      left: x(cursor) - 1,
                      width: 2,
                      top: 0,
                      bottom: 0,
                      child: ColoredBox(color: tok.accent),
                    ),
                ],
              ),
            ),
          );
        }

        Widget withLabel(Widget label, Widget lane) => Row(
          children: [
            SizedBox(width: labelW, child: label),
            lane,
          ],
        );
        final lo = periods.first.start.jd, hi = periods.last.end.jd;
        // decade ticks (1990, 2000, …) at least 40 px apart, over the bars
        final years = (hi - lo) / 365.25;
        final step = [10, 20, 50].firstWhere((s) => w / years * s >= scaler.scale(40), orElse: () => 100);
        final y0 = dateOfJd(lo).year ~/ step * step + step;
        double x(double jd) => (jd - lo) / (hi - lo) * w;
        // whole labels only: none cut at either end
        final ticks = [
          for (var y = y0; jdOf(DateTime.utc(y)) < hi; y += step)
            if (x(jdOf(DateTime.utc(y))) >= 20 && x(jdOf(DateTime.utc(y))) <= w - 20) y,
        ];
        final axis = SizedBox(
          width: w,
          height: row,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (final y in ticks)
                Positioned(
                  left: x(jdOf(DateTime.utc(y))) - 20,
                  width: 40,
                  top: 0,
                  bottom: 0,
                  child: Center(child: Text('$y', style: tt.labelSmall)),
                ),
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            withLabel(const SizedBox.shrink(), Stack(children: [axis, lane(lo, hi, row, const [])])),
            for (final lord in lords)
              Semantics(
                excludeSemantics: true,
                label: [
                  for (final p in periods.where((p) => p.lord == lord))
                    '${lordName(t, lord)}, ${l.timeFromTo(ymd(p.start), ymd(p.end))}${running(p) ? ', ${l.timeRunningNow}' : ''}',
                ].join('; '),
                child: withLabel(
                  Text(
                    lordName(t, lord, short: true),
                    style: tt.bodySmall!.copyWith(
                      color: tok.planet(lord),
                      fontWeight: md?.lord == lord ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  lane(lo, hi, row, periods.where((p) => p.lord == lord).toList(), labels: true),
                ),
              ),
            if (events.isNotEmpty)
              withLabel(Text('◆', style: tt.labelSmall!.copyWith(color: tok.fg(Tone.warn))),
                  lane(lo, hi, row, const [], marks: true)),
            if (cursor >= lo && cursor < hi)
              withLabel(
                const SizedBox.shrink(),
                SizedBox(
                  width: w,
                  child: Align(
                    alignment: Alignment((x(cursor) / w) * 2 - 1, 0),
                    child: const NowMark(),
                  ),
                ),
              ),
            if (md != null && subs.isNotEmpty) ...[
              const SizedBox(height: Space.m),
              Text('${t.dashaLevel('antar')} · ${lordName(t, md.lord)} ${t.dashaLevel('maha')}', style: tt.labelMedium),
              const SizedBox(height: Space.xs),
              withLabel(
                Text(lordName(t, md.lord, short: true), style: tt.bodySmall!.copyWith(color: tok.planet(md.lord))),
                lane(md.start.jd, md.end.jd, row + Space.m, subs, labels: true, marks: true),
              ),
              withLabel(
                const SizedBox.shrink(),
                SizedBox(
                  width: w,
                  child: Row(
                    children: [
                      Text(ymd(md.start), style: tt.labelSmall),
                      const Spacer(),
                      Text(ymd(md.end), style: tt.labelSmall),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
