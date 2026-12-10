/// The phone home ("आज"): today's panchang strip for the home place, the client search and each client's running
/// dasha.
library;

import 'package:material_ui/material_ui.dart';

import '../data/db.dart' show ChartDb, ChartRecord, nameKeys;
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/profiles.dart';
import '../src/rust/api/time.dart' as rs;
import '../ui/ui.dart';
import '../views/time/time_common.dart';

/// Today's panchang by place and day once computed, and the computations running.
final _today = <Object, rs.PanchangView?>{};
final _todayRunning = <Object, Future<void>>{};

/// Today's tithi, nakshatra, yoga, karana, vara, sunrise and sunset and Rahu kalam at [place]; off the UI thread,
/// once a day. [onTap]: the full panchang.
class TodayStrip extends StatelessWidget {
  const TodayStrip({super.key, required this.place, required this.profile, required this.onTap});
  final Place place;
  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = place, now = DateTime.now();
    // off the UI thread, once per day and place; nothing (no progress bar) until it is there
    final k = (p.lat, p.lon, p.tz, dmy(now), profile.sunrise, profile.ayanamsa);
    if (_today.containsKey(k)) return _today[k] == null ? const SizedBox.shrink() : _strip(context, _today[k]!);
    final running = _todayRunning.putIfAbsent(k, () async {
      try {
        _today[k] = await rs.panchang(lat: p.lat, lon: p.lon, tz: p.tz, atJd: jdOf(now), sunrise: profile.sunrise,
            month: 'amanta', karana: 'brihat_samhita', abhijit: false, ayanamsa: profile.ayanamsa,
            country: p.country, admin1: p.admin1, hora: 'equal');
      } catch (_) {
        _today[k] = null; // no strip rather than an error on the home page
      }
    });
    return FutureBuilder(
      future: running,
      builder: (context, _) => _today[k] == null ? const SizedBox.shrink() : _strip(context, _today[k]!),
    );
  }

  Widget _strip(BuildContext context, rs.PanchangView v) {
    final l = L.of(context), t = Terms.of(context), tt = Theme.of(context).textTheme, tok = context.tokens;
    final jd = jdOf(DateTime.now());
    // the limb running now, with its end ("शुक्ल पंचमी 14:22 तक"; after today "कल 11:23 तक" or the date)
    String limb(List<rs.Limb> ls, String Function(int i) name) {
      final i = ls.indexWhere((x) => x.end.jd > jd);
      return i < 0 ? '' : '${name(i)} (${l.shellUntil(limbEnd(l, ls[i].end, v.date))})';
    }

    final rahu = v.kalas.where((k) => k.id == 'rahu_kalam').firstOrNull;
    final lines = [
      '${l.timeTithi}: ${limb(v.tithi, (i) => '${fromEn(t, G.paksha, v.paksha[i])} ${t.tithi(v.tithi[i].number)}')}',
      '${l.nakshatra}: ${limb(v.nakshatra, (i) => fromEn(t, G.nakshatra, v.nakshatra[i].name))}',
      '${l.yoga}: ${limb(v.yoga, (i) => fromEn(t, G.yoga, v.yoga[i].name))} · '
          '${l.karana}: ${limb(v.karana, (i) => fromEn(t, G.karana, v.karana[i].name))}',
      '${l.sunrise} ${hm(v.sunrise)} · ${l.sunset} ${hm(v.sunset)}'
          '${rahu == null ? '' : ' · ${l.timeRahuKalam} ${hm(rahu.start)}–${hm(rahu.end)}'}',
    ];
    final title = '${l.homeToday(placeLabel(place, hindi: t.hindi).split(',').first)} · '
        '${fromEn(t, G.vara, v.vara)} ${dmy(DateTime.parse(v.date))}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.s),
      child: Material(
        color: tok.sunken,
        borderRadius: BorderRadius.circular(Radii.control),
        child: InkWell(
          key: const ValueKey('todayStrip'),
          borderRadius: BorderRadius.circular(Radii.control),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title, style: tt.titleSmall!.copyWith(color: tok.accent))),
                Icon(Icons.chevron_right, color: tok.muted),
              ]),
              const SizedBox(height: Space.xs),
              for (final s in lines) Text(s, style: tt.bodySmall),
            ]),
          ),
        ),
      ),
    );
  }
}

/// When a panchang limb ends, seen from [today] (the strip's date, YYYY-MM-DD): "11:23" today, "tomorrow 11:23",
/// else with the date: an end at 11:23 read at 17:44 must not look already past.
String limbEnd(L l, rs.Moment m, String today) {
  final w = wall(m), d = DateTime.parse(today);
  final days = DateTime.utc(w.year, w.month, w.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  return days == 0 ? hm(m) : days == 1 ? l.v111Tomorrow(hm(m)) : '${dmy(w)} ${hm(m)}';
}

final _dashaOf = <String, (List<String>, double)?>{};

/// A client's running mahadasha and antardasha lords and the antardasha's end (UT Julian day), computed once per
/// birth and profile; null on an error.
(List<String>, double)? runningDasha(Engine e, ChartRecord r) => _dashaOf.putIfAbsent('${r.id} ${r.jdUt} ${r.profileId}', () {
      try {
        final p = profileById(r.profileId);
        final d = e
            .compute(r.jdUt, r.lat, r.lon,
                ayanamsa: p.ayanamsa, trueNode: p.trueNode, nowJd: jdFromUtc(DateTime.now().toUtc()), year: p.year)
            .dasha;
        return d.length < 2 ? null : ([d[0].lord, d[1].lord], d[1].endJd);
      } catch (_) {
        return null;
      }
    });

/// "बु–के · 12-03-2028 तक": the running MD–AD and the antardasha's end at the birth place's offset.
String? dashaTag(BuildContext context, Engine e, ChartRecord r) {
  final d = runningDasha(e, r);
  if (d == null) return null;
  final end = utcFromJd(d.$2).add(Duration(seconds: r.utcOffsetS));
  return '${dashaChain(d.$1, Terms.of(context))} · ${L.of(context).shellUntil(dmy(end))}';
}

/// Clients whose name, place, date, tags or notes contain [q], then those whose name sounds like it in the other
/// script ("रमेश" finds "Ramesh Kumar", "sunita" finds "सुनीता").
List<ChartRecord> searchClients(ChartDb db, String q) {
  final plain = db.list(query: q);
  final keys = nameKeys(q);
  if (keys.isEmpty) return plain;
  final ids = {for (final c in plain) c.id};
  return [
    ...plain,
    ...db.list().where((c) => !ids.contains(c.id) && keys.every((k) => nameKeys(c.name).any((n) => n.startsWith(k)))),
  ];
}
