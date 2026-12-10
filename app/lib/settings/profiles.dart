import '../data/db.dart' show ChartRecord;
import '../l10n/app_localizations.dart';

/// Built-in calculation profiles, as data. Option values are the engine's keys:
/// ayanamsa (lahiri | kp_new | kp_old | raman), node (mean | true), houses (whole_sign | placidus | sripati),
/// year (dashas.yaml year length: saura, sidereal_year, ...), sunrise (crc | hindu | astronomical), karakas (7 | 8).
class Profile {
  const Profile(this.id, this.name, this.options);
  final String id, name;
  final Map<String, Object> options;

  String get ayanamsa => options['ayanamsa'] as String;
  bool get trueNode => options['node'] == 'true';
  String get year => options['year'] as String;
  String get sunrise => options['sunrise'] as String;
}

const builtinProfiles = [
  Profile('parashari_lahiri', 'Parashari-Lahiri', {
    'ayanamsa': 'lahiri', 'node': 'mean', 'houses': 'whole_sign', 'year': 'saura', 'balance': 'longitude',
    'sunrise': 'crc', 'karakas': 8,
  }),
  Profile('kp', 'KP', {
    'ayanamsa': 'kp_new', 'node': 'mean', 'houses': 'placidus', 'year': 'saura', 'balance': 'longitude',
    'sunrise': 'crc', 'karakas': 8,
  }),
  // Lahiri ayanamsa with the sidereal year and Hindu sunrise.
  Profile('jh_compatible', 'Lahiri, sidereal year', {  // id kept: saved charts store it
    'ayanamsa': 'lahiri', 'node': 'mean', 'houses': 'whole_sign', 'year': 'sidereal_year', 'balance': 'longitude',
    'sunrise': 'hindu', 'karakas': 8,
  }),
  // houses and year length for Raman are still to be checked against his own texts. Sripati houses: the
  // engine's bhavas (Raman, Manual ch. X), shown in Positions and the Bhava Chalit chart.
  Profile('raman', 'Raman', {
    'ayanamsa': 'raman', 'node': 'mean', 'houses': 'sripati', 'year': 'saura', 'balance': 'longitude',
    'sunrise': 'hindu', 'karakas': 8,
  }),
];

const defaultProfileId = 'parashari_lahiri';

Profile profileById(String id) => builtinProfiles.firstWhere((p) => p.id == id, orElse: () => builtinProfiles.first);

/// The profile a chart is computed with: its profile plus the options changed for this chart only,
/// as the screen (Focused) and the PDF use it.
Profile chartProfile(ChartRecord r) {
  final p = profileById(r.profileId);
  final o = {for (final e in r.overrides.entries) if (e.value != null) e.key: e.value!};
  return o.isEmpty ? p : Profile(p.id, p.name, {...p.options, ...o});
}

/// Option values and profile ids as shown, in the UI language. [optionLabels] is the English.
String optionLabel(L l, Object v) => switch ('$v') {
      'lahiri' => l.shellAyanamsaLahiri,
      'kp_new' => l.shellAyanamsaKpNew,
      'kp_old' => l.shellAyanamsaKpOld,
      'raman' => l.shellAyanamsaRaman,
      'mean' => l.shellNodeMean,
      'true' => l.shellNodeTrue,
      'whole_sign' => l.shellHousesWholeSign,
      'placidus' => l.shellHousesPlacidus,
      'sripati' => l.shellHousesSripati,
      'saura' => l.shellYearSaura,
      'sidereal_year' => l.shellYearSiderealYear,
      'sidereal' => l.shellYearSidereal,
      'savana' => l.shellYearSavana,
      'crc' => l.shellSunriseCrc,
      'hindu' => l.shellSunriseHindu,
      'astronomical' => l.shellSunriseAstronomical,
      'parashari_lahiri' => l.shellProfileParashari,
      'kp' => l.shellProfileKp,
      'jh_compatible' => l.shellProfileSidereal,
      final s => optionLabels[s] ?? s,
    };

/// A profile's name in the UI language.
String profileName(L l, Profile p) => optionLabel(l, p.id);

/// A profile's options in one line for a card (ayanamsa · node · houses · year), without the year's day count.
String profileSummary(L l, Profile p) =>
    [for (final k in ['ayanamsa', 'node', 'houses', 'year']) optionLabel(l, p.options[k]!)]
        .join(' · ')
        .replaceAll(RegExp(r'\s*\(?\d{3}\.\d+(?: दिन)?\)?'), '');

/// English display names of option values (reports and logs; screens use [optionLabel]).
const optionLabels = {
  'lahiri': 'Lahiri', 'kp_new': 'KP New', 'kp_old': 'KP Old', 'raman': 'Raman',
  'mean': 'mean', 'true': 'true',
  'whole_sign': 'whole sign', 'placidus': 'Placidus', 'sripati': 'Sripati',
  'saura': 'Saura 365.2422', 'sidereal_year': 'sidereal 365.256364', 'sidereal': 'sidereal 365.25636', 'savana': 'Savana 360',
  'crc': 'CRC', 'hindu': 'Hindu (disc centre)', 'astronomical': 'astronomical',
};
