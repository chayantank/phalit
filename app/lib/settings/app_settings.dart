import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../charts/chart_data.dart' show ChartScript, ChartStyle, chartLabelScript;
import '../data/db.dart';
import '../data/engine.dart' show Place;
import '../data/db_location.dart';
import '../l10n/terms.dart';
import '../theme/theme.dart';
import 'modes.dart';
export 'modes.dart';
import 'monogram.dart';
import 'profiles.dart';

/// App preferences, kept in the database's settings table.
class AppSettings extends ChangeNotifier {
  AppSettings(this.db, {this.path = ':memory:'}) {
    _opened();
  }

  // a database was opened (or restored under us): its settings migrated, the build's practice defaults, labels
  void _opened() {
    _mode = null;
    _migratePractice();
    applyPracticeDefaults();
    _applyLabels();
  }

  /// The open chart database; replaced by [useDatabase].
  ChartDb db;

  /// Its file.
  String path;

  T _get<T extends Enum>(String k, List<T> values, T def) =>
      values.where((v) => v.name == db.setting(k)).firstOrNull ?? def;

  /// Default: as the phone (or computer) is set, light or dark.
  AppTheme get theme => _get('theme', AppTheme.values, AppTheme.system);
  set theme(AppTheme v) => _set('theme', v.name);

  /// One global zoom, applied as a text scale.
  double get zoom => double.tryParse(db.setting('zoom') ?? '') ?? 1.0;
  set zoom(double v) => _set('zoom', v.clamp(0.7, 2.0).toStringAsFixed(1));

  /// 'en' or 'hi'; null = follow the device.
  String? get language => switch (db.setting('language')) { '' || null => null, final v => v };
  set language(String? v) => _set('language', v ?? '');

  /// Chart and table labels: 'en' Latin, 'hi' Devanagari, null = as the UI language.
  String? get chartLabels => switch (db.setting('chart_labels')) { final v? when v == 'en' || v == 'hi' => v, _ => null };
  set chartLabels(String? v) {
    db.setSetting('chart_labels', v ?? '');
    _applyLabels();
    notifyListeners();
  }

  // the chart drawing and Terms read these app-wide (one setting, no context needed)
  void _applyLabels() {
    final v = chartLabels;
    chartLabelScript = switch (v) { 'hi' => ChartScript.devanagari, 'en' => ChartScript.latin, _ => null };
    Terms.labelsHindi = v == null ? null : v == 'hi';
  }

  /// English or Sanskrit names in the English UI.
  Names get names => _get('names', Names.values, Names.english);
  set names(Names v) => _set('names', v.name);

  String get profileId => db.setting('profile') ?? defaultProfileId;
  set profileId(String v) => _set('profile', v);

  /// Style newly opened charts start in (asked in the first-run wizard).
  ChartStyle get chartStyle => _get('chart_style', ChartStyle.values, ChartStyle.north);
  set chartStyle(ChartStyle v) => _set('chart_style', v.name);

  /// Planet labels in their own colours (on by default); off draws them in the text colour.
  bool get planetColours => db.setting('planet_colours') != '0';
  set planetColours(bool v) => _set('planet_colours', v ? '1' : '0');
  /// The place the Now chart opens for; asked in the first-run wizard. Null = not set.
  Place? get homePlace => homePlaceIn(db);

  /// [homePlace] as stored in [db] (for views that hold only the database).
  static Place? homePlaceIn(ChartDb db) {
    final v = db.setting('home_place') ?? '';
    if (v.isEmpty) return null;
    final m = jsonDecode(v) as Map<String, dynamic>;
    // the atlas entry carries the Hindi names (the setting keeps only the English ones)
    return ChartDb.resolvePlace?.call(m['id'] as int) ?? Place(id: m['id'] as int, name: m['name'] as String, admin1: m['admin1'] as String?,
        country: m['country'] as String?, lat: m['lat'] as double, lon: m['lon'] as double, population: 0,
        tz: m['tz'] as String);
  }

  set homePlace(Place? p) => _set('home_place', p == null ? '' : jsonEncode({
        'id': p.id, 'name': p.name, 'admin1': p.admin1, 'country': p.country, 'lat': p.lat, 'lon': p.lon, 'tz': p.tz,
      }));

  /// A first run starts in Hindi whatever the device language: the app is Hindi-first, and Indian phones mostly run
  /// in English even for Hindi readers. The wizard's first step switches to English in one tap. Never over a choice.
  void preferHindiOnFirstRun() {
    if (!onboarded && language == null) db.setSetting('language', 'hi');
  }

  /// सामान्य or ज्योतिषी as chosen; null = never chosen (a database from before the modes, a restored backup).
  AppMode? get modeChoice => (_mode ??= (modeChoiceIn(db),)).$1;
  (AppMode?,)? _mode; // [shows] asks dozens of times a build: one SELECT per database, setting and restore

  /// Unset is ज्योतिषी: existing installs and backups keep everything.
  AppMode get mode => modeChoice ?? AppMode.pro;
  set mode(AppMode v) {
    _mode = (v,);
    _set('mode', v.name);
  }
  bool get basic => mode == AppMode.basic;

  /// [x] (a ViewId, [ProOnly] or Preset) is shown in the current mode.
  bool shows(Object x) => modeShows(mode, x);

  /// The first-run wizard was finished or skipped.
  bool get onboarded => db.setting('onboarded') == '1';
  set onboarded(bool v) => _set('onboarded', v ? '1' : '');

  // ---------------------------------------------------------------- Your practice
  // The letterhead on reports and the practice mark in the app. All optional; blank fields never print. Name and logo
  // keep the keys from when this group was "Astrologer".
  String _text(String k) => db.setting(k) ?? '';

  String get practiceName => _text('astrologer_name');
  set practiceName(String v) => _set('astrologer_name', v);

  /// Title or qualification line ("Jyotish Acharya").
  String get practiceTitle => _text('practice_title');
  set practiceTitle(String v) => _set('practice_title', v);

  /// Hindi name and title: Hindi reports and the Hindi UI use them when set, else the English ones.
  String get practiceNameHi => _text('practice_name_hi');
  set practiceNameHi(String v) => _set('practice_name_hi', v);
  String get practiceTitleHi => _text('practice_title_hi');
  set practiceTitleHi(String v) => _set('practice_title_hi', v);

  /// Phone or WhatsApp.
  String get practicePhone => _text('practice_phone');
  set practicePhone(String v) => _set('practice_phone', v);
  String get practiceEmail => _text('practice_email');
  set practiceEmail(String v) => _set('practice_email', v);
  String get practiceWebsite => _text('practice_website');
  set practiceWebsite(String v) => _set('practice_website', v);

  /// Address or city.
  String get practiceAddress => _text('practice_address');
  set practiceAddress(String v) => _set('practice_address', v);

  /// PNG, JPEG or SVG bytes, kept in the database so the file stays self-contained when moved; empty = the monogram.
  Uint8List get practiceLogo => base64Decode(_text('astrologer_logo'));
  set practiceLogo(Uint8List v) => _set('astrologer_logo', base64Encode(v));

  /// The logo with the name in it (wide; PNG, JPEG or SVG bytes): the letterhead prints it in place of the logo and
  /// name. Empty = none; small places always use [practiceLogo].
  Uint8List get practiceWordmark => base64Decode(_text('practice_wordmark'));
  set practiceWordmark(Uint8List v) => _set('practice_wordmark', base64Encode(v));

  /// PNG, JPEG or SVG bytes; empty = reports end with a line to sign on.
  Uint8List get practiceSignature => base64Decode(_text('practice_signature'));
  set practiceSignature(Uint8List v) => _set('practice_signature', base64Encode(v));

  /// Reports close with "Prepared by" with the name and title, the date and the signature (on by default).
  bool get preparedBy => db.setting('practice_prepared_by') != '0';
  set preparedBy(bool v) => _set('practice_prepared_by', v ? '1' : '0');

  /// Hindi reports print "draft translation" notices (off by default; the app always shows draft status).
  bool get draftNotice => db.setting('report_draft_notice') == '1';
  set draftNotice(bool v) => _set('report_draft_notice', v ? '1' : '0');

  /// The generated monogram's design (default: the ring).
  MonogramStyle get monogramStyle => _get('practice_monogram', MonogramStyle.values, MonogramStyle.ring);
  set monogramStyle(MonogramStyle v) => _set('practice_monogram', v.name);

  /// The name (and title) in the UI or report language: Hindi when [hindi] and given.
  String practiceNameFor({required bool hindi}) => hindi && practiceNameHi.isNotEmpty ? practiceNameHi : practiceName;
  String practiceTitleFor({required bool hindi}) => hindi && practiceTitleHi.isNotEmpty ? practiceTitleHi : practiceTitle;

  /// The logo for reports and the app: the uploaded one, else the monogram as SVG (none without a name).
  Uint8List practiceLogoOrMonogram({bool bw = false}) {
    final logo = practiceLogo;
    if (logo.isNotEmpty || practiceName.isEmpty) return logo;
    return utf8.encode(
        monogramSvg(monogramStyle, latinInitials(practiceName), '', bw: bw));
  }

  // the free-text "Contact" of the Astrologer group becomes the phone line (it prints in the same place)
  void _migratePractice() {
    final old = db.setting('astrologer_contact') ?? '';
    if (old.isNotEmpty && db.setting('practice_phone') == null) db.setSetting('practice_phone', old);
  }

  /// Build-time defaults (`--dart-define=PRACTICE_NAME=...`, release.yml from the repository's variables).
  static const buildDefaults = {
    'astrologer_name': String.fromEnvironment('PRACTICE_NAME'),
    'practice_title': String.fromEnvironment('PRACTICE_TITLE'),
    'practice_name_hi': String.fromEnvironment('PRACTICE_NAME_HI'),
    'practice_title_hi': String.fromEnvironment('PRACTICE_TITLE_HI'),
    'practice_phone': String.fromEnvironment('PRACTICE_PHONE'),
    'practice_address': String.fromEnvironment('PRACTICE_CITY'),
  };

  /// Fill the blank practice fields from [defaults] once per database (the first run): never over what was saved,
  /// and not again after the user clears a field.
  void applyPracticeDefaults([Map<String, String> defaults = buildDefaults]) {
    if (defaults.values.every((v) => v.isEmpty) || db.setting('practice_defaults_applied') == '1') return;
    for (final MapEntry(:key, :value) in defaults.entries) {
      if (value.isNotEmpty && _text(key).isEmpty) db.setSetting(key, value);
    }
    db.setSetting('practice_defaults_applied', '1');
  }

  /// Switch to the database at [file] (already checked or just copied) and open it from now on.
  Future<void> useDatabase(String file) async {
    final next = ChartDb.open(file);
    await rememberDatabasePath(file); // first: if this fails we stay on the old file, which the next start opens too
    // the old handle is left open: a page still on screen may hold it; it closes with the app
    db = next;
    _opened();
    path = file;
    notifyListeners();
  }

  /// Copy the open database into [dir] and continue there; the old file stays where it was (nothing is deleted).
  Future<String> moveDatabase(String dir) async {
    final to = '$dir${dir.endsWith('/') || dir.endsWith('\\') ? '' : '/'}phalit.db';
    db.copyTo(to); // throws if the file exists: never overwrite another database
    await useDatabase(to);
    return to;
  }

  /// The settings table was replaced under us (a restored backup): read it again.
  void reloaded() {
    _opened();
    notifyListeners();
  }

  void _set(String k, String v) {
    db.setSetting(k, v);
    notifyListeners();
  }
}
