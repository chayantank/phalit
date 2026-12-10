/// Plain input model for [KundliChart]. Signs are 0-based (Aries = 0), houses 1-based.
library;

import '../l10n/glossary.g.dart';

enum ChartStyle { north, south, east }

/// Script for body abbreviations. Sign names in Semantics stay English for now.
enum ChartScript { latin, devanagari }

/// The chart-label language setting, set by AppSettings; null follows the UI language. Applied in the
/// label and marker lookups below, so every chart and legend follows it.
ChartScript? chartLabelScript;

const signNames = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo',
  'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];

/// Full names (for Semantics) of the usual two-letter abbreviations.
const bodyNames = {
  'As': 'Ascendant', 'Su': 'Sun', 'Mo': 'Moon', 'Ma': 'Mars', 'Me': 'Mercury',
  'Ju': 'Jupiter', 'Ve': 'Venus', 'Sa': 'Saturn', 'Ra': 'Rahu', 'Ke': 'Ketu',
  'Ur': 'Uranus', 'Ne': 'Neptune', 'Pl': 'Pluto', 'Gk': 'Gulika', 'Md': 'Mandi',
};

/// Devanagari short forms, from the glossary (content/i18n/glossary.yaml): grahas and the lagna.
final devanagariAbbr = {
  for (final t in [...glossary['grahas']!.values, glossary['chart_terms']!['lagna']!]) t.$4!: t.$5!,
  'Gk': 'गु०', 'Md': 'मा', // upagrahas have no abbreviation in the glossary yet
};

/// Glossary graha id of a two-letter abbreviation ('Ju' -> 'jupiter'), for `Tokens.planet`.
final planetIds = {for (final e in glossary['grahas']!.entries) e.value.$4!: e.key};

/// State markers: always text, never colour alone.
enum BodyState { retrograde, combust, exalted, debilitated, vargottama, ownSign }

/// How retrograde is written: the ℞ glyph after the degree, a minus prefix on the abbreviation (`-Sa`), or an R
/// suffix (`SaR`). The other markers are the same in all three.
enum MarkerStyle { glyphs, minusPrefix, rSuffix }

/// Latin chart markers: retrograde, combust, exalted, debilitated, own sign, vargottama.
const latinMarkers = {
  BodyState.retrograde: '℞', BodyState.combust: 'c', BodyState.exalted: '↑',
  BodyState.debilitated: '↓', BodyState.vargottama: '◦', BodyState.ownSign: '□',
};

String _hi(String id) => glossary['chart_terms']![id]!.$5!;

/// Hindi: व and अ from the glossary's chart_terms; the glyphs need no translation.
final devanagariMarkers = {
  ...latinMarkers, BodyState.retrograde: _hi('retrograde'), BodyState.combust: _hi('combust'),
};

const _termIds = {
  BodyState.retrograde: 'retrograde', BodyState.combust: 'combust', BodyState.exalted: 'exalted',
  BodyState.debilitated: 'debilitated', BodyState.vargottama: 'vargottama', BodyState.ownSign: 'own',
};

/// Legend words: short English or the glossary's Hindi.
String markerWord(BodyState s, ChartScript script) => (chartLabelScript ?? script) == ChartScript.devanagari
    ? glossary['chart_terms']![_termIds[s]!]!.$3
    : const {
        BodyState.retrograde: 'retro', BodyState.combust: 'combust', BodyState.exalted: 'exalt',
        BodyState.debilitated: 'debil', BodyState.vargottama: 'vargottama', BodyState.ownSign: 'own',
      }[s]!;

/// The full word, for the legend's tooltip.
String markerName(BodyState s, ChartScript script) =>
    (chartLabelScript ?? script) == ChartScript.devanagari ? markerWord(s, script) : glossary['chart_terms']![_termIds[s]!]!.$1;

/// The marker text for [s] in [style] (retrograde differs by style).
String marker(BodyState s, ChartScript script, MarkerStyle style) => _marker(s, chartLabelScript ?? script, style);
String _marker(BodyState s, ChartScript script, MarkerStyle style) => s != BodyState.retrograde
    ? (script == ChartScript.devanagari ? devanagariMarkers : latinMarkers)[s]!
    : switch (style) {
        MarkerStyle.glyphs => script == ChartScript.devanagari ? devanagariMarkers[s]! : '℞',
        MarkerStyle.minusPrefix => '-',
        MarkerStyle.rSuffix => script == ChartScript.devanagari ? devanagariMarkers[s]! : 'R',
      };

const stateWords = {
  BodyState.retrograde: 'retrograde', BodyState.combust: 'combust', BodyState.exalted: 'exalted',
  BodyState.debilitated: 'debilitated', BodyState.vargottama: 'vargottama', BodyState.ownSign: 'own sign',
};

class ChartBody {
  const ChartBody({
    required this.abbr,
    required this.sign,
    this.house,
    this.degree,
    this.name,
    this.devanagari,
    this.states = const {},
  });

  /// Two-letter English abbreviation, e.g. 'Su'. Also used for KP cusp marks ('C1').
  final String abbr;
  final int sign;

  /// 1..12. Null means whole-sign house counted from the ascendant. Set it for bhava/KP charts.
  final int? house;

  /// Longitude within the sign, 0..30.
  final double? degree;
  final String? name;
  final String? devanagari;
  final Set<BodyState> states;

  String get fullName => name ?? bodyNames[abbr] ?? abbr;

  /// "Ra 11°16′ ℞" (thin spaces, word joiners: a label never wraps inside itself).
  String label({ChartScript script = ChartScript.latin, bool degrees = false, MarkerStyle style = MarkerStyle.glyphs}) =>
      labelParts(script: script, degrees: degrees, style: style).where((p) => p.isNotEmpty).join(_wj);

  /// The label's abbreviation, degree and state markers (degree and markers may be empty, and start with a thin
  /// space); the chart styles them apart. The minus-prefix and R-suffix styles put retrograde on the abbreviation.
  List<String> labelParts(
      {ChartScript script = ChartScript.latin, bool degrees = false, MarkerStyle style = MarkerStyle.glyphs}) {
    script = chartLabelScript ?? script;
    final name = script == ChartScript.devanagari ? (devanagari ?? devanagariAbbr[abbr] ?? abbr) : abbr;
    final retro = states.contains(BodyState.retrograde) && style != MarkerStyle.glyphs;
    final r = marker(BodyState.retrograde, script, style);
    final markers = [
      for (final s in BodyState.values)
        if (states.contains(s) && !(retro && s == BodyState.retrograde)) marker(s, script, style),
    ].join(_thin); // apart: "व अ" never reads as a word
    return [
      retro && style == MarkerStyle.minusPrefix ? '$r$name' : retro ? '$name$r' : name,
      degrees && degree != null ? '$_thin${formatDegree(degree!).split('').join(_wj)}' : '',
      markers.isEmpty ? '' : '$_thin$markers',
    ];
  }

  /// "Rahu 11°16′ retrograde" (screen readers); [hindi]: the glossary's words ("राहु 11°16′ वक्री", "लग्न 5°10′").
  String spoken({bool hindi = false}) => [
        !hindi || name != null
            ? fullName
            : abbr == 'As'
            ? glossary['chart_terms']!['lagna']!.$3
            : glossary['grahas']![fullName.toLowerCase()]?.$3 ?? fullName,
        if (degree != null) formatDegree(degree!),
        for (final s in BodyState.values)
          if (states.contains(s)) hindi ? glossary['chart_terms']![_termIds[s]!]!.$3 : stateWords[s]!,
      ].join(' ');
}

/// Word joiner: the line breaker otherwise splits "16′" and "′(R)" in narrow cells.
const _wj = '⁠';

/// Thin space between abbreviation, degree and markers, joined so it never breaks.
const _thin = '\u2009$_wj';

String formatDegree(double d) {
  final m = (d * 60).floor();
  return '${m ~/ 60}°${(m % 60).toString().padLeft(2, '0')}′';
}

class ChartData {
  const ChartData({
    required this.ascendantSign,
    this.ascendantDegree,
    this.bodies = const [],
    this.overlay = const [],
    this.cuspSigns,
    this.title,
  }) : assert(ascendantSign >= 0 && ascendantSign < 12);

  final int ascendantSign;
  final double? ascendantDegree;

  /// Natal (or varga) bodies.
  final List<ChartBody> bodies;

  /// Second label set, e.g. transits: an outer ring in South/East, "t"-prefixed labels in North.
  final List<ChartBody> overlay;

  /// Sign on each cusp 1..12 for bhava/KP charts (North shows these numbers). Null = whole sign.
  final List<int>? cuspSigns;

  /// Shown in the centre of South/East charts, e.g. 'D9 Navamsa'.
  final String? title;

  int signOfHouse(int house) => cuspSigns?[house - 1] ?? (ascendantSign + house - 1) % 12;

  int houseOf(ChartBody b) => b.house ?? (b.sign - ascendantSign) % 12 + 1;

  /// House whose cusp falls in [sign]; whole-sign house if none does.
  int houseOfSign(int sign) {
    final i = cuspSigns?.indexOf(sign) ?? -1;
    return i >= 0 ? i + 1 : (sign - ascendantSign) % 12 + 1;
  }

  ChartBody get ascendant => ChartBody(abbr: 'As', sign: ascendantSign, house: 1, degree: ascendantDegree);
}
