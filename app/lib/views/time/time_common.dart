/// Shared helpers for the Dasha, Transit and Panchang views (and the strength views): time conversion, formatting
/// and the engine's names shown through [Terms].
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/db.dart' show ChartRecord;
import '../../l10n/app_localizations.dart';
import '../../settings/profiles.dart' show Profile;
import '../../l10n/glossary.g.dart';
import '../../src/rust/api/time.dart' as rs;
import '../../ui/ui.dart';

/// The time cursor while it follows the clock (the shell moves it each minute); null once the user moved it. What
/// shows "now" (the time pill, KP ruling planets) listens here, so the minute never rebuilds the whole workspace.
final liveCursor = ValueNotifier<DateTime?>(null);

/// Julian day (UT) of an instant.
double jdOf(DateTime t) => t.toUtc().microsecondsSinceEpoch / 8.64e10 + 2440587.5;

/// The instant of a Julian day (UT).
DateTime dateOfJd(double jd) => DateTime.fromMicrosecondsSinceEpoch(((jd - 2440587.5) * 8.64e10).round(), isUtc: true);

/// The zone the time APIs take for a chart: its IANA zone, or its fixed offset ("UTC+05:30") when the offset was
/// typed or the import found no place (zone "manual").
String tzOf(ChartRecord r) => r.tzZone == 'manual' ? 'UTC${utcOffset(r.utcOffsetS)}' : r.tzZone;

/// The time views' chart: [r]'s moment, place (with its country and state, for the regional time rules) and zone,
/// in [p]'s ayanamsa and node. [jdUt] replaces the birth moment (a transit chart).
rs.TimeChart timeChartOf(ChartRecord r, Profile p, {double? jdUt}) => rs.TimeChart(jdUt: jdUt ?? r.jdUt, lat: r.lat,
    lon: r.lon, ayanamsa: p.ayanamsa, trueNode: p.trueNode, tz: tzOf(r), country: r.country, admin1: r.admin1);

/// Wall clock at the place (the engine already applied the zone).
DateTime wall(rs.Moment m) => DateTime.fromMillisecondsSinceEpoch(m.local * 1000, isUtc: true);

String ymd(rs.Moment m) => dateTime(wall(m), time: false);
String hm(rs.Moment m) => hhmm(wall(m));
String ymdhm(rs.Moment m) => dateTime(wall(m));

/// English Terms: chart labels take English abbreviations and switch to Devanagari themselves.
const en = Terms();

/// A name the engine sends as the glossary's English label ("Vishti (Bhadra)", "Monday") in the UI language.
String fromEn(Terms t, G g, String label) =>
    t.name(g, glossary[g.key]!.entries.where((e) => e.value.$1 == label).firstOrNull?.key ?? label);

/// Nakshatra by index 0..26 (Ashwini first).
String nakshatraAt(Terms t, int i) => t.nakshatra(glossary['nakshatras']!.keys.elementAt(i % 27));

/// Nakshatra and pada of a sidereal longitude: ('Vishakha', 4).
(String, int) nakshatraOf(Terms t, double lon) {
  final q = (lon % 360) / (40 / 3);
  return (nakshatraAt(t, q.floor()), (q % 1 * 4).floor() + 1);
}

/// Sign index of an engine sign id ("cancer"), or -1 for a planet id.
int signIndex(String id) => glossary['rashis']!.keys.toList().indexOf(id);

/// A dasha lord: a planet id ("saturn") or, in rasi dashas, a sign id ("cancer").
String lordName(Terms t, String id, {bool short = false}) {
  final s = signIndex(id);
  return s >= 0 ? (short ? t.signAbbr(s) : t.sign(s)) : (short ? t.planetAbbr(id) : t.planet(id));
}

/// Width of a [DenseTable] column of [StatusTag]s holding any of [words] (widget cells need a fixed width).
double tagWidth(BuildContext context, List<String> words) =>
    _colWidth(context, words, Theme.of(context).textTheme.labelSmall!, 2 * Space.s);

/// Width of a [DenseTable] column of [PlanetCell]s (or other semibold cell widgets) showing any of [words], or its
/// [header] if wider. Widget cells take the ambient text style, not the table's: the larger of the two.
double cellWidth(BuildContext context, List<String> words, [String header = '']) {
  final small = Theme.of(context).textTheme.bodySmall!, ambient = DefaultTextStyle.of(context).style;
  return _colWidth(context, words, (ambient.fontSize ?? 0) > small.fontSize! ? ambient : small, 0, header);
}

double _colWidth(BuildContext context, List<String> words, TextStyle style, double extra, [String header = '']) {
  final tt = Theme.of(context).textTheme;
  final scaler = MediaQuery.textScalerOf(context);
  double w(String s, TextStyle st) =>
      (TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr, textScaler: scaler)..layout()).width;
  final most = words.map((s) => w(s, style.copyWith(fontWeight: FontWeight.w600)) + extra).fold(w(header, tt.labelMedium!), math.max);
  return (most + 2 * (context.tokens.touch ? Space.l : Space.m) + 2).ceilToDouble();
}

/// Moves the time cursor to [to] with [go] and says so ("Time held at [date]") with Undo: back to [from], or following
/// the clock again if it was. The cursor moves the whole app (transits, KP), so it never moves silently.
void holdTimeAt(BuildContext context, ValueChanged<DateTime> go, {required DateTime to, required DateTime from,
    required String date}) {
  final following = liveCursor.value != null;
  final l = L.of(context);
  // no Scaffold above (a bare host): the move alone, a snack bar has nowhere to show
  final messenger = Scaffold.maybeOf(context) == null ? null : ScaffoldMessenger.maybeOf(context);
  go(to);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(l.uxvTimeHeld(date)),
      action: SnackBarAction(label: l.uxvUndo, onPressed: () => go(following ? DateTime.now().toUtc() : from)),
    ));
}

/// A period row's menu (its long-press on touch): the period as the title, then [items] (icon, label, action).
Future<void> periodMenu(BuildContext context, String title, List<(IconData, String, VoidCallback)> items) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
              child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            for (final (icon, label, on) in items)
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () {
                  Navigator.pop(ctx);
                  on();
                },
              ),
          ],
        ),
      ),
    );
