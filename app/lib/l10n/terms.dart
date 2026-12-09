/// Astrological names (planets, signs, nakshatras, ...) in the UI language and names mode, from
/// content/i18n/glossary.yaml (generated into glossary.g.dart by tool/gen_terms.dart). Never put these names in the
/// ARB files: the glossary is the one reviewed source.
///
///   final t = Terms.of(context);
///   t.planet('jupiter')   // Jupiter | Guru (names: sanskrit) | गुरु (Hindi UI)
///   t.planetAbbr('jupiter') // Ju | गु
///   t.sign(0), t.signAbbr(0), t.nakshatra('Purva Phalguni'), t.tithi(16), t.varga(9) ...
library;

import 'package:flutter/widgets.dart';

import 'glossary.g.dart';

/// Decision 3: English names ("Jupiter") or Sanskrit names ("Guru") in the English UI. The Hindi UI always uses the
/// Hindi (Devanagari) names.
enum Names { english, sanskrit }

/// Glossary groups ([Terms.name] and [Terms.abbr]).
enum G {
  graha('grahas'), rashi('rashis'), nakshatra('nakshatras'), paksha('pakshas'), tithi('tithis'), yoga('yogas'),
  karana('karanas'), vara('varas'), varga('vargas'), dasha('dashas'), dashaLevel('dashas_levels'), bhava('bhavas'),
  karaka('karakas'), upagraha('upagrahas'), term('chart_terms'), masa('masas'), samvatsara('samvatsaras');

  const G(this.key);
  final String key;
}

class Terms {
  const Terms({this.hindi = false, this.names = Names.english});
  final bool hindi;
  final Names names;

  /// The chart-and-table label language for abbreviations: true Devanagari, false Latin, null as the
  /// UI. Set by AppSettings with the charts' chartLabelScript.
  static bool? labelsHindi;

  /// The terms for the context's locale and the app's names mode ([TermsScope]; English names without one).
  static Terms of(BuildContext context) => Terms(
        hindi: Localizations.maybeLocaleOf(context)?.languageCode == 'hi',
        names: context.dependOnInheritedWidgetOfExactType<TermsScope>()?.names ?? Names.english,
      );

  /// Engine ids come as 'purva_phalguni', 'Purva Phalguni' or 'jupiter'; the glossary keys are lower_snake.
  static String _key(String id) => id.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');

  /// Full name; an id the glossary lacks is shown title-cased rather than dropped.
  String name(G g, String id) {
    final t = glossary[g.key]?[_key(id)] ?? glossary[g.key]?[id];
    if (t == null) return _title(id);
    return hindi ? t.$3 : names == Names.sanskrit ? t.$2 : t.$1;
  }

  /// Chart abbreviation (Su, सू); the full name where the glossary has none.
  String abbr(G g, String id) {
    final t = glossary[g.key]?[_key(id)] ?? glossary[g.key]?[id];
    if (t == null) return _title(id);
    return ((labelsHindi ?? hindi) ? t.$5 ?? t.$4 : t.$4) ?? name(g, id);
  }

  /// The glossary marks this spelling or abbreviation as not yet checked by a reviewer.
  bool draft(G g, String id) => glossary[g.key]?[_key(id)]?.$6 ?? false;

  static final _signs = glossary['rashis']!.keys.toList();

  /// Planets by engine id ('sun' .. 'ketu', 'uranus' ..); 'lagna' gives the ascendant.
  String planet(String id) => id == 'lagna' ? name(G.term, id) : name(G.graha, id);
  String planetAbbr(String id) => id == 'lagna' ? abbr(G.term, id) : abbr(G.graha, id);

  /// Signs by number, 0 = Aries.
  String sign(int i) => name(G.rashi, _signs[i % 12]);
  String signAbbr(int i) => abbr(G.rashi, _signs[i % 12]);

  String nakshatra(String id) => name(G.nakshatra, id);

  /// Nakshatras by number, 0 = Ashwini (the glossary's first 27, in order).
  String nakshatraAt(int i) => name(G.nakshatra, _naks[i % 27]);
  static final _naks = glossary['nakshatras']!.keys.take(27).toList();

  /// Tithi 1..30 (1-15 shukla, 16-30 krishna).
  String tithi(int n) => name(G.tithi, '$n');
  String paksha(String id) => name(G.paksha, id);
  String yoga(String id) => name(G.yoga, id);
  String karana(String id) => name(G.karana, id);
  String vara(String id) => name(G.vara, id);

  /// Varga by its D number: varga(9) = Navamsa.
  String varga(int n) => name(G.varga, 'D$n');
  String dasha(String id) => name(G.dasha, id);
  String dashaLevel(String id) => name(G.dashaLevel, id);

  /// House 1..12.
  String bhava(int n) => name(G.bhava, '$n');
  String karaka(String id) => name(G.karaka, id);
  String karakaAbbr(String id) => abbr(G.karaka, id);

  /// Upagraha by the engine's token ('mandi', 'mandi_pd', 'dhuma', ...).
  String upagraha(String token) => name(G.upagraha, token);

  /// Chart terms: lagna, retrograde, combust, exalted, debilitated, own, moolatrikona, vargottama, friend, ...
  String term(String id) => name(G.term, id);
  String termAbbr(String id) => abbr(G.term, id);

  static String _title(String id) =>
      id.split(RegExp('[_ ]')).map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
}

/// Puts the app's names mode above the UI (lib/shell/app.dart); [Terms.of] reads it.
class TermsScope extends InheritedWidget {
  const TermsScope({super.key, required this.names, required super.child});
  final Names names;

  @override
  bool updateShouldNotify(TermsScope old) => old.names != names;
}
