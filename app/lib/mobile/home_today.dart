/// The phone home's parts: today's panchang card for the home place, the feature tiles, the client search and each
/// client's running dasha.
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
/// once a day. [onTap]: the full panchang. Only for a chosen home place: see [TodayPrompt].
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
    final rahuNow = rahu != null && rahu.start.jd <= jd && jd < rahu.end.jd;
    // a stored place may lack its Hindi name: the atlas has it ("नई दिल्ली", not "New Delhi")
    final at = place.nameHi == null && place.id != 0 ? ChartDb.resolvePlace?.call(place.id) ?? place : place;
    final hora = v.horas.where((h) => h.start.jd <= jd && jd < h.end.jd).firstOrNull;
    final title = '${l.homeToday(placeLabel(at, hindi: t.hindi).split(',').first)} · '
        '${fromEn(t, G.vara, v.vara)} ${dmy(DateTime.parse(v.date))}';
    final body = tt.bodyMedium!, label = tt.bodyMedium!.copyWith(color: tok.muted);
    // label then value: the eye finds tithi and nakshatra at the left edge
    Widget line(String k, String val, {Widget? badge}) => Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: '$k  ', style: label),
        TextSpan(text: val, style: body),
        if (badge != null) ...[
          const TextSpan(text: '  '),
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: badge),
        ],
      ])),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.s),
      child: Material(
        color: tok.selection,
        borderRadius: BorderRadius.circular(Radii.panel),
        child: InkWell(
          key: const ValueKey('todayStrip'),
          borderRadius: BorderRadius.circular(Radii.panel),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.m, Space.l),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title, style: tt.titleSmall!.copyWith(color: tok.accent))),
                Icon(Icons.chevron_right, color: tok.muted),
              ]),
              const SizedBox(height: Space.s),
              line(l.timeTithi, limb(v.tithi, (i) => '${fromEn(t, G.paksha, v.paksha[i])} ${t.tithi(v.tithi[i].number)}')),
              line(l.nakshatra, limb(v.nakshatra, (i) => fromEn(t, G.nakshatra, v.nakshatra[i].name))),
              if (hora != null)
                line(l.home2Hora,'${t.planet(hora.id)} (${l.shellUntil(limbEnd(l, hora.end, v.date))})'),
              line(l.sunrise, '${hm(v.sunrise)}  ·  ${l.sunset} ${hm(v.sunset)}'),
              if (rahu != null)
                line(
                  l.timeRahuKalam,
                  '${hm(rahu.start)}–${hm(rahu.end)}',
                  // running now: said in words as well as colour
                  badge: rahuNow
                      ? DecoratedBox(
                          decoration: BoxDecoration(color: tok.badBg, borderRadius: BorderRadius.circular(Radii.control)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
                            child: Text(l.home2Now, style: tt.labelMedium!.copyWith(color: tok.bad)),
                          ),
                        )
                      : null,
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The today card before a home place is chosen: no panchang for a guessed city, the city to choose instead.
class TodayPrompt extends StatelessWidget {
  const TodayPrompt({super.key, required this.onPick});
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), tt = Theme.of(context).textTheme, tok = context.tokens;
    return Padding(
      key: const ValueKey('todayPrompt'),
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.s),
      child: Material(
        color: tok.selection,
        borderRadius: BorderRadius.circular(Radii.panel),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.wb_sunny_outlined, color: tok.accent),
              const SizedBox(width: Space.m),
              Expanded(child: Text(l.pol1PickCityPrompt, style: tt.titleSmall!.copyWith(color: tok.accent))),
            ]),
            const SizedBox(height: Space.l),
            OutlinedButton.icon(
              key: const ValueKey('pickHomePlace'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: tok.panel),
              onPressed: onPick,
              icon: const Icon(Icons.place_outlined),
              label: Text(l.pol1PickCity, style: tt.titleSmall),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The feature tiles: an icon over a label, as many columns as fit at the text size (4 on a phone, 2-3 at
/// large text, 6 in landscape); a row is as tall as its tallest label, so nothing clips. [compact] (home, under the
/// clients): a smaller icon with no disc around it.
class FeatureGrid extends StatelessWidget {
  const FeatureGrid(this.tiles, {super.key, this.compact = false});
  final List<(String id, IconData icon, String label, VoidCallback onTap)> tiles;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens, tt = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.m),
      child: LayoutBuilder(builder: (context, box) {
        // whole rows: 6, 4, 3 or 2 columns, the most that fit (12 tiles never leave two alone on a row)
        final fit = box.maxWidth / (76 * scale);
        final cols = [6, 4, 3].firstWhere((n) => n <= fit, orElse: () => 2);
        Widget tile((String, IconData, String, VoidCallback) x) => Padding(
          padding: EdgeInsets.all(compact ? Space.xs : Space.s),
          child: Material(
            color: tok.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.panel),
              side: BorderSide(color: tok.line),
            ),
            child: InkWell(
              key: ValueKey('tile_${x.$1}'),
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel)),
              onTap: x.$4,
              child: Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(Space.xs, Space.m, Space.xs, Space.s)
                    : const EdgeInsets.fromLTRB(Space.xs, Space.l, Space.xs, Space.m),
                child: Column(children: [
                  if (compact)
                    Icon(x.$2, size: 22, color: tok.accent)
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(color: tok.selection, shape: BoxShape.circle),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m + Space.xs),
                        child: Icon(x.$2, size: 24, color: tok.accent),
                      ),
                    ),
                  SizedBox(height: compact ? Space.xs : Space.m),
                  // one long word ("Ashtakavarga") shrinks to fit rather than breaking mid-word
                  x.$3.contains(' ')
                      ? Text(x.$3, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: tt.labelLarge)
                      : FittedBox(fit: BoxFit.scaleDown, child: Text(x.$3, maxLines: 1, style: tt.labelLarge)),
                ]),
              ),
            ),
          ),
        );
        return Column(children: [
          for (var r = 0; r < tiles.length; r += cols)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var c = r; c < r + cols; c++)
                  Expanded(child: c < tiles.length ? tile(tiles[c]) : const SizedBox.shrink()),
              ]),
            ),
        ]);
      }),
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

/// Clients whose phone has the digits of [q] (when [q] is a number), then those whose name, place, date, tags or notes
/// contain [q], then those whose name sounds like it in the other script ("रमेश" finds "Ramesh Kumar", "sunita" finds
/// "सुनीता").
List<ChartRecord> searchClients(ChartDb db, String q) {
  // a phone number, any way it is written: its digits anywhere in the client's ("9425" finds +91 94250 12345)
  final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
  final byPhone = digits.length >= 3 && RegExp(r'^[0-9+\-\s()]+$').hasMatch(q.trim())
      ? [for (final c in db.list()) if ((c.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '').contains(digits)) c]
      : const <ChartRecord>[];
  final plain = db.list(query: q);
  final keys = nameKeys(q);
  final ids = {for (final c in [...byPhone, ...plain]) c.id};
  return [
    ...byPhone,
    ...plain.where((c) => !byPhone.any((b) => b.id == c.id)),
    if (keys.isNotEmpty)
      ...db.list().where((c) => !ids.contains(c.id) && keys.every((k) => nameKeys(c.name).any((n) => n.startsWith(k)))),
  ];
}
