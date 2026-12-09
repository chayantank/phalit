import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../l10n/glossary.g.dart';
import '../l10n/terms.dart';

// The one place dates, times, zones, spans and numbers are formatted. Digits stay Western
// in both languages (decision 3). Times are wall clock with the zone named: the chart's zone for natal facts and
// periods ([atPlace]), the user's home zone for the time cursor ([atHome]); UT only where a screen asks for it.

/// Degrees as 12°04′05″ (E5: prime and double prime). Truncated, not rounded, so a value never shows past a sign or
/// nakshatra boundary. [seconds]: false gives 12°04′.
String dms(double deg, {bool seconds = true}) {
  final s = (deg * 3600).floor();
  return '${s ~/ 3600}°${_two(s ~/ 60 % 60)}′${seconds ? '${_two(s % 60)}″' : ''}';
}

/// A sign (0 = Aries) in a table or text: the abbreviation, but the full name in Devanagari, whose abbreviations are
/// not words. Charts keep their short forms.
String signText(Terms t, int i) => t.hindi && (Terms.labelsHindi ?? true) ? t.sign(i) : t.signAbbr(i);

/// A sidereal longitude as sign + degrees in the sign: "Ge 9°36′19″" / "मिथुन 9°36′19″" ([signText]).
String signDms(Terms t, double lon, {bool seconds = true}) {
  final l = lon % 360;
  return '${signText(t, l ~/ 30)} ${dms(l % 30, seconds: seconds)}';
}

String _two(int n) => n.toString().padLeft(2, '0');

/// 07-12-2026 (DD-MM-YYYY). [weekday]: the Terms to add the weekday in, "07-12-2026 (Monday)" / "(सोमवार)".
String dmy(DateTime d, {Terms? weekday}) => '${_two(d.day)}-${_two(d.month)}-${d.year.toString().padLeft(4, '0')}'
    '${weekday == null ? '' : ' (${weekday.name(G.vara, glossary['varas']!.keys.elementAt(d.weekday % 7))})'}';

/// 06:30 (24 h), or 06:30:15.
String hhmm(DateTime d, {bool seconds = false}) => '${_two(d.hour)}:${_two(d.minute)}${seconds ? ':${_two(d.second)}' : ''}';

/// Date and 24 h time: 07-12-2026 06:30. Pass the wall clock you want shown.
String dateTime(DateTime d, {bool time = true, bool seconds = false, Terms? weekday}) =>
    time ? '${dmy(d, weekday: weekday)} ${hhmm(d, seconds: seconds)}' : dmy(d, weekday: weekday);

/// An instant as a wall clock and the zone's short name.
typedef Wall = ({DateTime local, String zone});

/// Date and time with the zone: "07-12-2026 12:00 IST".
String zoned(Wall w, {bool time = true, Terms? weekday}) => '${dateTime(w.local, time: time, weekday: weekday)} ${w.zone}';

/// [utc] at a chart's place by the engine's zone rules (the ones the Dasha, Transit and Panchang views use, so one
/// period has one date on every screen). A manual or unknown zone falls back to UT.
Wall atPlace(Engine e, DateTime utc, String tz, double lat, double lon) {
  try {
    final r = e.toLocal(naiveSeconds(utc), Place(id: 0, name: '', lat: lat, lon: lon, population: 0, tz: tz));
    return (local: fromNaive(r.local.toInt()), zone: zoneAbbr(r.zoneName, r.offset.toInt()));
  } catch (_) {
    return (local: utc, zone: 'UT');
  }
}

/// [utc] in the user's home zone (the device's), for the time cursor.
Wall atHome(DateTime utc) {
  final l = utc.toLocal();
  final n = l.timeZoneName; // "IST" on macOS/Linux, "India Standard Time" on Windows
  final z = n.contains(' ') ? n.split(' ').where((w) => w.isNotEmpty).map((w) => w[0]).join().toUpperCase() : n;
  return (local: DateTime.utc(l.year, l.month, l.day, l.hour, l.minute, l.second), zone: z == 'UTC' || z == 'GMT' ? 'UT' : z);
}

/// A stored place in the UI language: Hindi drops the ", IN" country code (the names stay as stored).
String placeText(Terms t, String place) => t.hindi ? place.replaceFirst(RegExp(r',\s*[A-Z]{2}$'), '') : place;

/// A stored "YYYY-MM-DDTHH:MM:SS" wall clock (birthLocal) as a DateTime to format. Lenient: an imported value
/// without seconds or with a zone reads as its wall clock; an unreadable one as year 1, never a crash in build (code
/// review r1b P1-6).
DateTime naive(String local) {
  final d = DateTime.tryParse(local.length > 19 ? local.substring(0, 19) : local) ?? DateTime(1);
  return DateTime.utc(d.year, d.month, d.day, d.hour, d.minute, d.second);
}

/// A chart's birth moment as entered, in its own zone: "12-03-1985 (Tuesday) 08:45 IST"; seconds only when given (the
/// Now chart's clock seconds are not: the time bar shows them).
String birthText(ChartRecord r, {Terms? weekday}) {
  final d = naive(r.birthLocal);
  return '${dateTime(d, seconds: d.second != 0 && r.kind != 'now', weekday: weekday)} ${zoneAbbr('${r.tzChoice?['label'] ?? r.tzZone}', r.utcOffsetS)}';
}

/// A Julian day (UT) at a chart's place ([atPlace]); a typed offset (zone "manual") as that fixed offset.
Wall atChart(Engine e, ChartRecord r, double jd) => r.tzZone == 'manual'
    ? (local: utcFromJd(jd).add(Duration(seconds: r.utcOffsetS)), zone: 'UTC${utcOffset(r.utcOffsetS)}')
    : atPlace(e, utcFromJd(jd), r.tzZone, r.lat, r.lon);

/// The engine's zone name as a short label: "Asia/Kolkata (IST)" -> IST, "Asia/Kolkata (+0630)" -> UTC+06:30,
/// "LMT (place longitude)" -> LMT, "Indian Standard Time" -> IST, "Bombay Time (municipal clocks)" -> Bombay Time.
String zoneAbbr(String name, [int? offsetS]) {
  final paren = RegExp(r'\(([^)]*)\)\s*$').firstMatch(name)?[1];
  if (name.startsWith('LMT') || name.startsWith('Local mean time')) return 'LMT';
  if (name == 'Indian Standard Time') return 'IST';
  if (paren != null && RegExp(r'^[A-Z]{2,5}$').hasMatch(paren)) return paren;
  if (paren != null && RegExp(r'^[+-]\d{2,4}$').hasMatch(paren) || name.contains('/') && paren == null) {
    return offsetS == null ? name : 'UTC${utcOffset(offsetS)}';
  }
  return name.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '');
}

/// A zone with its offset, once: "IST (UTC+05:30)", "UTC+06:30", "LMT (UTC+05:21:10)".
String zoneText(String name, int offsetS) {
  final z = zoneAbbr(name, offsetS);
  return z.startsWith('UTC') ? z : '$z (UTC${utcOffset(offsetS)})';
}

/// The engine's time-zone warnings (English) in the UI language, with the date as DD-MM-YYYY; other warnings (the
/// historical rules' notes) as they are.
String zoneWarning(L l, String w) {
  final m = RegExp(r'^(\d{4})-(\d\d)-(\d\d) (\d\d:\d\d) (occurs twice|never occurred)').firstMatch(w);
  if (m != null) {
    final when = '${m[3]}-${m[2]}-${m[1]} ${m[4]}';
    return m[5] == 'occurs twice' ? l.shellTzFold(when) : l.shellTzGap(when);
  }
  if (w.startsWith('Before standard time here')) return l.shellTzLmt;
  if (w.startsWith('Within 3 h of a clock change')) return l.shellTzNearChange;
  return w;
}

/// A UT offset in seconds as +05:30 (seconds shown only when not whole minutes).
String utcOffset(int s) {
  final a = s.abs();
  final base = '${s < 0 ? '-' : '+'}${_two(a ~/ 3600)}:${_two(a % 3600 ~/ 60)}';
  return a % 60 == 0 ? base : '$base:${_two(a % 60)}';
}

/// A span of years as "10 y 4 m 20 d" / "10 वर्ष 4 मास 20 दिन" (months of 1/12 year, days of 1/30 month, truncated).
String yearsSpan(L l, double years) {
  final m = years * 12;
  return l.uiSpan(years.floor(), m.floor() - years.floor() * 12, ((m - m.floor()) * 30).floor());
}

/// A count with Indian digit grouping: 31,24,458.
String grouped(num n) => NumberFormat.decimalPattern('en_IN').format(n);

/// A longitude in a table or label: sign abbreviation in the UI language, degrees, tabular digits.
/// [inSign]: false shows only the degrees within the sign.
class DegreeText extends StatelessWidget {
  const DegreeText(this.lon, {super.key, this.inSign = true, this.seconds = true, this.style});
  final double lon;
  final bool inSign, seconds;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text(inSign ? signDms(Terms.of(context), lon, seconds: seconds) : dms(lon % 30, seconds: seconds), style: style);
}

/// A date (and time) in the app's one format. Pass the wall-clock DateTime you want shown; [zone] is appended
/// ("IST", "UT") so a time is never ambiguous.
class DateTimeText extends StatelessWidget {
  const DateTimeText(this.value, {super.key, this.time = true, this.seconds = false, this.zone, this.style});
  final DateTime value;
  final bool time, seconds;
  final String? zone;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text('${dateTime(value, time: time, seconds: seconds)}${zone == null ? '' : ' $zone'}', style: style);
}

/// A dasha chain "Me–Su–Ve" (en dashes) everywhere.
String dashaChain(List<String> ids, Terms t) => ids.map(t.planetAbbr).join('–');
