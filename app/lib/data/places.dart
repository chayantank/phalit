// Places as shown: in Hindi only a real Hindi name (GeoNames, or one the user gave the place), else the English one.
import '../src/rust/api/atlas.dart' show Place;

/// A place as shown ("भोपाल, मध्य प्रदेश"; English "Bhopal, Madhya Pradesh"): India without its country. In Hindi its
/// real Hindi label ([hindiLabelOf]) when it has one, else the English label: a guessed spelling is never shown. Use it
/// for every atlas place the UI or a report prints: chart places, the home place, horary places, search suggestions.
String placeLabel(Place p, {bool hindi = false}) =>
    (hindi ? hindiLabelOf(p) : null) ?? [p.name, ?p.admin1, if (p.country != 'IN') ?p.country].join(', ');

/// Hindi labels the user gave atlas places, by place id: [ChartDb] keeps them (table place_names_hi) and fills this.
final userPlaceHindi = <int, String>{};

/// A place's real Hindi label: the user's ([userPlaceHindi]), else the GeoNames one ([geoHindiLabelOf]); null if none.
String? hindiLabelOf(Place p) => userPlaceHindi[p.id] ?? geoHindiLabelOf(p);

/// The label from GeoNames' Hindi names ("जयपुर, राजस्थान", "लाहौर, पंजाब, पाकिस्तान"); null when the place has none.
String? geoHindiLabelOf(Place p) => p.nameHi == null
    ? null
    : [p.nameHi!, ?(p.admin1Hi ?? p.admin1), if (p.country != 'IN') ?(_countryHi[p.country] ?? p.country)].join(', ');

/// A suggestion for the chart form's Hindi name field, never shown as the place itself: the real names where there are
/// some, the rest read in Devanagari ([devanagariOf], South Asia only). Null when it would add nothing.
String? hindiGuessOf(Place p) {
  if (p.nameHi == null && !_southAsia.contains(p.country)) return null;
  final read = _southAsia.contains(p.country) ? devanagariOf : (String s) => s;
  final g = [
    p.nameHi ?? read(p.name),
    if (p.admin1Hi ?? p.admin1 case final a?) p.admin1Hi ?? read(a),
    if (p.country != 'IN') ?(_countryHi[p.country] ?? p.country),
  ].join(', ');
  return g == placeLabel(p) || !RegExp('[\u0900-\u097F]').hasMatch(g) ? null : g;
}

/// Countries whose Latin place names are readings of Indic (or Urdu) names, so [devanagariOf] gives a fair spelling.
const _southAsia = {'IN', 'PK', 'NP', 'BD'};

// shortcut: South Asia and the usual diaspora countries; others print their ISO code. Add names as clients need them.
const _countryHi = {
  'PK': 'पाकिस्तान', 'BD': 'बांग्लादेश', 'NP': 'नेपाल', 'LK': 'श्रीलंका', 'BT': 'भूटान', 'MM': 'म्यांमार',
  'MV': 'मालदीव', 'AF': 'अफ़ग़ानिस्तान', 'CN': 'चीन', 'US': 'अमेरिका', 'GB': 'ब्रिटेन', 'CA': 'कनाडा',
  'AU': 'ऑस्ट्रेलिया', 'NZ': 'न्यूज़ीलैंड', 'AE': 'संयुक्त अरब अमीरात', 'SA': 'सऊदी अरब', 'QA': 'क़तर',
  'KW': 'कुवैत', 'OM': 'ओमान', 'BH': 'बहरीन', 'SG': 'सिंगापुर', 'MY': 'मलेशिया', 'TH': 'थाईलैंड',
  'JP': 'जापान', 'DE': 'जर्मनी', 'FR': 'फ़्रांस', 'IT': 'इटली', 'NL': 'नीदरलैंड', 'RU': 'रूस',
  'KE': 'केन्या', 'ZA': 'दक्षिण अफ़्रीका', 'MU': 'मॉरीशस', 'FJ': 'फ़िजी',
};

/// A Latin (GeoNames) place name read in Devanagari, for [hindiGuessOf] only: "Fīrozābād" -> "फ़ीरोज़ाबाद", "Rājkot" -> "राजकोट". Marked
/// long vowels are kept; an unmarked final a, i, u is read long, as in most Indian place names. The input unchanged
/// when it has a letter this does not read.
// shortcut: rules, not a dictionary. t/d are always dental and an unmarked a inside a word is short, so about 3 in 10
// match the GeoNames Hindi name exactly: hence only a suggestion the user accepts or corrects, never shown on its own.
String devanagariOf(String latin) {
  final out = StringBuffer();
  for (final m in RegExp(r"[^\s\-']+|[\s\-']+").allMatches(latin)) {
    final w = m[0]!;
    final d = RegExp('[A-Za-zÀ-ž]').hasMatch(w) ? _word(w) : w;
    if (d == null) return latin;
    out.write(d);
  }
  return out.toString();
}

const _vowels = {
  'a': ('अ', ''), 'ā': ('आ', 'ा'), 'i': ('इ', 'ि'), 'ī': ('ई', 'ी'), 'u': ('उ', 'ु'), 'ū': ('ऊ', 'ू'),
  'e': ('ए', 'े'), 'ai': ('ऐ', 'ै'), 'o': ('ओ', 'ो'), 'au': ('औ', 'ौ'),
};
const _consonants = {
  'chh': 'छ', 'kh': 'ख', 'gh': 'घ', 'ch': 'च', 'jh': 'झ', 'th': 'थ', 'dh': 'ध', 'ph': 'फ', 'bh': 'भ', 'sh': 'श',
  'rh': 'ढ़', 'k': 'क', 'g': 'ग', 'c': 'क', 'j': 'ज', 't': 'त', 'd': 'द', 'n': 'न', 'p': 'प', 'b': 'ब', 'm': 'म',
  'y': 'य', 'r': 'र', 'l': 'ल', 'v': 'व', 'w': 'व', 's': 'स', 'h': 'ह', 'f': 'फ़', 'z': 'ज़', 'q': 'क़', 'x': 'क्स',
  'ṭ': 'ट', 'ḍ': 'ड', 'ṇ': 'ण',
};

/// Spelling fixes before reading: other diacritics, doubled vowels, and the common endings with a long a.
const _respell = [
  ('ē', 'e'), ('ō', 'o'), ('é', 'e'), ('è', 'e'), ('ï', 'i'), ('í', 'i'), ('ú', 'ū'), ('ã', 'a'), ('á', 'ā'),
  ('ç', 's'), ('aa', 'ā'), ('ee', 'ī'), ('oo', 'ū'), ('ck', 'k'), ('ia', 'iya'), ('abad', 'ābād'), ('wala', 'wālā'),
  ('wali', 'wālī'),
];

String? _word(String w) {
  var s = w.toLowerCase();
  for (final (a, b) in _respell) {
    s = s.replaceAll(a, b);
  }
  s = s.replaceFirst(RegExp('^sri'), 'shrī').replaceFirst(RegExp(r'ore$'), 'or').replaceFirst(RegExp(r'ow$'), 'au')
      .replaceFirst(RegExp(r'kot$'), 'koṭ'); // Rajkot, Sialkot
  final t = <(String, bool)>[]; // (latin, is a vowel)
  for (var i = 0; i < s.length;) {
    final v = [s.substring(i, (i + 2).clamp(0, s.length)), s[i]].where(_vowels.containsKey).firstOrNull;
    final c = [for (final n in [3, 2, 1]) if (i + n <= s.length) s.substring(i, i + n)]
        .where(_consonants.containsKey)
        .firstOrNull;
    final tok = v ?? c;
    if (tok == null) return null;
    t.add((tok, v != null));
    i += tok.length;
  }
  final out = StringBuffer();
  for (var i = 0; i < t.length; i++) {
    final (x, vowel) = t[i];
    final last = i == t.length - 1;
    if (vowel) {
      final afterConsonant = i > 0 && !t[i - 1].$2;
      // an unmarked final a, i or u is long ("Guna" गुना, "Jhānsi" झांसी)
      final y = afterConsonant && last ? const {'a': 'ā', 'i': 'ī', 'u': 'ū'}[x] ?? x : x;
      out.write(afterConsonant ? _vowels[y]!.$2 : _vowels[y]!.$1);
      continue;
    }
    final n = last || t[i + 1].$2 ? null : t[i + 1].$1; // the next consonant
    // n before a consonant (not y, r, v, h) and m before p, b are the anusvara (Indore इंदौर, Shimla शिमला)
    if (n != null && i > 0 && n != x &&
        (x == 'n' && !'yrvwh'.contains(n) || x == 'm' && const {'p', 'ph', 'b', 'bh'}.contains(n))) {
      out.write('ं');
      continue;
    }
    out.write(_consonants[x]);
    // a written conjunct: at the start of a word, doubled, before r or y, or s before a stop ("Pratāp", "Ujjain",
    // "Basti"); elsewhere the inherent vowel stays unwritten and is dropped in reading ("Rajkot" राजकोट)
    if (n != null && (i == 0 || n == x || n == 'r' || n == 'y' || x == 's' && const {'t', 'th', 'k', 'p'}.contains(n))) {
      out.write('्');
    }
  }
  return out.toString();
}
