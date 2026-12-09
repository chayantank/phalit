import '../data/engine.dart';
import '../l10n/app_localizations.dart';

const planetKeys = ['lagna', 'sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu'];

/// Two-letter planet abbreviation in the UI language (design 0.5).
String abbr(L l, String planet) => l.planetAbbr.split(',')[planetKeys.indexOf(planet)];

/// Short sign name in the UI language, 0 = Aries.
String signName(L l, int sign) => l.signAbbr.split(',')[sign];

/// Degrees as d°mm'ss" (truncated, not rounded, so a value never shows past a boundary).
String dmsDeg(double deg) {
  final s = (deg * 3600).floor();
  return "${s ~/ 3600}°${two(s ~/ 60 % 60)}'${two(s % 60)}\"";
}

/// Degrees within the sign.
String dms(double lon) => dmsDeg(lon % 30);

/// "purva_ashadha" -> "Purva Ashadha" (engine names are transliterations, not translated).
String title(String key) => key.split('_').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');

String two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime t) => '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}';
String ymdhm(DateTime t) => '${ymd(t)} ${two(t.hour)}:${two(t.minute)}';

/// A JD as UT date and time.
String jdUt(double jd) => '${ymdhm(utcFromJd(jd))} UT';

/// A UT offset in seconds as +05:30 (seconds shown only when not whole minutes).
String offset(int s) {
  final a = s.abs();
  final base = '${s < 0 ? '-' : '+'}${two(a ~/ 3600)}:${two(a % 3600 ~/ 60)}';
  return a % 60 == 0 ? base : '$base:${two(a % 60)}';
}
