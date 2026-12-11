/// The phone home's parts: the one-line today card for the home place, the two big actions and the small ones, the
/// feature tiles (the chart's More tab), the chart search and each client's running dasha.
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

/// One friendly line for today at [place] ("आज: शुक्ल द्वितीया · मूल नक्षत्र · राहु काल 13:33–14:53"); off the UI
/// thread, once a day. [onTap]: the full panchang. Only for a chosen home place: see [TodayPrompt].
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
    final ti = v.tithi.indexWhere((x) => x.end.jd > jd), ni = v.nakshatra.indexWhere((x) => x.end.jd > jd);
    final n = ti < 0 ? 0 : v.tithi[ti].number;
    // "शुक्ल द्वितीया": the paksha's first word ("शुक्ल पक्ष", "Shukla paksha (waxing)"); none before पूर्णिमा, अमावस्या
    final tithi = ti < 0 ? null : n % 15 == 0 ? t.tithi(n) : '${fromEn(t, G.paksha, v.paksha[ti]).split(' ').first} ${t.tithi(n)}';
    final rahu = v.kalas.where((k) => k.id == 'rahu_kalam').firstOrNull;
    final rahuNow = rahu != null && rahu.start.jd <= jd && jd < rahu.end.jd;
    final parts = [
      ?tithi,
      if (ni >= 0) '${fromEn(t, G.nakshatra, v.nakshatra[ni].name)} ${l.nakshatra}',
      // "राहु काल" and "11:05–12:27" each wrap whole, never "राहु | काल" or "11:05– | 12:27"
      if (rahu != null) '${l.timeRahuKalam.replaceAll(' ', '\u00a0')} ${hm(rahu.start)}\u2060–\u2060${hm(rahu.end)}',
    ];
    // a stored place may lack its Hindi name: the atlas has it ("नई दिल्ली", not "New Delhi")
    final at = place.nameHi == null && place.id != 0 ? ChartDb.resolvePlace?.call(place.id) ?? place : place;
    return _HomeRow(
      key: const ValueKey('todayStrip'),
      icon: Icons.wb_sunny_outlined,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: '${l.hsToday}: ', style: tt.titleSmall!.copyWith(color: tok.accent)),
          TextSpan(text: parts.join(' · '), style: tt.bodyMedium),
          // running now: said in words as well as colour
          if (rahuNow) TextSpan(text: ' (${l.home2Now})', style: tt.bodyMedium!.copyWith(color: tok.bad)),
        ])),
        Text(
          '${placeLabel(at, hindi: t.hindi).split(',').first} · ${fromEn(t, G.vara, v.vara)}',
          style: tt.bodySmall!.copyWith(color: tok.muted),
        ),
      ]),
    );
  }
}

/// The today card before a home place is chosen: no panchang for a guessed city, one quiet line asking for it.
class TodayPrompt extends StatelessWidget {
  const TodayPrompt({super.key, required this.onPick});
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return _HomeRow(
      key: const ValueKey('todayPrompt'),
      icon: Icons.wb_sunny_outlined,
      onTap: onPick,
      child: Text(L.of(context).pol1PickCityPrompt, key: const ValueKey('pickHomePlace'), style: tt.bodyMedium),
    );
  }
}

/// A quiet tappable row on home: an accent icon, [child], a chevron.
class _HomeRow extends StatelessWidget {
  const _HomeRow({super.key, required this.icon, required this.child, required this.onTap});
  final IconData icon;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.m, Space.xl, 0),
      child: Material(
        color: tok.sunken,
        borderRadius: BorderRadius.circular(HomeCard.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(HomeCard.radius),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.s, Space.m),
              child: Row(children: [
                Icon(icon, size: 20, color: tok.accent),
                const SizedBox(width: Space.l),
                Expanded(child: child),
                Icon(Icons.chevron_right, color: tok.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of home's two big actions: an icon on a disc, a title and one line on what it does; [filled] is the main one
/// (the accent colour). [badge]: a count beside the title. [row]: the icon beside the words (the cards one under the
/// other, at large text), not over them.
class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.filled = false,
    this.badge,
    this.row = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool filled;
  final String? badge;
  final bool row;

  /// Home's friendlier corners (the dense screens keep [Radii.panel]).
  static const radius = 16.0;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens, tt = Theme.of(context).textTheme, cs = Theme.of(context).colorScheme;
    final fg = filled ? cs.onPrimary : tok.text;
    final disc = DecoratedBox(
      decoration: BoxDecoration(color: filled ? cs.onPrimary.withValues(alpha: 0.18) : tok.panel, shape: BoxShape.circle),
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: Icon(icon, size: 26, color: filled ? cs.onPrimary : tok.accent),
      ),
    );
    final count = badge == null
        ? null
        : DecoratedBox(
            decoration: BoxDecoration(color: tok.panel, borderRadius: BorderRadius.circular(radius)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.m + Space.xs, vertical: Space.xs),
              child: Text(badge!, style: tt.labelLarge!.copyWith(color: tok.accent)),
            ),
          );
    final words = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: tt.titleMedium!.copyWith(color: fg, fontWeight: FontWeight.w600)),
      const SizedBox(height: Space.xs),
      Text(subtitle, style: tt.bodySmall!.copyWith(color: filled ? fg.withValues(alpha: 0.85) : tok.muted)),
    ]);
    return Material(
      color: filled ? cs.primary : tok.selection,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: row
              ? Row(children: [
                  disc,
                  const SizedBox(width: Space.l),
                  Expanded(child: words),
                  ?count,
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [disc, const Spacer(), ?count]),
                  const SizedBox(height: Space.l),
                  words,
                ]),
        ),
      ),
    );
  }
}

/// A small action under the big ones: an icon over a short label, in a quiet outlined box; [row]: the icon beside the
/// label, full width (at large text, where three across would break their words).
class HomeShortcut extends StatelessWidget {
  const HomeShortcut({super.key, required this.icon, required this.label, required this.onTap, this.row = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool row;

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens, tt = Theme.of(context).textTheme;
    return Material(
      color: tok.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomeCard.radius),
        side: BorderSide(color: tok.line),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(HomeCard.radius)),
        onTap: onTap,
        child: Padding(
          padding: row ? const EdgeInsets.all(Space.l) : const EdgeInsets.fromLTRB(Space.s, Space.l, Space.s, Space.l),
          child: row
              ? Row(children: [
                  Icon(icon, size: 24, color: tok.accent),
                  const SizedBox(width: Space.l),
                  Expanded(child: Text(label, style: tt.labelLarge)),
                  Icon(Icons.chevron_right, color: tok.muted),
                ])
              : Column(children: [
                  Icon(icon, size: 24, color: tok.accent),
                  const SizedBox(height: Space.m),
                  Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: tt.labelLarge),
                ]),
        ),
      ),
    );
  }
}

/// The feature tiles: an icon over a label, as many columns as fit at the text size (4 on a phone, 2-3 at
/// large text, 6 in landscape); a row is as tall as its tallest label, so nothing clips.
class FeatureGrid extends StatelessWidget {
  const FeatureGrid(this.tiles, {super.key});
  final List<(String id, IconData icon, String label, VoidCallback onTap)> tiles;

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
          padding: const EdgeInsets.all(Space.s),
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
                padding: const EdgeInsets.fromLTRB(Space.xs, Space.l, Space.xs, Space.m),
                child: Column(children: [
                  DecoratedBox(
                    decoration: BoxDecoration(color: tok.selection, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.m + Space.xs),
                      child: Icon(x.$2, size: 24, color: tok.accent),
                    ),
                  ),
                  const SizedBox(height: Space.m),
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

/// "बुध–केतु · 12-03-2028 तक": the running MD–AD by name (a row's two letters read as a code) and the antardasha's end
/// at the birth place's offset.
String? dashaTag(BuildContext context, Engine e, ChartRecord r) {
  final d = runningDasha(e, r);
  if (d == null) return null;
  final end = utcFromJd(d.$2).add(Duration(seconds: r.utcOffsetS));
  return '${d.$1.map(Terms.of(context).planet).join('–')} · ${L.of(context).shellUntil(dmy(end))}';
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
