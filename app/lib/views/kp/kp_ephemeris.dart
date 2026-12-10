import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../src/rust/api/kp.dart';
import '../../ui/ui.dart';
import '../time/time_common.dart' show dateOfJd, jdOf;
import '../slow.dart';
import 'kp_panels.dart';

/// KP ephemeris: when the lagna (at the chart place), the Moon and optionally the other
/// planets enter a new sign, star or sub (and sub-sub for the lagna and Moon), for one or more days from the time
/// cursor's day, in the home zone. Positions only (Swiss Ephemeris and the 249 division): no rule is applied.
class KpEphemeris extends StatefulWidget {
  const KpEphemeris({super.key, required this.cursorJd, required this.lat, required this.lon, this.ayanamsa = 'kp_new',
      this.trueNode = false});
  final double cursorJd, lat, lon;
  final String ayanamsa;
  final bool trueNode;

  @override
  State<KpEphemeris> createState() => _KpEphemerisState();
}

class _KpEphemerisState extends State<KpEphemeris> {
  int shift = 0, days = 1; // days from the cursor's day; days shown
  bool lagna = true, planets = false, subsub = false;

  static const others = ['sun', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu'];

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final cursor = dateOfJd(widget.cursorJd);
    final home = atHome(cursor);
    // the home day's midnight in UT; shortcut: one offset for the whole range (a DST change inside it shifts by 1 h)
    final offset = home.local.difference(cursor);
    final start = DateTime.utc(home.local.year, home.local.month, home.local.day + shift).subtract(offset);
    final fromJd = jdOf(start), toJd = jdOf(start) + days;
    String day(DateTime utc) => dmy(utc.add(offset));
    final options = Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
      IconButton(tooltip: l.kpPreviousDay, icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => shift -= days)),
      Text(days == 1 ? day(start) : '${day(start)} – ${day(start.add(Duration(days: days - 1)))}'),
      IconButton(tooltip: l.kpNextDay, icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => shift += days)),
      OptionChip(label: l.kpDays, value: days, items: const {1: '1', 3: '3', 7: '7'}, onChanged: (v) => setState(() => days = v)),
      FilterChip(label: Text(l.lagna), selected: lagna, onSelected: (v) => setState(() => lagna = v)),
      FilterChip(label: Text(l.kpOtherPlanets), selected: planets, onSelected: (v) => setState(() => planets = v)),
      FilterChip(label: Text(l.kpWithSubSub), selected: subsub, onSelected: (v) => setState(() => subsub = v)),
    ]);
    String level(int i) => [l.sign, l.kpStar, l.kpSub, l.kpSubSub][i];
    final retro = t.termAbbr('retrograde');
    Widget results(List<KpChange> rows) {
      final table = DenseTable(
        columns: [
          Col(l.kpTime),
          lordCol(context, l.body),
          Col(l.kpEnters),
          Col(l.sign),
          Col(l.degree, numeric: true, priority: 3),
          Col(l.nakshatra, priority: 2),
          lordCol(context, l.starLord),
          lordCol(context, l.subLord),
          lordCol(context, l.kpSubSubLord, priority: 1),
        ],
        rows: [
          for (final r in rows)
            DenseRow(
              [
                () {
                  final w = dateOfJd(r.jdUt).add(offset);
                  return days == 1 ? hhmm(w, seconds: true) : '${dmy(w).substring(0, 5)} ${hhmm(w, seconds: true)}';
                }(),
                PlanetToken(r.body),
                r.retro ? '${level(r.level)} ($retro)' : level(r.level),
                signText(t, r.sign),
                kdms(r.lon),
                t.nakshatra(r.nakshatra),
                PlanetToken(r.starLord),
                PlanetToken(r.subLord),
                PlanetToken(r.subsubLord),
              ],
              strong: r.level < 2,
              semanticLabel: '${hhmm(dateOfJd(r.jdUt).add(offset), seconds: true)}, ${t.planet(r.body)} '
                  '${l.kpEnters} ${level(r.level)}: ${t.sign(r.sign)} ${kdms(r.lon)}, ${t.nakshatra(r.nakshatra)}; '
                  '${t.planet(r.starLord)}, ${t.planet(r.subLord)}, ${t.planet(r.subsubLord)}',
            ),
        ],
      );
      return PanelFrame(
        title: l.kpEphemerisTitle(rows.length),
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: table),
          caption(context, l.kpEphemerisNote(home.zone)),
        ]),
      );
    }

    final (lat, lon, aya, node) = (widget.lat, widget.lon, widget.ayanamsa, widget.trueNode);
    final (withLagna, withPlanets, withSubsub) = (lagna, planets, subsub);
    return Padding(
      padding: scrollPad(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        options,
        const SizedBox(height: Space.s),
        // off the UI thread (7 days to the sub-sub take seconds), cached by its inputs; the options stay usable
        Expanded(
          child: MediaQuery.removePadding( // the page's padding already clears the time pill
            context: context,
            removeBottom: true,
            child: Slow<List<KpChange>>(
            args: ('kpEphemeris', fromJd, toJd, lat, lon, aya, node, withLagna, withPlanets, withSubsub),
            call: () => kpEphemeris(fromJd: fromJd, toJd: toJd, lat: lat, lon: lon, ayanamsa: aya, trueNode: node,
                lagna: withLagna, planets: ['moon', if (withPlanets) ...others], subsub: withSubsub),
            builder: results,
          ),
          ),
        ),
      ]),
    );
  }
}
