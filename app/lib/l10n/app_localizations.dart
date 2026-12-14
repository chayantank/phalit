import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Phalit'**
  String get appTitle;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Phalit. Copyright © 2026 Chayan Tank. Licensed under AGPL-3.0-or-later. Place data © GeoNames (geonames.org), CC BY 4.0; Swiss Ephemeris © Astrodienst AG, AGPL-3.0, data files DE441; tzdata 2026.6 (public domain); fonts: Noto (SIL OFL 1.1).'**
  String get aboutText;

  /// birth-time rating (AA..DD)
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// No description provided for @allCharts.
  ///
  /// In en, this message translates to:
  /// **'All charts'**
  String get allCharts;

  /// No description provided for @maha.
  ///
  /// In en, this message translates to:
  /// **'Maha'**
  String get maha;

  /// No description provided for @antar.
  ///
  /// In en, this message translates to:
  /// **'Antar'**
  String get antar;

  /// No description provided for @pratyantar.
  ///
  /// In en, this message translates to:
  /// **'Pratyantar'**
  String get pratyantar;

  /// No description provided for @ashtakavarga.
  ///
  /// In en, this message translates to:
  /// **'Ashtakavarga'**
  String get ashtakavarga;

  /// as in "at <date>"
  ///
  /// In en, this message translates to:
  /// **'at'**
  String get at;

  /// No description provided for @ayanamsa.
  ///
  /// In en, this message translates to:
  /// **'Ayanamsa'**
  String get ayanamsa;

  /// No description provided for @badDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date: DD-MM-YYYY (or 12 Mar 1984); time: HH:MM (24 h) or with am/pm.'**
  String get badDateTime;

  /// No description provided for @bigStepBack.
  ///
  /// In en, this message translates to:
  /// **'Big step back'**
  String get bigStepBack;

  /// No description provided for @bigStepForward.
  ///
  /// In en, this message translates to:
  /// **'Big step forward'**
  String get bigStepForward;

  /// No description provided for @birthFacts.
  ///
  /// In en, this message translates to:
  /// **'Birth facts'**
  String get birthFacts;

  /// No description provided for @body.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get body;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @changeProfile.
  ///
  /// In en, this message translates to:
  /// **'Change profile of this chart'**
  String get changeProfile;

  /// No description provided for @chart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get chart;

  /// No description provided for @chartDatabase.
  ///
  /// In en, this message translates to:
  /// **'Chart database'**
  String get chartDatabase;

  /// No description provided for @chooseReading.
  ///
  /// In en, this message translates to:
  /// **'This clock time is ambiguous here: choose one reading.'**
  String get chooseReading;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @closeChart.
  ///
  /// In en, this message translates to:
  /// **'Close chart'**
  String get closeChart;

  /// REVIEW: no standard Hindi term
  ///
  /// In en, this message translates to:
  /// **'Command palette'**
  String get commandPalette;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'Time cursor to now'**
  String get cursorNow;

  /// No description provided for @dasha.
  ///
  /// In en, this message translates to:
  /// **'Dasha'**
  String get dasha;

  /// No description provided for @dashaYear.
  ///
  /// In en, this message translates to:
  /// **'Dasha year'**
  String get dashaYear;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @databaseFile.
  ///
  /// In en, this message translates to:
  /// **'Database file'**
  String get databaseFile;

  /// civil date; दिनांक also used
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @dateTime.
  ///
  /// In en, this message translates to:
  /// **'date and time'**
  String get dateTime;

  /// No description provided for @defaultLabel.
  ///
  /// In en, this message translates to:
  /// **'default'**
  String get defaultLabel;

  /// No description provided for @defaultProfile.
  ///
  /// In en, this message translates to:
  /// **'Default profile'**
  String get defaultProfile;

  /// No description provided for @degree.
  ///
  /// In en, this message translates to:
  /// **'Degree'**
  String get degree;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'derived chart'**
  String get derivedChart;

  /// No description provided for @display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editChart.
  ///
  /// In en, this message translates to:
  /// **'Edit birth data'**
  String get editChart;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @exportAll.
  ///
  /// In en, this message translates to:
  /// **'Export all charts (.kundli.json)'**
  String get exportAll;

  /// No description provided for @exportShown.
  ///
  /// In en, this message translates to:
  /// **'Export shown charts'**
  String get exportShown;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'Exported {n} charts'**
  String exported(int n);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get exportFailed;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'follows the time cursor'**
  String get followsCursor;

  /// No description provided for @houses.
  ///
  /// In en, this message translates to:
  /// **'Houses'**
  String get houses;

  /// No description provided for @houseWholeSign.
  ///
  /// In en, this message translates to:
  /// **'House (whole sign)'**
  String get houseWholeSign;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import .kundli.json'**
  String get import;

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Imported {n} charts'**
  String imported(int n);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @jaimini.
  ///
  /// In en, this message translates to:
  /// **'Jaimini'**
  String get jaimini;

  /// No description provided for @karana.
  ///
  /// In en, this message translates to:
  /// **'Karana'**
  String get karana;

  /// No description provided for @keyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keyboard;

  /// No description provided for @kp.
  ///
  /// In en, this message translates to:
  /// **'KP'**
  String get kp;

  /// No description provided for @lagna.
  ///
  /// In en, this message translates to:
  /// **'Lagna'**
  String get lagna;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @layout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get layout;

  /// No description provided for @localTime.
  ///
  /// In en, this message translates to:
  /// **'Local time'**
  String get localTime;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @matchmaking.
  ///
  /// In en, this message translates to:
  /// **'Matchmaking'**
  String get matchmaking;

  /// No description provided for @missingFields.
  ///
  /// In en, this message translates to:
  /// **'Missing: {fields}'**
  String missingFields(String fields);

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @moveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get moveToTrash;

  /// No description provided for @nakshatra.
  ///
  /// In en, this message translates to:
  /// **'Nakshatra'**
  String get nakshatra;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @newChart.
  ///
  /// In en, this message translates to:
  /// **'New chart'**
  String get newChart;

  /// No description provided for @nextChart.
  ///
  /// In en, this message translates to:
  /// **'Next chart'**
  String get nextChart;

  /// No description provided for @prevChart.
  ///
  /// In en, this message translates to:
  /// **'Previous chart'**
  String get prevChart;

  /// No description provided for @noChartOpen.
  ///
  /// In en, this message translates to:
  /// **'No chart open'**
  String get noChartOpen;

  /// No description provided for @noCharts.
  ///
  /// In en, this message translates to:
  /// **'No charts'**
  String get noCharts;

  /// REVIEW: "node" as Rahu-Ketu (mean/true)
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get node;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @notComputable.
  ///
  /// In en, this message translates to:
  /// **'Not computable'**
  String get notComputable;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @notGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get notGiven;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @noWarnings.
  ///
  /// In en, this message translates to:
  /// **'No warnings'**
  String get noWarnings;

  /// No description provided for @nowChart.
  ///
  /// In en, this message translates to:
  /// **'Chart for now (horary)'**
  String get nowChart;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @openCharts.
  ///
  /// In en, this message translates to:
  /// **'Open charts'**
  String get openCharts;

  /// No description provided for @openTransitChart.
  ///
  /// In en, this message translates to:
  /// **'Open transit chart (derived)'**
  String get openTransitChart;

  /// No description provided for @outsideCycle.
  ///
  /// In en, this message translates to:
  /// **'Outside the 120-year cycle'**
  String get outsideCycle;

  /// No description provided for @pada.
  ///
  /// In en, this message translates to:
  /// **'Pada'**
  String get pada;

  /// No description provided for @paletteHint.
  ///
  /// In en, this message translates to:
  /// **'Type a command, view, option or chart name'**
  String get paletteHint;

  /// No description provided for @paletteTip.
  ///
  /// In en, this message translates to:
  /// **'{key} opens the command palette'**
  String paletteTip(String key);

  /// No description provided for @panchang.
  ///
  /// In en, this message translates to:
  /// **'Panchang'**
  String get panchang;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'Coming in a later version.'**
  String pendingBridge(String module);

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @placeHint.
  ///
  /// In en, this message translates to:
  /// **'Type a city (offline atlas)'**
  String get placeHint;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get placeName;

  /// No description provided for @placeNotInList.
  ///
  /// In en, this message translates to:
  /// **'Place not in list: enter coordinates'**
  String get placeNotInList;

  /// comma-separated: lagna, Sun..Ketu; keep 10 items
  ///
  /// In en, this message translates to:
  /// **'As,Su,Mo,Ma,Me,Ju,Ve,Sa,Ra,Ke'**
  String get planetAbbr;

  /// No description provided for @population.
  ///
  /// In en, this message translates to:
  /// **'pop.'**
  String get population;

  /// No description provided for @positions.
  ///
  /// In en, this message translates to:
  /// **'Positions'**
  String get positions;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get presetClassic;

  /// REVIEW: layout preset name
  ///
  /// In en, this message translates to:
  /// **'Natal'**
  String get presetNatal;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profiles;

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'recommended'**
  String get recommended;

  /// No description provided for @rectification.
  ///
  /// In en, this message translates to:
  /// **'Rectification'**
  String get rectification;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'the time looks rounded (whole, half or quarter hour); confirm it with the client if you can.'**
  String get rectificationPending;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @searchAtlas.
  ///
  /// In en, this message translates to:
  /// **'Search the atlas instead'**
  String get searchAtlas;

  /// No description provided for @searchCharts.
  ///
  /// In en, this message translates to:
  /// **'Search name, place, date or tag'**
  String get searchCharts;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsLine.
  ///
  /// In en, this message translates to:
  /// **'Active calculation settings'**
  String get settingsLine;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @sign.
  ///
  /// In en, this message translates to:
  /// **'Sign'**
  String get sign;

  /// comma-separated, Aries first; keep 12 items
  ///
  /// In en, this message translates to:
  /// **'Ar,Ta,Ge,Cn,Le,Vi,Li,Sc,Sg,Cp,Aq,Pi'**
  String get signAbbr;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'source'**
  String get source;

  /// No description provided for @starLord.
  ///
  /// In en, this message translates to:
  /// **'Star lord'**
  String get starLord;

  /// No description provided for @subLord.
  ///
  /// In en, this message translates to:
  /// **'Sub lord'**
  String get subLord;

  /// No description provided for @step.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get step;

  /// No description provided for @step1min.
  ///
  /// In en, this message translates to:
  /// **'1 min'**
  String get step1min;

  /// No description provided for @step1h.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get step1h;

  /// No description provided for @step1d.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get step1d;

  /// No description provided for @step1mo.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get step1mo;

  /// No description provided for @step1y.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get step1y;

  /// No description provided for @stepBack.
  ///
  /// In en, this message translates to:
  /// **'Step back'**
  String get stepBack;

  /// No description provided for @stepForward.
  ///
  /// In en, this message translates to:
  /// **'Step forward'**
  String get stepForward;

  /// No description provided for @strength.
  ///
  /// In en, this message translates to:
  /// **'Strength (shadbala)'**
  String get strength;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @sunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get sunset;

  /// No description provided for @switchChart.
  ///
  /// In en, this message translates to:
  /// **'Switch chart'**
  String get switchChart;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tagsHint.
  ///
  /// In en, this message translates to:
  /// **'comma separated'**
  String get tagsHint;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get themeContrast;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get themeSystem;

  /// REVIEW
  ///
  /// In en, this message translates to:
  /// **'Time cursor'**
  String get timeCursor;

  /// No description provided for @timeZone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get timeZone;

  /// No description provided for @transit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get transit;

  /// No description provided for @transitNote.
  ///
  /// In en, this message translates to:
  /// **'Positions at the time cursor; houses counted from the natal lagna (whole sign).'**
  String get transitNote;

  /// No description provided for @tzWaiting.
  ///
  /// In en, this message translates to:
  /// **'Enter date, time and place to resolve the time zone.'**
  String get tzWaiting;

  /// No description provided for @uncertaintyMin.
  ///
  /// In en, this message translates to:
  /// **'± minutes'**
  String get uncertaintyMin;

  /// No description provided for @utcOffset.
  ///
  /// In en, this message translates to:
  /// **'UTC offset'**
  String get utcOffset;

  /// No description provided for @varga.
  ///
  /// In en, this message translates to:
  /// **'Varga'**
  String get varga;

  /// No description provided for @vargas.
  ///
  /// In en, this message translates to:
  /// **'Vargas'**
  String get vargas;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warning;

  /// No description provided for @yoga.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get yoga;

  /// No description provided for @yogas.
  ///
  /// In en, this message translates to:
  /// **'Yogas'**
  String get yogas;

  /// No description provided for @zoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoom;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @zoomReset.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get zoomReset;

  /// No description provided for @chartStyle.
  ///
  /// In en, this message translates to:
  /// **'Chart style'**
  String get chartStyle;

  /// No description provided for @styleNorth.
  ///
  /// In en, this message translates to:
  /// **'North'**
  String get styleNorth;

  /// No description provided for @styleSouth.
  ///
  /// In en, this message translates to:
  /// **'South'**
  String get styleSouth;

  /// No description provided for @styleEast.
  ///
  /// In en, this message translates to:
  /// **'East'**
  String get styleEast;

  /// No description provided for @flowAccA.
  ///
  /// In en, this message translates to:
  /// **'A · from memory (a parent)'**
  String get flowAccA;

  /// No description provided for @flowAccAA.
  ///
  /// In en, this message translates to:
  /// **'AA · birth certificate'**
  String get flowAccAA;

  /// No description provided for @flowAccB.
  ///
  /// In en, this message translates to:
  /// **'B · rounded'**
  String get flowAccB;

  /// No description provided for @flowAccC.
  ///
  /// In en, this message translates to:
  /// **'C · approximate'**
  String get flowAccC;

  /// No description provided for @flowAccDD.
  ///
  /// In en, this message translates to:
  /// **'DD · conflicting sources'**
  String get flowAccDD;

  /// No description provided for @flowAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get flowAction;

  /// No description provided for @flowAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag…'**
  String get flowAddTag;

  /// No description provided for @flowAlreadyInDb.
  ///
  /// In en, this message translates to:
  /// **'Already in the database (same name and birth time); unticked'**
  String get flowAlreadyInDb;

  /// No description provided for @flowBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get flowBack;

  /// No description provided for @flowBadDate.
  ///
  /// In en, this message translates to:
  /// **'Not a date'**
  String get flowBadDate;

  /// No description provided for @flowBadTime.
  ///
  /// In en, this message translates to:
  /// **'Not a time'**
  String get flowBadTime;

  /// No description provided for @flowBirthPlace.
  ///
  /// In en, this message translates to:
  /// **'Birth place'**
  String get flowBirthPlace;

  /// No description provided for @flowBirthTime.
  ///
  /// In en, this message translates to:
  /// **'Birth time'**
  String get flowBirthTime;

  /// No description provided for @flowBorn.
  ///
  /// In en, this message translates to:
  /// **'Born (local time)'**
  String get flowBorn;

  /// No description provided for @flowChartCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 chart} other{{n} charts}}'**
  String flowChartCount(int n);

  /// No description provided for @flowChooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose logo…'**
  String get flowChooseLogo;

  /// No description provided for @flowClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get flowClearSelection;

  /// No description provided for @flowClient.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get flowClient;

  /// No description provided for @flowClientName.
  ///
  /// In en, this message translates to:
  /// **'Client name on the report'**
  String get flowClientName;

  /// No description provided for @flowContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get flowContent;

  /// No description provided for @flowCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get flowCoordinates;

  /// No description provided for @flowCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String flowCopyName(String name);

  /// No description provided for @flowCsvLine.
  ///
  /// In en, this message translates to:
  /// **'{file}, line {line}'**
  String flowCsvLine(String file, int line);

  /// No description provided for @flowDatabaseError.
  ///
  /// In en, this message translates to:
  /// **'Database file not changed'**
  String get flowDatabaseError;

  /// No description provided for @flowDatabaseHelp.
  ///
  /// In en, this message translates to:
  /// **'All charts are kept in one file on this computer. Keep it in a folder you back up; you can move it later in Settings.'**
  String get flowDatabaseHelp;

  /// No description provided for @flowDatabaseLocation.
  ///
  /// In en, this message translates to:
  /// **'Database location'**
  String get flowDatabaseLocation;

  /// No description provided for @flowDatabaseMoved.
  ///
  /// In en, this message translates to:
  /// **'Now using {to}. The old file is still at {old}.'**
  String flowDatabaseMoved(String to, String old);

  /// No description provided for @flowDatabaseOpened.
  ///
  /// In en, this message translates to:
  /// **'Now using {path}'**
  String flowDatabaseOpened(String path);

  /// No description provided for @flowDateHint.
  ///
  /// In en, this message translates to:
  /// **'DD-MM-YYYY or 12 Mar 1984'**
  String get flowDateHint;

  /// No description provided for @flowDbMissing.
  ///
  /// In en, this message translates to:
  /// **'The chart database was not found at {path}. The drive may be unplugged, or the file moved or renamed.'**
  String flowDbMissing(String path);

  /// No description provided for @flowDbMissingHelp.
  ///
  /// In en, this message translates to:
  /// **'Locate the file to keep working with your charts, or start with the default database at {path} (it is empty unless you used it before). Nothing is deleted either way.'**
  String flowDbMissingHelp(String path);

  /// No description provided for @flowDbMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Database file not found'**
  String get flowDbMissingTitle;

  /// No description provided for @flowDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get flowDuplicate;

  /// No description provided for @flowEmptyDb.
  ///
  /// In en, this message translates to:
  /// **'No charts yet. Enter a birth chart, or import your client list from .jhd, CSV or .kundli.json files.'**
  String get flowEmptyDb;

  /// No description provided for @flowError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get flowError;

  /// No description provided for @flowFiling.
  ///
  /// In en, this message translates to:
  /// **'Filing'**
  String get flowFiling;

  /// No description provided for @flowFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get flowFilters;

  /// No description provided for @flowFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get flowFolders;

  /// No description provided for @flowImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get flowImport;

  /// No description provided for @flowImportCharts.
  ///
  /// In en, this message translates to:
  /// **'Import charts (.jhd, CSV, .kundli.json)'**
  String get flowImportCharts;

  /// No description provided for @flowImportExport.
  ///
  /// In en, this message translates to:
  /// **'Import and export'**
  String get flowImportExport;

  /// No description provided for @flowImportN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Import 1 chart} other{Import {n} charts}}'**
  String flowImportN(int n);

  /// No description provided for @flowImportSummary.
  ///
  /// In en, this message translates to:
  /// **'{take} of {total} ticked · {errors} could not be read'**
  String flowImportSummary(int take, int total, int errors);

  /// No description provided for @flowImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import preview'**
  String get flowImportTitle;

  /// No description provided for @flowInDatabase.
  ///
  /// In en, this message translates to:
  /// **'In database'**
  String get flowInDatabase;

  /// No description provided for @flowIncludeBroad.
  ///
  /// In en, this message translates to:
  /// **'Include broad rules'**
  String get flowIncludeBroad;

  /// No description provided for @flowIncludeSensitive.
  ///
  /// In en, this message translates to:
  /// **'Include sensitive rules'**
  String get flowIncludeSensitive;

  /// No description provided for @flowKarakas.
  ///
  /// In en, this message translates to:
  /// **'Karakas'**
  String get flowKarakas;

  /// No description provided for @flowLocateFile.
  ///
  /// In en, this message translates to:
  /// **'Locate file…'**
  String get flowLocateFile;

  /// No description provided for @flowLogo.
  ///
  /// In en, this message translates to:
  /// **'Logo mark (square)'**
  String get flowLogo;

  /// No description provided for @flowLogoSet.
  ///
  /// In en, this message translates to:
  /// **'Logo set ({kb} KB)'**
  String flowLogoSet(int kb);

  /// No description provided for @flowLogoTooBig.
  ///
  /// In en, this message translates to:
  /// **'Logo too large (2 MB at most)'**
  String get flowLogoTooBig;

  /// No description provided for @flowMoveDatabase.
  ///
  /// In en, this message translates to:
  /// **'Move database file…'**
  String get flowMoveDatabase;

  /// No description provided for @flowMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder…'**
  String get flowMoveToFolder;

  /// No description provided for @flowNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get flowNext;

  /// No description provided for @flowNoLogo.
  ///
  /// In en, this message translates to:
  /// **'No logo'**
  String get flowNoLogo;

  /// No description provided for @flowNoProblems.
  ///
  /// In en, this message translates to:
  /// **'No warnings or errors in these files'**
  String get flowNoProblems;

  /// No description provided for @flowNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get flowNote;

  /// No description provided for @flowOpenDatabase.
  ///
  /// In en, this message translates to:
  /// **'Open another database file…'**
  String get flowOpenDatabase;

  /// No description provided for @flowPdfInfo.
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =1{1 page} other{{pages} pages}} · {kb} KB'**
  String flowPdfInfo(int pages, int kb);

  /// No description provided for @flowPdfSaved.
  ///
  /// In en, this message translates to:
  /// **'PDF saved'**
  String get flowPdfSaved;

  /// No description provided for @flowPdfSize.
  ///
  /// In en, this message translates to:
  /// **'{kb} KB'**
  String flowPdfSize(int kb);

  /// No description provided for @flowPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get flowPdfTitle;

  /// No description provided for @flowPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get flowPerson;

  /// No description provided for @flowPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get flowPin;

  /// No description provided for @flowPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get flowPinned;

  /// No description provided for @flowPreset.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get flowPreset;

  /// No description provided for @flowPresetBrief.
  ///
  /// In en, this message translates to:
  /// **'Client brief'**
  String get flowPresetBrief;

  /// No description provided for @flowPresetTechnical.
  ///
  /// In en, this message translates to:
  /// **'Full technical'**
  String get flowPresetTechnical;

  /// No description provided for @flowPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get flowPreview;

  /// No description provided for @flowPreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Press Preview to render the report and see its pages and size.'**
  String get flowPreviewHint;

  /// No description provided for @flowProblems.
  ///
  /// In en, this message translates to:
  /// **'Warnings and errors'**
  String get flowProblems;

  /// No description provided for @flowProfilesHelp.
  ///
  /// In en, this message translates to:
  /// **'Click a profile to make it the default for new charts. A chart keeps its own profile; change it from the chart.'**
  String get flowProfilesHelp;

  /// No description provided for @flowQuickBad.
  ///
  /// In en, this message translates to:
  /// **'Could not find a date followed by a time in that line'**
  String get flowQuickBad;

  /// No description provided for @flowQuickEntry.
  ///
  /// In en, this message translates to:
  /// **'Quick entry'**
  String get flowQuickEntry;

  /// No description provided for @flowQuickHelp.
  ///
  /// In en, this message translates to:
  /// **'Type or paste a line and press Enter: name, date, time, place'**
  String get flowQuickHelp;

  /// No description provided for @flowQuickHint.
  ///
  /// In en, this message translates to:
  /// **'Ramesh Kumar 12-03-1984 6:40 am Pune'**
  String get flowQuickHint;

  /// No description provided for @flowReading.
  ///
  /// In en, this message translates to:
  /// **'Reading files…'**
  String get flowReading;

  /// No description provided for @flowReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get flowReady;

  /// No description provided for @flowRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently opened'**
  String get flowRecent;

  /// No description provided for @flowRemoveLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove logo'**
  String get flowRemoveLogo;

  /// No description provided for @flowRendering.
  ///
  /// In en, this message translates to:
  /// **'Rendering…'**
  String get flowRendering;

  /// No description provided for @flowReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get flowReport;

  /// No description provided for @flowReportLanguage.
  ///
  /// In en, this message translates to:
  /// **'Report language'**
  String get flowReportLanguage;

  /// No description provided for @flowReportOptions.
  ///
  /// In en, this message translates to:
  /// **'Report options'**
  String get flowReportOptions;

  /// No description provided for @flowRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get flowRequired;

  /// No description provided for @flowSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get flowSavePdf;

  /// No description provided for @flowSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, place, date, tag, folder or notes'**
  String get flowSearchHint;

  /// No description provided for @flowSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get flowSelectAll;

  /// No description provided for @flowSelectChart.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String flowSelectChart(String name);

  /// No description provided for @flowSelectNone.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get flowSelectNone;

  /// No description provided for @flowSelected.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String flowSelected(int n);

  /// No description provided for @flowSensitiveHint.
  ///
  /// In en, this message translates to:
  /// **'Off by default: client reports leave sensitive and broad rules out unless ticked here.'**
  String get flowSensitiveHint;

  /// No description provided for @flowSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif font'**
  String get flowSerif;

  /// No description provided for @flowShortcut.
  ///
  /// In en, this message translates to:
  /// **'Shortcut'**
  String get flowShortcut;

  /// No description provided for @flowSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get flowSkip;

  /// No description provided for @flowSortAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get flowSortAdded;

  /// No description provided for @flowSortBorn.
  ///
  /// In en, this message translates to:
  /// **'Birth date'**
  String get flowSortBorn;

  /// No description provided for @flowSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get flowSortBy;

  /// No description provided for @flowSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get flowSortName;

  /// No description provided for @flowSortOpened.
  ///
  /// In en, this message translates to:
  /// **'Last opened'**
  String get flowSortOpened;

  /// No description provided for @flowSourceFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get flowSourceFile;

  /// No description provided for @flowStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get flowStart;

  /// No description provided for @flowStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get flowStatus;

  /// No description provided for @flowTimeHint.
  ///
  /// In en, this message translates to:
  /// **'HH:MM or 6:40 pm'**
  String get flowTimeHint;

  /// No description provided for @flowTrashed.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 chart moved to the trash} other{{n} charts moved to the trash}}'**
  String flowTrashed(int n);

  /// No description provided for @flowTzAlternatives.
  ///
  /// In en, this message translates to:
  /// **'This clock time has other possible readings.'**
  String get flowTzAlternatives;

  /// No description provided for @flowTzChoiceHelp.
  ///
  /// In en, this message translates to:
  /// **'Each reading below gives a different UT moment, and so a different chart. Pick the one the birth record\'s clock followed; if unsure, ask the client and note it in the chart.'**
  String get flowTzChoiceHelp;

  /// No description provided for @flowUncertaintyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Whole minutes, 0 to 1440'**
  String get flowUncertaintyInvalid;

  /// No description provided for @flowUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get flowUndo;

  /// No description provided for @flowUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get flowUnpin;

  /// No description provided for @flowUnsupportedFile.
  ///
  /// In en, this message translates to:
  /// **'Not a .jhd, .csv or .kundli.json file'**
  String get flowUnsupportedFile;

  /// No description provided for @flowUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use the default database'**
  String get flowUseDefault;

  /// No description provided for @flowWarnings.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 warning} other{{n} warnings}}'**
  String flowWarnings(int n);

  /// No description provided for @flowWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Phalit'**
  String get flowWelcome;

  /// No description provided for @flowWelcomeText.
  ///
  /// In en, this message translates to:
  /// **'A few choices to start with. Each can be changed later in Settings.'**
  String get flowWelcomeText;

  /// No description provided for @names.
  ///
  /// In en, this message translates to:
  /// **'Names'**
  String get names;

  /// No description provided for @toggleLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language: English / Hindi'**
  String get toggleLanguage;

  /// No description provided for @toggleNames.
  ///
  /// In en, this message translates to:
  /// **'Names: English / Sanskrit'**
  String get toggleNames;

  /// No description provided for @uiComputing.
  ///
  /// In en, this message translates to:
  /// **'Computing'**
  String get uiComputing;

  /// No description provided for @kpActsFor.
  ///
  /// In en, this message translates to:
  /// **'{node} acts for'**
  String kpActsFor(String node);

  /// No description provided for @kpAspectOrb.
  ///
  /// In en, this message translates to:
  /// **'orb 8°'**
  String get kpAspectOrb;

  /// No description provided for @kpAspectSign.
  ///
  /// In en, this message translates to:
  /// **'by sign'**
  String get kpAspectSign;

  /// No description provided for @kpAspects.
  ///
  /// In en, this message translates to:
  /// **'Aspects'**
  String get kpAspects;

  /// No description provided for @kpAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get kpAuthor;

  /// No description provided for @kpChartTitle.
  ///
  /// In en, this message translates to:
  /// **'KP chart (Placidus cusps)'**
  String get kpChartTitle;

  /// No description provided for @kpComponent.
  ///
  /// In en, this message translates to:
  /// **'Component'**
  String get kpComponent;

  /// No description provided for @kpCusp.
  ///
  /// In en, this message translates to:
  /// **'Cusp'**
  String get kpCusp;

  /// No description provided for @kpCuspN.
  ///
  /// In en, this message translates to:
  /// **'Cusp {n}'**
  String kpCuspN(int n);

  /// No description provided for @kpCuspSubLord.
  ///
  /// In en, this message translates to:
  /// **'Cuspal sub lord'**
  String get kpCuspSubLord;

  /// No description provided for @kpCuspSubLordValue.
  ///
  /// In en, this message translates to:
  /// **'Cusp {cusp}: {sub}, in the star of {star}'**
  String kpCuspSubLordValue(int cusp, String sub, String star);

  /// No description provided for @kpCuspsPlacidus.
  ///
  /// In en, this message translates to:
  /// **'Cusps (Placidus)'**
  String get kpCuspsPlacidus;

  /// No description provided for @kpDayLord.
  ///
  /// In en, this message translates to:
  /// **'Day lord (sunrise: {sunrise})'**
  String kpDayLord(String sunrise);

  /// No description provided for @kpEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get kpEvent;

  /// No description provided for @kpEventName.
  ///
  /// In en, this message translates to:
  /// **'{id, select, marriage{Marriage} service{Service} promotion{Promotion} business{Business} retirement{Retirement} transfer{Transfer} children{Children} education{Education} higher_studies_abroad{Higher studies abroad} property_purchase{Property purchase} vehicle{Vehicle} foreign_travel{Foreign travel} litigation_competition{Litigation, competition} money_gain{Money gain} borrowing{Borrowing} debt_repayment{Debt repayment} disease{Disease} recovery{Recovery} imprisonment{Imprisonment} politics{Politics} pension{Pension} danger_to_life{Danger to life} accident{Accident} suicide{Suicide} foreign_settlement{Foreign settlement} second_marriage{Second marriage} journey{Journey} love{Love} children_count{Number of children} abortion{Abortion} lottery_speculation{Lottery, speculation} divorce_separation{Divorce, separation} multiple_marriage{Multiple marriages} widow_marriage{Widow remarriage} inheritance{Inheritance} cheating{Cheating} raid{Raid} timing{Timing} horary{Horary} reunion{Reunion} tenant{Tenant} lost_property{Lost property} missing_person{Missing person} residence_change{Change of residence} marital_happiness{Marital happiness} surgery{Surgery} pilgrimage{Pilgrimage} vehicle_sale{Vehicle sale} adoption{Adoption} hospitalisation{Hospitalisation} child_health{Child health} delivery{Delivery (childbirth)} assault{Assault} meetings{Meetings} lost_document{Lost document} travel{Travel} sports{Sports} spiritual{Spiritual} status{Status} illicit_relation{Illicit relation} enemies{Enemies} residence{Residence} theft{Theft} misc{Miscellaneous} general_promise{General promise} significators{Significators} horary_general{Horary (general)} retrograde{Retrograde planets} marital_harmony{Marital harmony} extramarital{Extramarital relation} gain_through_spouse{Gain through spouse} popularity{Popularity} lost_article{Lost article} delay{Delay} suspension{Suspension} return_home{Return home} property_sale{Property sale} eyesight{Eyesight} publication{Publication} spirituality{Spirituality} news{News} other{{id}}}'**
  String kpEventName(String id);

  /// No description provided for @kpEventSignificators.
  ///
  /// In en, this message translates to:
  /// **'Event significators'**
  String get kpEventSignificators;

  /// No description provided for @kpExperimental.
  ///
  /// In en, this message translates to:
  /// **'experimental'**
  String get kpExperimental;

  /// No description provided for @kpExperimentalTip.
  ///
  /// In en, this message translates to:
  /// **'Experimental: these rules are a guide, and the timing they give is approximate. Check against the chart before relying on it.'**
  String get kpExperimentalTip;

  /// No description provided for @kpFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get kpFrom;

  /// No description provided for @kpHorary.
  ///
  /// In en, this message translates to:
  /// **'Horary'**
  String get kpHorary;

  /// No description provided for @kpHoraryChart.
  ///
  /// In en, this message translates to:
  /// **'Horary chart, number {n}'**
  String kpHoraryChart(int n);

  /// No description provided for @kpHoraryError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 249'**
  String get kpHoraryError;

  /// No description provided for @kpHoraryMoment.
  ///
  /// In en, this message translates to:
  /// **'Moment and place: {moment}, chart place'**
  String kpHoraryMoment(String moment);

  /// No description provided for @kpHoraryNumber.
  ///
  /// In en, this message translates to:
  /// **'Horary number (1-249)'**
  String get kpHoraryNumber;

  /// No description provided for @kpHouse.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get kpHouse;

  /// No description provided for @kpHouseSignificators.
  ///
  /// In en, this message translates to:
  /// **'House significators, strongest first'**
  String get kpHouseSignificators;

  /// No description provided for @kpInStarOfRetro.
  ///
  /// In en, this message translates to:
  /// **'in the star of {planet} ({retro})'**
  String kpInStarOfRetro(String planet, String retro);

  /// No description provided for @kpLevel1.
  ///
  /// In en, this message translates to:
  /// **'1 · In occupants\' stars'**
  String get kpLevel1;

  /// No description provided for @kpLevel2.
  ///
  /// In en, this message translates to:
  /// **'2 · Occupants'**
  String get kpLevel2;

  /// No description provided for @kpLevel3.
  ///
  /// In en, this message translates to:
  /// **'3 · In lord\'s star'**
  String get kpLevel3;

  /// No description provided for @kpLevel4.
  ///
  /// In en, this message translates to:
  /// **'4 · Lord'**
  String get kpLevel4;

  /// No description provided for @kpLevel5.
  ///
  /// In en, this message translates to:
  /// **'5 · Conjoined / aspecting'**
  String get kpLevel5;

  /// No description provided for @kpLevel5Toggle.
  ///
  /// In en, this message translates to:
  /// **'Level 5'**
  String get kpLevel5Toggle;

  /// No description provided for @kpNeedAll.
  ///
  /// In en, this message translates to:
  /// **'all houses'**
  String get kpNeedAll;

  /// No description provided for @kpNeedAny.
  ///
  /// In en, this message translates to:
  /// **'any house'**
  String get kpNeedAny;

  /// No description provided for @kpNeedIs.
  ///
  /// In en, this message translates to:
  /// **'{need, select, any{need any} all{need all} other{need {need}}}'**
  String kpNeedIs(String need);

  /// No description provided for @kpNeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Need'**
  String get kpNeedLabel;

  /// No description provided for @kpNeedRule.
  ///
  /// In en, this message translates to:
  /// **'rule\'s own'**
  String get kpNeedRule;

  /// No description provided for @kpNeedsPlanet.
  ///
  /// In en, this message translates to:
  /// **'KSK also asks for a link to {planet} (not checked here).'**
  String kpNeedsPlanet(String planet);

  /// No description provided for @kpNegatingHouses.
  ///
  /// In en, this message translates to:
  /// **'Negating houses'**
  String get kpNegatingHouses;

  /// No description provided for @kpNoPeriods.
  ///
  /// In en, this message translates to:
  /// **'No period in this span has all its lords among the significators.'**
  String get kpNoPeriods;

  /// No description provided for @kpNoRule.
  ///
  /// In en, this message translates to:
  /// **'This author gives no cusp and houses for this event.'**
  String get kpNoRule;

  /// No description provided for @kpNodeAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get kpNodeAll;

  /// No description provided for @kpNodeRule.
  ///
  /// In en, this message translates to:
  /// **'Node rule'**
  String get kpNodeRule;

  /// No description provided for @kpNodeSign.
  ///
  /// In en, this message translates to:
  /// **'sign'**
  String get kpNodeSign;

  /// No description provided for @kpNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get kpNone;

  /// No description provided for @kpPlanetSignifies.
  ///
  /// In en, this message translates to:
  /// **'Houses signified by each planet'**
  String get kpPlanetSignifies;

  /// No description provided for @kpPlanets.
  ///
  /// In en, this message translates to:
  /// **'Planets'**
  String get kpPlanets;

  /// No description provided for @kpPopular.
  ///
  /// In en, this message translates to:
  /// **'popular'**
  String get kpPopular;

  /// No description provided for @kpPromiseOf.
  ///
  /// In en, this message translates to:
  /// **'Promise: {event}'**
  String kpPromiseOf(String event);

  /// No description provided for @kpRankByRp.
  ///
  /// In en, this message translates to:
  /// **'Rank by ruling planets'**
  String get kpRankByRp;

  /// No description provided for @kpRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get kpRejected;

  /// No description provided for @kpRetroDeniesHorary.
  ///
  /// In en, this message translates to:
  /// **'denies in horary'**
  String get kpRetroDeniesHorary;

  /// No description provided for @kpRetroNatal.
  ///
  /// In en, this message translates to:
  /// **'noted only in a natal chart'**
  String get kpRetroNatal;

  /// No description provided for @kpRpAtCursor.
  ///
  /// In en, this message translates to:
  /// **'Ruling planets at the cursor'**
  String get kpRpAtCursor;

  /// No description provided for @kpRpHits.
  ///
  /// In en, this message translates to:
  /// **'RP hits'**
  String get kpRpHits;

  /// No description provided for @kpRpOrder.
  ///
  /// In en, this message translates to:
  /// **'RP order'**
  String get kpRpOrder;

  /// No description provided for @kpRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get kpRule;

  /// No description provided for @kpRulingAt.
  ///
  /// In en, this message translates to:
  /// **'Ruling planets at {moment}'**
  String kpRulingAt(String moment);

  /// No description provided for @kpRulingStrongestFirst.
  ///
  /// In en, this message translates to:
  /// **'Ruling, strongest first'**
  String get kpRulingStrongestFirst;

  /// No description provided for @kpSecondary.
  ///
  /// In en, this message translates to:
  /// **'secondary'**
  String get kpSecondary;

  /// No description provided for @kpSignLord.
  ///
  /// In en, this message translates to:
  /// **'Sign lord'**
  String get kpSignLord;

  /// No description provided for @kpSignLordOf.
  ///
  /// In en, this message translates to:
  /// **'{point} sign lord'**
  String kpSignLordOf(String point);

  /// No description provided for @kpSignified.
  ///
  /// In en, this message translates to:
  /// **'signified'**
  String get kpSignified;

  /// No description provided for @kpSignifiesHouses.
  ///
  /// In en, this message translates to:
  /// **'Sub lord signifies houses'**
  String get kpSignifiesHouses;

  /// No description provided for @kpSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get kpSources;

  /// No description provided for @kpSpan.
  ///
  /// In en, this message translates to:
  /// **'Span'**
  String get kpSpan;

  /// No description provided for @kpStarLordOf.
  ///
  /// In en, this message translates to:
  /// **'{point} star lord'**
  String kpStarLordOf(String point);

  /// No description provided for @kpStarRetroHorary.
  ///
  /// In en, this message translates to:
  /// **'a yes becomes qualified in horary'**
  String get kpStarRetroHorary;

  /// No description provided for @kpSubSubLord.
  ///
  /// In en, this message translates to:
  /// **'Sub-sub lord'**
  String get kpSubSubLord;

  /// No description provided for @kpSunriseAstronomical.
  ///
  /// In en, this message translates to:
  /// **'astronomical'**
  String get kpSunriseAstronomical;

  /// No description provided for @kpSunriseHindu.
  ///
  /// In en, this message translates to:
  /// **'Hindu'**
  String get kpSunriseHindu;

  /// No description provided for @kpSupportingHouses.
  ///
  /// In en, this message translates to:
  /// **'Supporting houses'**
  String get kpSupportingHouses;

  /// No description provided for @kpTabCusps.
  ///
  /// In en, this message translates to:
  /// **'Cusps and planets'**
  String get kpTabCusps;

  /// No description provided for @kpTabPromise.
  ///
  /// In en, this message translates to:
  /// **'Promise and timing'**
  String get kpTabPromise;

  /// No description provided for @kpTabRuling.
  ///
  /// In en, this message translates to:
  /// **'Ruling planets'**
  String get kpTabRuling;

  /// No description provided for @kpTabSignificators.
  ///
  /// In en, this message translates to:
  /// **'Significators'**
  String get kpTabSignificators;

  /// No description provided for @kpTimingFrom.
  ///
  /// In en, this message translates to:
  /// **'Timing from {date}'**
  String kpTimingFrom(String date);

  /// No description provided for @kpTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get kpTo;

  /// No description provided for @kpToConfirm.
  ///
  /// In en, this message translates to:
  /// **'to confirm'**
  String get kpToConfirm;

  /// No description provided for @kpUsesProfile.
  ///
  /// In en, this message translates to:
  /// **'KP New {ayanamsa} · Placidus · mean node'**
  String kpUsesProfile(String ayanamsa);

  /// No description provided for @kpVerdict.
  ///
  /// In en, this message translates to:
  /// **'Verdict'**
  String get kpVerdict;

  /// No description provided for @kpVerdictNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get kpVerdictNo;

  /// No description provided for @kpVerdictQualified.
  ///
  /// In en, this message translates to:
  /// **'qualified'**
  String get kpVerdictQualified;

  /// No description provided for @kpVerdictUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get kpVerdictUnknown;

  /// No description provided for @kpVerdictYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get kpVerdictYes;

  /// No description provided for @kpYears.
  ///
  /// In en, this message translates to:
  /// **'{n} years'**
  String kpYears(int n);

  /// No description provided for @rulesAgrees.
  ///
  /// In en, this message translates to:
  /// **'agrees'**
  String get rulesAgrees;

  /// No description provided for @rulesAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get rulesAll;

  /// No description provided for @rulesAshtakoota.
  ///
  /// In en, this message translates to:
  /// **'Ashtakoota'**
  String get rulesAshtakoota;

  /// No description provided for @rulesAuspicious.
  ///
  /// In en, this message translates to:
  /// **'auspicious (above 18)'**
  String get rulesAuspicious;

  /// No description provided for @rulesBride.
  ///
  /// In en, this message translates to:
  /// **'Bride'**
  String get rulesBride;

  /// No description provided for @rulesBroad.
  ///
  /// In en, this message translates to:
  /// **'Broad'**
  String get rulesBroad;

  /// No description provided for @rulesBroadNote.
  ///
  /// In en, this message translates to:
  /// **'Broad: fires in most charts.'**
  String get rulesBroadNote;

  /// No description provided for @rulesCancelNote.
  ///
  /// In en, this message translates to:
  /// **'A cancellation removes the fault, not the points: the total is unchanged.'**
  String get rulesCancelNote;

  /// No description provided for @rulesCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get rulesCancelled;

  /// No description provided for @rulesCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get rulesCatalogue;

  /// No description provided for @rulesCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get rulesCategory;

  /// No description provided for @rulesChooseChart.
  ///
  /// In en, this message translates to:
  /// **'choose a chart'**
  String get rulesChooseChart;

  /// No description provided for @rulesClassical.
  ///
  /// In en, this message translates to:
  /// **'Classical'**
  String get rulesClassical;

  /// No description provided for @rulesCompleteNote.
  ///
  /// In en, this message translates to:
  /// **'Complete: hides rules whose condition encodes only part of the classical rule.'**
  String get rulesCompleteNote;

  /// No description provided for @rulesCompleteOnly.
  ///
  /// In en, this message translates to:
  /// **'Complete only'**
  String get rulesCompleteOnly;

  /// No description provided for @rulesDashaItem.
  ///
  /// In en, this message translates to:
  /// **'{id, select, dina{Dina} gana{Gana} mahendra{Mahendra} stri_dirgha{Stri dirgha} yoni{Yoni} rasi{Rasi} rasyadhipati{Rasyadhipati} vasya{Vasya} rajju{Rajju} vedha{Vedha} other{{id}}}'**
  String rulesDashaItem(String id);

  /// No description provided for @rulesDashakoota.
  ///
  /// In en, this message translates to:
  /// **'Dashakoota (Kalaprakasika ch. XIII)'**
  String get rulesDashakoota;

  /// No description provided for @rulesDashakootaResult.
  ///
  /// In en, this message translates to:
  /// **'{n} of 10 agree (5 needed).'**
  String rulesDashakootaResult(int n);

  /// No description provided for @rulesDosha.
  ///
  /// In en, this message translates to:
  /// **'dosha'**
  String get rulesDosha;

  /// No description provided for @rulesDoshaCancelled.
  ///
  /// In en, this message translates to:
  /// **'dosha, cancelled'**
  String get rulesDoshaCancelled;

  /// No description provided for @rulesDoshaCol.
  ///
  /// In en, this message translates to:
  /// **'Dosha'**
  String get rulesDoshaCol;

  /// No description provided for @rulesDoshaOf.
  ///
  /// In en, this message translates to:
  /// **'{koota} dosha'**
  String rulesDoshaOf(String koota);

  /// No description provided for @rulesDoshas.
  ///
  /// In en, this message translates to:
  /// **'Doshas and cancellations'**
  String get rulesDoshas;

  /// No description provided for @rulesEnglishOnly.
  ///
  /// In en, this message translates to:
  /// **'Hindi rule names and texts are draft translations of the English, not yet reviewed by an astrologer.'**
  String get rulesEnglishOnly;

  /// No description provided for @rulesFail.
  ///
  /// In en, this message translates to:
  /// **'fail'**
  String get rulesFail;

  /// No description provided for @rulesFault.
  ///
  /// In en, this message translates to:
  /// **'fault'**
  String get rulesFault;

  /// No description provided for @rulesFaultIgnored.
  ///
  /// In en, this message translates to:
  /// **'fault (ignored: sign lords friendly or signs 7th apart)'**
  String get rulesFaultIgnored;

  /// No description provided for @rulesGroom.
  ///
  /// In en, this message translates to:
  /// **'Groom'**
  String get rulesGroom;

  /// No description provided for @rulesGroup.
  ///
  /// In en, this message translates to:
  /// **'{id, select, arishta{Arishta} arishta_bhanga{Arishta bhanga} auspicious{Auspicious} chandra{Chandra} chaturgraha{Four-planet} daridra{Daridra} dhana{Dhana} dvigraha{Two-planet} inauspicious{Inauspicious} intellect{Intellect} mahapurusha{Mahapurusha} nabhasa{Nabhasa} panchagraha{Five-planet} parivartana{Parivartana} pravrajya{Pravrajya} raja{Raja} royal_association{Royal association} shadgraha{Six-planet} surya{Surya} trigraha{Three-planet} viparita_raja{Viparita raja} appearance{Appearance} birth{Birth} career{Career} children{Children} courage{Courage} dharma{Dharma} education{Education} expenditure{Expenditure} family{Family} father{Father} fortune{Fortune} gains{Gains} health{Health} home{Home} legal{Legal} longevity{Longevity} marriage{Marriage} personality{Personality} property{Property} relations{Relations} siblings{Siblings} status{Status} timing{Timing} travel{Travel} other{{id}}}'**
  String rulesGroup(String id);

  /// No description provided for @rulesHouseN.
  ///
  /// In en, this message translates to:
  /// **'house {n}'**
  String rulesHouseN(int n);

  /// No description provided for @rulesHouses.
  ///
  /// In en, this message translates to:
  /// **'houses {list}'**
  String rulesHouses(String list);

  /// No description provided for @rulesInvolves.
  ///
  /// In en, this message translates to:
  /// **'Involves'**
  String get rulesInvolves;

  /// No description provided for @rulesInvolving.
  ///
  /// In en, this message translates to:
  /// **'Rules involving {what}'**
  String rulesInvolving(String what);

  /// No description provided for @rulesKoota.
  ///
  /// In en, this message translates to:
  /// **'{id, select, varna{Varna} vashya{Vashya} tara{Tara} yoni{Yoni} graha_maitri{Graha maitri} gana{Gana} bhakoot{Bhakoot} nadi{Nadi} other{{id}}}'**
  String rulesKoota(String id);

  /// No description provided for @rulesKootaCol.
  ///
  /// In en, this message translates to:
  /// **'Koota'**
  String get rulesKootaCol;

  /// No description provided for @rulesKootaValue.
  ///
  /// In en, this message translates to:
  /// **'{id, select, shudra{Shudra} vaishya{Vaishya} kshatriya{Kshatriya} brahmin{Brahmin} horse{Horse} buffalo{Buffalo} lion{Lion} elephant{Elephant} sheep{Sheep} monkey{Monkey} mongoose{Mongoose} serpent{Serpent} deer{Deer} dog{Dog} cat{Cat} rat{Rat} tiger{Tiger} cow{Cow} deva{Deva} manushya{Manushya} rakshasa{Rakshasa} adi{Adi} madhya{Madhya} antya{Antya} other{{id}}}'**
  String rulesKootaValue(String id);

  /// No description provided for @rulesManglik.
  ///
  /// In en, this message translates to:
  /// **'Manglik (Brihat Parashara Hora Shastra 80.47)'**
  String get rulesManglik;

  /// No description provided for @rulesManglikBoth.
  ///
  /// In en, this message translates to:
  /// **'both have it: cancelled (Brihat Parashara Hora Shastra 80.49)'**
  String get rulesManglikBoth;

  /// No description provided for @rulesManglikNeither.
  ///
  /// In en, this message translates to:
  /// **'neither has it'**
  String get rulesManglikNeither;

  /// No description provided for @rulesManglikNo.
  ///
  /// In en, this message translates to:
  /// **'no (Mars in house {house})'**
  String rulesManglikNo(int house);

  /// No description provided for @rulesManglikNoMars.
  ///
  /// In en, this message translates to:
  /// **'no Mars in chart'**
  String get rulesManglikNoMars;

  /// No description provided for @rulesManglikOne.
  ///
  /// In en, this message translates to:
  /// **'only one has it: Manglik dosha'**
  String get rulesManglikOne;

  /// No description provided for @rulesManglikRelieved.
  ///
  /// In en, this message translates to:
  /// **'relieved (Mars in house {house}; {planets} aspect or join it)'**
  String rulesManglikRelieved(int house, String planets);

  /// No description provided for @rulesManglikVariant.
  ///
  /// In en, this message translates to:
  /// **'Variant (Mars in 4, 7, 8, 12 only)'**
  String get rulesManglikVariant;

  /// No description provided for @rulesManglikYes.
  ///
  /// In en, this message translates to:
  /// **'yes (Mars in house {house}, no benefic relief)'**
  String rulesManglikYes(int house);

  /// No description provided for @rulesMatchWith.
  ///
  /// In en, this message translates to:
  /// **'Match with'**
  String get rulesMatchWith;

  /// No description provided for @rulesMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get rulesMax;

  /// No description provided for @rulesNeeds.
  ///
  /// In en, this message translates to:
  /// **'needs {what} (not available yet)'**
  String rulesNeeds(String what);

  /// No description provided for @rulesNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get rulesNo;

  /// No description provided for @rulesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No rules match these filters.'**
  String get rulesNoMatch;

  /// No description provided for @rulesNoRuling.
  ///
  /// In en, this message translates to:
  /// **'no ruling'**
  String get rulesNoRuling;

  /// No description provided for @rulesNonClassical.
  ///
  /// In en, this message translates to:
  /// **'Non-classical'**
  String get rulesNonClassical;

  /// No description provided for @rulesNone.
  ///
  /// In en, this message translates to:
  /// **'None.'**
  String get rulesNone;

  /// No description provided for @rulesNoneInvolve.
  ///
  /// In en, this message translates to:
  /// **'No rule present in this chart involves it.'**
  String get rulesNoneInvolve;

  /// No description provided for @rulesNotAuspicious.
  ///
  /// In en, this message translates to:
  /// **'not auspicious (18 or less)'**
  String get rulesNotAuspicious;

  /// No description provided for @rulesNotCancelled.
  ///
  /// In en, this message translates to:
  /// **'not cancelled'**
  String get rulesNotCancelled;

  /// No description provided for @rulesNotPresent.
  ///
  /// In en, this message translates to:
  /// **'not present'**
  String get rulesNotPresent;

  /// No description provided for @rulesNoteAuspiciousPada.
  ///
  /// In en, this message translates to:
  /// **'Same star and sign, different pada: auspicious (Muhurta Chintamani 6.36)'**
  String get rulesNoteAuspiciousPada;

  /// No description provided for @rulesNoteBhakootNadi.
  ///
  /// In en, this message translates to:
  /// **'Bhakoot dosha cannot be cancelled: same nadi (Muhurta Chintamani 6.32)'**
  String get rulesNoteBhakootNadi;

  /// No description provided for @rulesNoteCondemnedPada.
  ///
  /// In en, this message translates to:
  /// **'Same star, sign and pada: condemned (Muhurta Martanda, vivaha 6)'**
  String get rulesNoteCondemnedPada;

  /// No description provided for @rulesNoteTara1019.
  ///
  /// In en, this message translates to:
  /// **'10th/19th star with a bad bhakoot is forbidden (Piyushadhara commentary on Muhurta Chintamani 6.24)'**
  String get rulesNoteTara1019;

  /// No description provided for @rulesPartial.
  ///
  /// In en, this message translates to:
  /// **'partly checked'**
  String get rulesPartial;

  /// No description provided for @rulesPass.
  ///
  /// In en, this message translates to:
  /// **'pass'**
  String get rulesPass;

  /// No description provided for @rulesPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get rulesPoints;

  /// No description provided for @rulesPresent.
  ///
  /// In en, this message translates to:
  /// **'present'**
  String get rulesPresent;

  /// No description provided for @rulesPresentCounts.
  ///
  /// In en, this message translates to:
  /// **'{yogas} yogas, {readings} readings present'**
  String rulesPresentCounts(int yogas, int readings);

  /// No description provided for @rulesPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get rulesPrimary;

  /// No description provided for @rulesReadings.
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get rulesReadings;

  /// No description provided for @rulesResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get rulesResult;

  /// No description provided for @rulesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search name, text or source'**
  String get rulesSearch;

  /// No description provided for @rulesSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get rulesSecondary;

  /// No description provided for @rulesSensitive.
  ///
  /// In en, this message translates to:
  /// **'Sensitive'**
  String get rulesSensitive;

  /// No description provided for @rulesSensitiveNote.
  ///
  /// In en, this message translates to:
  /// **'Sensitive: death, longevity, widowhood, morality, family loss; left out of client reports unless ticked.'**
  String get rulesSensitiveNote;

  /// No description provided for @rulesShown.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} shown'**
  String rulesShown(int shown, int total);

  /// No description provided for @rulesSourceBook.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get rulesSourceBook;

  /// No description provided for @rulesSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get rulesSources;

  /// No description provided for @rulesSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get rulesSwap;

  /// No description provided for @rulesToConfirm.
  ///
  /// In en, this message translates to:
  /// **'to confirm'**
  String get rulesToConfirm;

  /// No description provided for @rulesTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get rulesTopic;

  /// No description provided for @rulesTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get rulesTotal;

  /// No description provided for @rulesTotalMc.
  ///
  /// In en, this message translates to:
  /// **'Total gunas'**
  String get rulesTotalMc;

  /// No description provided for @rulesUnverified.
  ///
  /// In en, this message translates to:
  /// **'unverified'**
  String get rulesUnverified;

  /// No description provided for @rulesVashyaNote.
  ///
  /// In en, this message translates to:
  /// **'Source: Muhurta Chintamani 6.21-34 (vashya 6.23, with Kalaprakasika p.75 where it leaves it to usage; yoni 6.25-26). Popular apps use modern vashya and yoni tables, so their totals can differ.'**
  String get rulesVashyaNote;

  /// No description provided for @rulesVerdict.
  ///
  /// In en, this message translates to:
  /// **'Verdict'**
  String get rulesVerdict;

  /// No description provided for @rulesVerifiedNote.
  ///
  /// In en, this message translates to:
  /// **'Verified: condition checked against a primary verse.'**
  String get rulesVerifiedNote;

  /// No description provided for @rulesVerifiedOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified only'**
  String get rulesVerifiedOnly;

  /// No description provided for @rulesWhyGoodBhakoot.
  ///
  /// In en, this message translates to:
  /// **'good bhakoot'**
  String get rulesWhyGoodBhakoot;

  /// No description provided for @rulesWhyNavamsaLords.
  ///
  /// In en, this message translates to:
  /// **'navamsa lords friends'**
  String get rulesWhyNavamsaLords;

  /// No description provided for @rulesWhyNavamsaLordsUnchecked.
  ///
  /// In en, this message translates to:
  /// **'navamsa lords friends (their strength not checked)'**
  String get rulesWhyNavamsaLordsUnchecked;

  /// No description provided for @rulesWhyOneLord.
  ///
  /// In en, this message translates to:
  /// **'one lord'**
  String get rulesWhyOneLord;

  /// No description provided for @rulesWhySameSign.
  ///
  /// In en, this message translates to:
  /// **'same sign, different star'**
  String get rulesWhySameSign;

  /// No description provided for @rulesWhySameStar.
  ///
  /// In en, this message translates to:
  /// **'same star, different sign'**
  String get rulesWhySameStar;

  /// No description provided for @rulesWhySignLords.
  ///
  /// In en, this message translates to:
  /// **'sign lords friends'**
  String get rulesWhySignLords;

  /// No description provided for @rulesWhyTara.
  ///
  /// In en, this message translates to:
  /// **'tara good both ways'**
  String get rulesWhyTara;

  /// No description provided for @rulesWhyVashya.
  ///
  /// In en, this message translates to:
  /// **'bride\'s sign vashya to groom\'s'**
  String get rulesWhyVashya;

  /// No description provided for @rulesYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get rulesYes;

  /// No description provided for @rulesDraftTranslation.
  ///
  /// In en, this message translates to:
  /// **'draft translation'**
  String get rulesDraftTranslation;

  /// No description provided for @strengthAfterReduction.
  ///
  /// In en, this message translates to:
  /// **'After reduction'**
  String get strengthAfterReduction;

  /// No description provided for @strengthArudha.
  ///
  /// In en, this message translates to:
  /// **'Arudha of house {n}'**
  String strengthArudha(String n);

  /// No description provided for @strengthArudhaLagna.
  ///
  /// In en, this message translates to:
  /// **'Arudha lagna'**
  String get strengthArudhaLagna;

  /// No description provided for @strengthAspects.
  ///
  /// In en, this message translates to:
  /// **'Aspects'**
  String get strengthAspects;

  /// No description provided for @strengthAyana.
  ///
  /// In en, this message translates to:
  /// **'Ayana'**
  String get strengthAyana;

  /// No description provided for @strengthBavChart.
  ///
  /// In en, this message translates to:
  /// **'BAV of {planet}'**
  String strengthBavChart(String planet);

  /// No description provided for @strengthBeforeReduction.
  ///
  /// In en, this message translates to:
  /// **'Before reduction'**
  String get strengthBeforeReduction;

  /// No description provided for @strengthBhavaBala.
  ///
  /// In en, this message translates to:
  /// **'Bhava bala'**
  String get strengthBhavaBala;

  /// No description provided for @strengthBhavaLagna.
  ///
  /// In en, this message translates to:
  /// **'Bhava lagna'**
  String get strengthBhavaLagna;

  /// No description provided for @strengthBindus.
  ///
  /// In en, this message translates to:
  /// **'Bindus (BAV and SAV)'**
  String get strengthBindus;

  /// No description provided for @strengthBindusIn.
  ///
  /// In en, this message translates to:
  /// **'{n} bindus in {sign}'**
  String strengthBindusIn(int n, String sign);

  /// No description provided for @strengthBirthPeriod.
  ///
  /// In en, this message translates to:
  /// **'Birth period: {period}'**
  String strengthBirthPeriod(String period);

  /// No description provided for @strengthCharaCount.
  ///
  /// In en, this message translates to:
  /// **'Chara count'**
  String get strengthCharaCount;

  /// No description provided for @strengthCharaCycles.
  ///
  /// In en, this message translates to:
  /// **'Chara cycles'**
  String get strengthCharaCycles;

  /// No description provided for @strengthCharaDasha.
  ///
  /// In en, this message translates to:
  /// **'Chara dasha (year of 365.2422 days)'**
  String get strengthCharaDasha;

  /// No description provided for @strengthCharaKarakas.
  ///
  /// In en, this message translates to:
  /// **'Chara karakas'**
  String get strengthCharaKarakas;

  /// No description provided for @strengthCheshta.
  ///
  /// In en, this message translates to:
  /// **'Cheshta'**
  String get strengthCheshta;

  /// No description provided for @strengthCheshtaRasmi.
  ///
  /// In en, this message translates to:
  /// **'Cheshta rasmi'**
  String get strengthCheshtaRasmi;

  /// No description provided for @strengthCoLords.
  ///
  /// In en, this message translates to:
  /// **'Co-lords used'**
  String get strengthCoLords;

  /// No description provided for @strengthContributor.
  ///
  /// In en, this message translates to:
  /// **'Contributor'**
  String get strengthContributor;

  /// No description provided for @strengthDasavarga.
  ///
  /// In en, this message translates to:
  /// **'Dasavarga'**
  String get strengthDasavarga;

  /// No description provided for @strengthDay.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get strengthDay;

  /// No description provided for @strengthDeclination.
  ///
  /// In en, this message translates to:
  /// **'Declination'**
  String get strengthDeclination;

  /// No description provided for @strengthDig.
  ///
  /// In en, this message translates to:
  /// **'Dig'**
  String get strengthDig;

  /// No description provided for @strengthDignity.
  ///
  /// In en, this message translates to:
  /// **'Dignity'**
  String get strengthDignity;

  /// No description provided for @strengthDoubleSunAyana.
  ///
  /// In en, this message translates to:
  /// **'Double Sun ayana'**
  String get strengthDoubleSunAyana;

  /// No description provided for @strengthDrekkana.
  ///
  /// In en, this message translates to:
  /// **'Drekkana'**
  String get strengthDrekkana;

  /// No description provided for @strengthDrik.
  ///
  /// In en, this message translates to:
  /// **'Drik'**
  String get strengthDrik;

  /// No description provided for @strengthFromAries.
  ///
  /// In en, this message translates to:
  /// **'From Aries'**
  String get strengthFromAries;

  /// No description provided for @strengthGhatikaLagna.
  ///
  /// In en, this message translates to:
  /// **'Ghatika lagna'**
  String get strengthGhatikaLagna;

  /// No description provided for @strengthGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get strengthGrade;

  /// No description provided for @strengthGradeAdv.
  ///
  /// In en, this message translates to:
  /// **'adverse'**
  String get strengthGradeAdv;

  /// No description provided for @strengthGradeFav.
  ///
  /// In en, this message translates to:
  /// **'favourable'**
  String get strengthGradeFav;

  /// No description provided for @strengthGradeMed.
  ///
  /// In en, this message translates to:
  /// **'medium'**
  String get strengthGradeMed;

  /// No description provided for @strengthGrahaPinda.
  ///
  /// In en, this message translates to:
  /// **'Graha pinda'**
  String get strengthGrahaPinda;

  /// No description provided for @strengthHoraLagna.
  ///
  /// In en, this message translates to:
  /// **'Hora lagna'**
  String get strengthHoraLagna;

  /// No description provided for @strengthHouse.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get strengthHouse;

  /// No description provided for @strengthInclusive.
  ///
  /// In en, this message translates to:
  /// **'Inclusive'**
  String get strengthInclusive;

  /// No description provided for @strengthIshta.
  ///
  /// In en, this message translates to:
  /// **'Ishta'**
  String get strengthIshta;

  /// No description provided for @strengthIshtaKashta.
  ///
  /// In en, this message translates to:
  /// **'Ishta / kashta'**
  String get strengthIshtaKashta;

  /// No description provided for @strengthKala.
  ///
  /// In en, this message translates to:
  /// **'Kala'**
  String get strengthKala;

  /// No description provided for @strengthKalaParts.
  ///
  /// In en, this message translates to:
  /// **'Kala parts'**
  String get strengthKalaParts;

  /// No description provided for @strengthKaraka.
  ///
  /// In en, this message translates to:
  /// **'Karaka'**
  String get strengthKaraka;

  /// No description provided for @strengthKarakamsa.
  ///
  /// In en, this message translates to:
  /// **'Karakamsa (navamsa sign of the atmakaraka)'**
  String get strengthKarakamsa;

  /// No description provided for @strengthKarakas.
  ///
  /// In en, this message translates to:
  /// **'Karakas'**
  String get strengthKarakas;

  /// No description provided for @strengthKashta.
  ///
  /// In en, this message translates to:
  /// **'Kashta'**
  String get strengthKashta;

  /// No description provided for @strengthKendradi.
  ///
  /// In en, this message translates to:
  /// **'Kendradi'**
  String get strengthKendradi;

  /// No description provided for @strengthLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get strengthLongitude;

  /// No description provided for @strengthLord.
  ///
  /// In en, this message translates to:
  /// **'Lord'**
  String get strengthLord;

  /// No description provided for @strengthLordNotSign.
  ///
  /// In en, this message translates to:
  /// **'This scheme gives a lord, not a sign:'**
  String get strengthLordNotSign;

  /// No description provided for @strengthMadhya.
  ///
  /// In en, this message translates to:
  /// **'Madhya'**
  String get strengthMadhya;

  /// No description provided for @strengthMinusOne.
  ///
  /// In en, this message translates to:
  /// **'Minus one'**
  String get strengthMinusOne;

  /// No description provided for @strengthModeGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get strengthModeGrid;

  /// No description provided for @strengthModeSingle.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get strengthModeSingle;

  /// No description provided for @strengthModeTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get strengthModeTable;

  /// No description provided for @strengthModern.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get strengthModern;

  /// No description provided for @strengthNaisargika.
  ///
  /// In en, this message translates to:
  /// **'Naisargika'**
  String get strengthNaisargika;

  /// No description provided for @strengthNathonnata.
  ///
  /// In en, this message translates to:
  /// **'Nathonnata'**
  String get strengthNathonnata;

  /// No description provided for @strengthNextVarga.
  ///
  /// In en, this message translates to:
  /// **'Next varga (Right arrow)'**
  String get strengthNextVarga;

  /// No description provided for @strengthNight.
  ///
  /// In en, this message translates to:
  /// **'night'**
  String get strengthNight;

  /// No description provided for @strengthNoEffect.
  ///
  /// In en, this message translates to:
  /// **'No effect on this chart: {options}.'**
  String strengthNoEffect(String options);

  /// No description provided for @strengthOjayugma.
  ///
  /// In en, this message translates to:
  /// **'Ojayugma'**
  String get strengthOjayugma;

  /// No description provided for @strengthPadaSigns.
  ///
  /// In en, this message translates to:
  /// **'Arudha padas'**
  String get strengthPadaSigns;

  /// No description provided for @strengthPadas.
  ///
  /// In en, this message translates to:
  /// **'Arudha padas and upapada'**
  String get strengthPadas;

  /// No description provided for @strengthPaksha.
  ///
  /// In en, this message translates to:
  /// **'Paksha'**
  String get strengthPaksha;

  /// No description provided for @strengthParivritti.
  ///
  /// In en, this message translates to:
  /// **'Parivritti'**
  String get strengthParivritti;

  /// No description provided for @strengthPart.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get strengthPart;

  /// No description provided for @strengthPindas.
  ///
  /// In en, this message translates to:
  /// **'Pindas (after shodhana)'**
  String get strengthPindas;

  /// No description provided for @strengthPlanet.
  ///
  /// In en, this message translates to:
  /// **'Planet'**
  String get strengthPlanet;

  /// No description provided for @strengthPrevVarga.
  ///
  /// In en, this message translates to:
  /// **'Previous varga (Left arrow)'**
  String get strengthPrevVarga;

  /// No description provided for @strengthPurposeD1.
  ///
  /// In en, this message translates to:
  /// **'body'**
  String get strengthPurposeD1;

  /// No description provided for @strengthPurposeD10.
  ///
  /// In en, this message translates to:
  /// **'career'**
  String get strengthPurposeD10;

  /// No description provided for @strengthPurposeD12.
  ///
  /// In en, this message translates to:
  /// **'parents'**
  String get strengthPurposeD12;

  /// No description provided for @strengthPurposeD16.
  ///
  /// In en, this message translates to:
  /// **'vehicles'**
  String get strengthPurposeD16;

  /// No description provided for @strengthPurposeD2.
  ///
  /// In en, this message translates to:
  /// **'wealth'**
  String get strengthPurposeD2;

  /// No description provided for @strengthPurposeD20.
  ///
  /// In en, this message translates to:
  /// **'worship'**
  String get strengthPurposeD20;

  /// No description provided for @strengthPurposeD24.
  ///
  /// In en, this message translates to:
  /// **'learning'**
  String get strengthPurposeD24;

  /// No description provided for @strengthPurposeD27.
  ///
  /// In en, this message translates to:
  /// **'strength'**
  String get strengthPurposeD27;

  /// No description provided for @strengthPurposeD3.
  ///
  /// In en, this message translates to:
  /// **'siblings'**
  String get strengthPurposeD3;

  /// No description provided for @strengthPurposeD30.
  ///
  /// In en, this message translates to:
  /// **'misfortune'**
  String get strengthPurposeD30;

  /// No description provided for @strengthPurposeD4.
  ///
  /// In en, this message translates to:
  /// **'property'**
  String get strengthPurposeD4;

  /// No description provided for @strengthPurposeD40.
  ///
  /// In en, this message translates to:
  /// **'maternal line'**
  String get strengthPurposeD40;

  /// No description provided for @strengthPurposeD45.
  ///
  /// In en, this message translates to:
  /// **'paternal line'**
  String get strengthPurposeD45;

  /// No description provided for @strengthPurposeD60.
  ///
  /// In en, this message translates to:
  /// **'past deeds'**
  String get strengthPurposeD60;

  /// No description provided for @strengthPurposeD7.
  ///
  /// In en, this message translates to:
  /// **'children'**
  String get strengthPurposeD7;

  /// No description provided for @strengthPurposeD9.
  ///
  /// In en, this message translates to:
  /// **'spouse'**
  String get strengthPurposeD9;

  /// No description provided for @strengthRamanRule12.
  ///
  /// In en, this message translates to:
  /// **'Raman rule 12'**
  String get strengthRamanRule12;

  /// No description provided for @strengthRank.
  ///
  /// In en, this message translates to:
  /// **'Rank'**
  String get strengthRank;

  /// No description provided for @strengthRasiDrishti.
  ///
  /// In en, this message translates to:
  /// **'Rasi drishti'**
  String get strengthRasiDrishti;

  /// No description provided for @strengthRasiPinda.
  ///
  /// In en, this message translates to:
  /// **'Rasi pinda'**
  String get strengthRasiPinda;

  /// No description provided for @strengthRatio.
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get strengthRatio;

  /// No description provided for @strengthRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get strengthRequired;

  /// No description provided for @strengthRupas.
  ///
  /// In en, this message translates to:
  /// **'Rupas'**
  String get strengthRupas;

  /// No description provided for @strengthSaptavargaja.
  ///
  /// In en, this message translates to:
  /// **'Saptavargaja'**
  String get strengthSaptavargaja;

  /// No description provided for @strengthSavChart.
  ///
  /// In en, this message translates to:
  /// **'SAV chart (bindus per sign)'**
  String get strengthSavChart;

  /// No description provided for @strengthSavNote.
  ///
  /// In en, this message translates to:
  /// **'Grade: favourable > 30, medium 25-30, adverse < 25 (SAV, Brihat Parashara Hora Shastra 72.3-5). SAV excludes the lagna row.'**
  String get strengthSavNote;

  /// No description provided for @strengthSevenRahuOnTie.
  ///
  /// In en, this message translates to:
  /// **'7, Rahu on a tie'**
  String get strengthSevenRahuOnTie;

  /// No description provided for @strengthShadbala.
  ///
  /// In en, this message translates to:
  /// **'Shadbala'**
  String get strengthShadbala;

  /// No description provided for @strengthShadbalaNote.
  ///
  /// In en, this message translates to:
  /// **'Virupas; 60 virupas = 1 rupa. Required minimum from Brihat Parashara Hora Shastra 27.32-33.'**
  String get strengthShadbalaNote;

  /// No description provided for @strengthShadvarga.
  ///
  /// In en, this message translates to:
  /// **'Shadvarga'**
  String get strengthShadvarga;

  /// No description provided for @strengthShodasavarga.
  ///
  /// In en, this message translates to:
  /// **'Shodasavarga'**
  String get strengthShodasavarga;

  /// No description provided for @strengthShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get strengthShow;

  /// No description provided for @strengthSpecialLagnas.
  ///
  /// In en, this message translates to:
  /// **'Special lagnas'**
  String get strengthSpecialLagnas;

  /// No description provided for @strengthSthana.
  ///
  /// In en, this message translates to:
  /// **'Sthana'**
  String get strengthSthana;

  /// No description provided for @strengthSthanaParts.
  ///
  /// In en, this message translates to:
  /// **'Sthana parts'**
  String get strengthSthanaParts;

  /// No description provided for @strengthStrong.
  ///
  /// In en, this message translates to:
  /// **'strong'**
  String get strengthStrong;

  /// No description provided for @strengthSuryaSiddhanta.
  ///
  /// In en, this message translates to:
  /// **'Surya Siddhanta'**
  String get strengthSuryaSiddhanta;

  /// No description provided for @strengthTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get strengthTable;

  /// No description provided for @strengthTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get strengthTotal;

  /// No description provided for @strengthTotalVirupas.
  ///
  /// In en, this message translates to:
  /// **'Total (virupas)'**
  String get strengthTotalVirupas;

  /// No description provided for @strengthTribhaga.
  ///
  /// In en, this message translates to:
  /// **'Tribhaga'**
  String get strengthTribhaga;

  /// No description provided for @strengthUchcha.
  ///
  /// In en, this message translates to:
  /// **'Uchcha'**
  String get strengthUchcha;

  /// No description provided for @strengthUchchaRasmi.
  ///
  /// In en, this message translates to:
  /// **'Uchcha rasmi'**
  String get strengthUchchaRasmi;

  /// No description provided for @strengthUnfilled.
  ///
  /// In en, this message translates to:
  /// **'unfilled (tie above)'**
  String get strengthUnfilled;

  /// No description provided for @strengthUnknown.
  ///
  /// In en, this message translates to:
  /// **'?'**
  String get strengthUnknown;

  /// No description provided for @strengthUpagraha.
  ///
  /// In en, this message translates to:
  /// **'Upagraha'**
  String get strengthUpagraha;

  /// No description provided for @strengthUpagrahas.
  ///
  /// In en, this message translates to:
  /// **'Upagrahas'**
  String get strengthUpagrahas;

  /// No description provided for @strengthUpapada.
  ///
  /// In en, this message translates to:
  /// **'Upapada'**
  String get strengthUpapada;

  /// No description provided for @strengthUpapadaA12.
  ///
  /// In en, this message translates to:
  /// **'12th pada'**
  String get strengthUpapadaA12;

  /// No description provided for @strengthUpapadaOddEven.
  ///
  /// In en, this message translates to:
  /// **'Odd/even lagna'**
  String get strengthUpapadaOddEven;

  /// No description provided for @strengthVargaKeys.
  ///
  /// In en, this message translates to:
  /// **'Type a varga number, or use Left/Right arrow, to switch.'**
  String get strengthVargaKeys;

  /// No description provided for @strengthVerdict.
  ///
  /// In en, this message translates to:
  /// **'Verdict'**
  String get strengthVerdict;

  /// No description provided for @strengthVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get strengthVerse;

  /// No description provided for @strengthVimshopaka.
  ///
  /// In en, this message translates to:
  /// **'Vimshopaka'**
  String get strengthVimshopaka;

  /// No description provided for @strengthVimshopakaNote.
  ///
  /// In en, this message translates to:
  /// **'Vimshopaka bala out of 20.'**
  String get strengthVimshopakaNote;

  /// No description provided for @strengthVmdh.
  ///
  /// In en, this message translates to:
  /// **'Varsha-masa-dina-hora'**
  String get strengthVmdh;

  /// No description provided for @strengthWarNotApplied.
  ///
  /// In en, this message translates to:
  /// **'Planetary war: not applied.'**
  String get strengthWarNotApplied;

  /// No description provided for @strengthWeak.
  ///
  /// In en, this message translates to:
  /// **'weak'**
  String get strengthWeak;

  /// No description provided for @strengthYears.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get strengthYears;

  /// No description provided for @strengthYogaPinda.
  ///
  /// In en, this message translates to:
  /// **'Yoga pinda'**
  String get strengthYogaPinda;

  /// No description provided for @timeAbhijit.
  ///
  /// In en, this message translates to:
  /// **'Abhijit'**
  String get timeAbhijit;

  /// No description provided for @timeAdhika.
  ///
  /// In en, this message translates to:
  /// **'adhika'**
  String get timeAdhika;

  /// No description provided for @timeAmanta.
  ///
  /// In en, this message translates to:
  /// **'Amanta'**
  String get timeAmanta;

  /// No description provided for @timeAshtamaShani.
  ///
  /// In en, this message translates to:
  /// **'Ashtama Shani (8th)'**
  String get timeAshtamaShani;

  /// No description provided for @timeAt.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get timeAt;

  /// No description provided for @timeAvTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get timeAvTable;

  /// No description provided for @timeBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get timeBalance;

  /// No description provided for @timeBalanceAtBirth.
  ///
  /// In en, this message translates to:
  /// **'Balance at birth'**
  String get timeBalanceAtBirth;

  /// No description provided for @timeBalanceValue.
  ///
  /// In en, this message translates to:
  /// **'{lord} {years} ({method})'**
  String timeBalanceValue(String lord, String years, String method);

  /// No description provided for @timeBav.
  ///
  /// In en, this message translates to:
  /// **'BAV'**
  String get timeBav;

  /// No description provided for @timeBrihatJataka.
  ///
  /// In en, this message translates to:
  /// **'Brihat Jataka'**
  String get timeBrihatJataka;

  /// No description provided for @timeByLongitude.
  ///
  /// In en, this message translates to:
  /// **'by longitude'**
  String get timeByLongitude;

  /// No description provided for @timeByTime.
  ///
  /// In en, this message translates to:
  /// **'by time'**
  String get timeByTime;

  /// No description provided for @timeChakraDetail.
  ///
  /// In en, this message translates to:
  /// **'Born in the {segment} part'**
  String timeChakraDetail(String segment);

  /// No description provided for @timeCharaDetail.
  ///
  /// In en, this message translates to:
  /// **'Two cycles from birth; count rule: minus one'**
  String get timeCharaDetail;

  /// No description provided for @timeCollapsed.
  ///
  /// In en, this message translates to:
  /// **'collapsed'**
  String get timeCollapsed;

  /// No description provided for @timeDashaTitle.
  ///
  /// In en, this message translates to:
  /// **'{system} dasha'**
  String timeDashaTitle(String system);

  /// No description provided for @timeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get timeDay;

  /// No description provided for @timeDayNote.
  ///
  /// In en, this message translates to:
  /// **'The Hindu day runs from sunrise to the next sunrise.'**
  String get timeDayNote;

  /// No description provided for @timeDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{n} d'**
  String timeDaysShort(String n);

  /// No description provided for @timeEighths.
  ///
  /// In en, this message translates to:
  /// **'Eighths of day and night'**
  String get timeEighths;

  /// No description provided for @timeEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get timeEnd;

  /// No description provided for @timeEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get timeEnds;

  /// No description provided for @timeEnters.
  ///
  /// In en, this message translates to:
  /// **'Enters'**
  String get timeEnters;

  /// No description provided for @timeEntersAt.
  ///
  /// In en, this message translates to:
  /// **'{body} enters {sign} {at}'**
  String timeEntersAt(String body, String sign, String at);

  /// No description provided for @timeExpanded.
  ///
  /// In en, this message translates to:
  /// **'expanded'**
  String get timeExpanded;

  /// No description provided for @timeFavourable.
  ///
  /// In en, this message translates to:
  /// **'Favourable'**
  String get timeFavourable;

  /// No description provided for @timeFromLagna.
  ///
  /// In en, this message translates to:
  /// **'From lagna'**
  String get timeFromLagna;

  /// No description provided for @timeFromMoon.
  ///
  /// In en, this message translates to:
  /// **'From Moon'**
  String get timeFromMoon;

  /// No description provided for @timeFromTo.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String timeFromTo(String start, String end);

  /// No description provided for @timeGochara.
  ///
  /// In en, this message translates to:
  /// **'Gochara'**
  String get timeGochara;

  /// No description provided for @timeGulikaKalam.
  ///
  /// In en, this message translates to:
  /// **'Gulika kalam'**
  String get timeGulikaKalam;

  /// No description provided for @timeKalaDetail.
  ///
  /// In en, this message translates to:
  /// **'Born in the {segment} part, {ghatis} ghatis in; unit {unit} years'**
  String timeKalaDetail(String segment, String ghatis, String unit);

  /// No description provided for @timeKalachakraDetail.
  ///
  /// In en, this message translates to:
  /// **'{group} group, pada {pada}, full span {years} years'**
  String timeKalachakraDetail(String group, String pada, String years);

  /// No description provided for @timeKalas.
  ///
  /// In en, this message translates to:
  /// **'Inauspicious periods'**
  String get timeKalas;

  /// No description provided for @timeKantakaShani.
  ///
  /// In en, this message translates to:
  /// **'Kantaka Shani (4th, 7th, 10th)'**
  String get timeKantakaShani;

  /// No description provided for @timeLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get timeLength;

  /// No description provided for @timeLimb.
  ///
  /// In en, this message translates to:
  /// **'Limb'**
  String get timeLimb;

  /// No description provided for @timeLimbs.
  ///
  /// In en, this message translates to:
  /// **'Five limbs'**
  String get timeLimbs;

  /// No description provided for @timeLord.
  ///
  /// In en, this message translates to:
  /// **'Lord'**
  String get timeLord;

  /// No description provided for @timeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get timeMonth;

  /// No description provided for @timeNatalTransit.
  ///
  /// In en, this message translates to:
  /// **'Natal + transit'**
  String get timeNatalTransit;

  /// No description provided for @timeNextBegins.
  ///
  /// In en, this message translates to:
  /// **'Next begins'**
  String get timeNextBegins;

  /// No description provided for @timeNextSignChanges.
  ///
  /// In en, this message translates to:
  /// **'Next sign changes'**
  String get timeNextSignChanges;

  /// No description provided for @timeNextSunrise.
  ///
  /// In en, this message translates to:
  /// **'Next sunrise'**
  String get timeNextSunrise;

  /// No description provided for @timeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get timeNight;

  /// No description provided for @timeNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get timeNo;

  /// No description provided for @timeNowMark.
  ///
  /// In en, this message translates to:
  /// **'▲ now'**
  String get timeNowMark;

  /// No description provided for @timeObstructed.
  ///
  /// In en, this message translates to:
  /// **'Favourable, blocked by vedha'**
  String get timeObstructed;

  /// No description provided for @timeOutsideCycle.
  ///
  /// In en, this message translates to:
  /// **'outside this cycle'**
  String get timeOutsideCycle;

  /// No description provided for @timePeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get timePeriod;

  /// No description provided for @timePhaladeepika.
  ///
  /// In en, this message translates to:
  /// **'Phaladeepika'**
  String get timePhaladeepika;

  /// No description provided for @timePurnimanta.
  ///
  /// In en, this message translates to:
  /// **'Purnimanta'**
  String get timePurnimanta;

  /// No description provided for @timeRahuKalam.
  ///
  /// In en, this message translates to:
  /// **'Rahu kalam'**
  String get timeRahuKalam;

  /// No description provided for @timeRelieved.
  ///
  /// In en, this message translates to:
  /// **'Unfavourable, eased by vedha'**
  String get timeRelieved;

  /// No description provided for @timeRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get timeRunning;

  /// No description provided for @timeRunningNow.
  ///
  /// In en, this message translates to:
  /// **'running now'**
  String get timeRunningNow;

  /// No description provided for @timeSadeSati.
  ///
  /// In en, this message translates to:
  /// **'Sade Sati'**
  String get timeSadeSati;

  /// No description provided for @timeSadeSati1.
  ///
  /// In en, this message translates to:
  /// **'yes, 1st phase (12th from Moon)'**
  String get timeSadeSati1;

  /// No description provided for @timeSadeSati2.
  ///
  /// In en, this message translates to:
  /// **'yes, 2nd phase (over the Moon)'**
  String get timeSadeSati2;

  /// No description provided for @timeSadeSati3.
  ///
  /// In en, this message translates to:
  /// **'yes, 3rd phase (2nd from Moon)'**
  String get timeSadeSati3;

  /// No description provided for @timeSadeSatiNo.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get timeSadeSatiNo;

  /// No description provided for @timeSamvatsara.
  ///
  /// In en, this message translates to:
  /// **'Samvatsara'**
  String get timeSamvatsara;

  /// No description provided for @timeSamvatsaraValue.
  ///
  /// In en, this message translates to:
  /// **'{name}, Saka {saka} expired'**
  String timeSamvatsaraValue(String name, String saka);

  /// No description provided for @timeSaturnConvention.
  ///
  /// In en, this message translates to:
  /// **'The names and groupings are popular; the house results are classical (Phaladeepika 26).'**
  String get timeSaturnConvention;

  /// No description provided for @timeSaturnFromMoon.
  ///
  /// In en, this message translates to:
  /// **'Saturn from the Moon'**
  String get timeSaturnFromMoon;

  /// No description provided for @timeSav.
  ///
  /// In en, this message translates to:
  /// **'SAV'**
  String get timeSav;

  /// No description provided for @timeSegKhanda.
  ///
  /// In en, this message translates to:
  /// **'khanda'**
  String get timeSegKhanda;

  /// No description provided for @timeSegMugdha.
  ///
  /// In en, this message translates to:
  /// **'mugdha'**
  String get timeSegMugdha;

  /// No description provided for @timeSegPurna.
  ///
  /// In en, this message translates to:
  /// **'purna'**
  String get timeSegPurna;

  /// No description provided for @timeSegSudha.
  ///
  /// In en, this message translates to:
  /// **'sudha'**
  String get timeSegSudha;

  /// No description provided for @timeSetToEnd.
  ///
  /// In en, this message translates to:
  /// **'Set time to end'**
  String get timeSetToEnd;

  /// No description provided for @timeSetToStart.
  ///
  /// In en, this message translates to:
  /// **'Set time to start'**
  String get timeSetToStart;

  /// No description provided for @timeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timeStart;

  /// No description provided for @timeStartRule.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timeStartRule;

  /// No description provided for @timeSunriseAstronomical.
  ///
  /// In en, this message translates to:
  /// **'Astronomical (upper limb)'**
  String get timeSunriseAstronomical;

  /// No description provided for @timeSunriseCrc.
  ///
  /// In en, this message translates to:
  /// **'Calendar Reform Committee (disc centre, refraction)'**
  String get timeSunriseCrc;

  /// No description provided for @timeSunriseHindu.
  ///
  /// In en, this message translates to:
  /// **'Hindu (disc centre)'**
  String get timeSunriseHindu;

  /// No description provided for @timeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get timeSystem;

  /// No description provided for @timeTithi.
  ///
  /// In en, this message translates to:
  /// **'Tithi'**
  String get timeTithi;

  /// No description provided for @timeUnfavourable.
  ///
  /// In en, this message translates to:
  /// **'Unfavourable'**
  String get timeUnfavourable;

  /// No description provided for @timeUntil.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get timeUntil;

  /// No description provided for @timeVara.
  ///
  /// In en, this message translates to:
  /// **'Vara'**
  String get timeVara;

  /// No description provided for @timeVaraValue.
  ///
  /// In en, this message translates to:
  /// **'{vara} (lord {lord})'**
  String timeVaraValue(String vara, String lord);

  /// No description provided for @timeVedha.
  ///
  /// In en, this message translates to:
  /// **'Vedha'**
  String get timeVedha;

  /// No description provided for @timeVedhaBy.
  ///
  /// In en, this message translates to:
  /// **'house {house} by {by}'**
  String timeVedhaBy(int house, String by);

  /// No description provided for @timeVedhaClear.
  ///
  /// In en, this message translates to:
  /// **'house {house}, clear'**
  String timeVedhaClear(int house);

  /// No description provided for @timeVerdict.
  ///
  /// In en, this message translates to:
  /// **'Verdict'**
  String get timeVerdict;

  /// No description provided for @timeYamagandam.
  ///
  /// In en, this message translates to:
  /// **'Yamagandam'**
  String get timeYamagandam;

  /// No description provided for @timeYearDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String timeYearDays(String days);

  /// No description provided for @timeYearSaura.
  ///
  /// In en, this message translates to:
  /// **'Saura 365.2422'**
  String get timeYearSaura;

  /// No description provided for @timeYearSavana.
  ///
  /// In en, this message translates to:
  /// **'Savana 360'**
  String get timeYearSavana;

  /// No description provided for @timeYearSidereal.
  ///
  /// In en, this message translates to:
  /// **'Sidereal 365.25636'**
  String get timeYearSidereal;

  /// No description provided for @timeYearSolarReturn.
  ///
  /// In en, this message translates to:
  /// **'Solar return'**
  String get timeYearSolarReturn;

  /// No description provided for @timeYearTithi.
  ///
  /// In en, this message translates to:
  /// **'Tithi year'**
  String get timeYearTithi;

  /// No description provided for @timeYes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get timeYes;

  /// No description provided for @shellAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get shellAction;

  /// No description provided for @shellAddBelow.
  ///
  /// In en, this message translates to:
  /// **'Add a pane below'**
  String get shellAddBelow;

  /// No description provided for @shellAddPane.
  ///
  /// In en, this message translates to:
  /// **'Add pane'**
  String get shellAddPane;

  /// No description provided for @shellBalance.
  ///
  /// In en, this message translates to:
  /// **'balance at birth'**
  String get shellBalance;

  /// No description provided for @shellChooseChart.
  ///
  /// In en, this message translates to:
  /// **'choose a chart'**
  String get shellChooseChart;

  /// No description provided for @shellCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get shellCompare;

  /// No description provided for @shellCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get shellCoordinates;

  /// No description provided for @shellCycleStyle.
  ///
  /// In en, this message translates to:
  /// **'Chart style: next (North, South, East)'**
  String get shellCycleStyle;

  /// No description provided for @shellDelta.
  ///
  /// In en, this message translates to:
  /// **'B − A'**
  String get shellDelta;

  /// No description provided for @shellDerivation.
  ///
  /// In en, this message translates to:
  /// **'Derived from'**
  String get shellDerivation;

  /// No description provided for @shellDifferences.
  ///
  /// In en, this message translates to:
  /// **'Positions and dasha'**
  String get shellDifferences;

  /// No description provided for @shellDifferencesOnly.
  ///
  /// In en, this message translates to:
  /// **'Differences only'**
  String get shellDifferencesOnly;

  /// No description provided for @shellDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shellDone;

  /// No description provided for @shellEditLayout.
  ///
  /// In en, this message translates to:
  /// **'Edit layout'**
  String get shellEditLayout;

  /// No description provided for @shellEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get shellEnd;

  /// No description provided for @shellExitMode.
  ///
  /// In en, this message translates to:
  /// **'Leave Present mode, layout editing or the Inspector'**
  String get shellExitMode;

  /// No description provided for @shellExitPresent.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get shellExitPresent;

  /// No description provided for @shellFixedLahiri.
  ///
  /// In en, this message translates to:
  /// **'Lahiri · mean node · whole-sign houses'**
  String get shellFixedLahiri;

  /// No description provided for @shellGradeHint.
  ///
  /// In en, this message translates to:
  /// **'Birth-time rectification grade (AA, A, B, C, DD) and its uncertainty'**
  String get shellGradeHint;

  /// No description provided for @shellHouse.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get shellHouse;

  /// No description provided for @shellHousesWholeSign.
  ///
  /// In en, this message translates to:
  /// **'whole sign'**
  String get shellHousesWholeSign;

  /// No description provided for @shellInspector.
  ///
  /// In en, this message translates to:
  /// **'Inspector'**
  String get shellInspector;

  /// No description provided for @shellInspectorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select a planet, house or dasha period to see its details and sources.'**
  String get shellInspectorEmpty;

  /// No description provided for @shellKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get shellKey;

  /// No description provided for @shellKeyFacts.
  ///
  /// In en, this message translates to:
  /// **'Key facts'**
  String get shellKeyFacts;

  /// No description provided for @shellLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get shellLevel;

  /// No description provided for @shellLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get shellLongitude;

  /// No description provided for @shellLord.
  ///
  /// In en, this message translates to:
  /// **'Lord'**
  String get shellLord;

  /// No description provided for @shellMatchWith.
  ///
  /// In en, this message translates to:
  /// **'Match with'**
  String get shellMatchWith;

  /// No description provided for @shellMinutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get shellMinutes;

  /// No description provided for @shellMoveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get shellMoveLeft;

  /// No description provided for @shellMoveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get shellMoveRight;

  /// No description provided for @shellNarrower.
  ///
  /// In en, this message translates to:
  /// **'Narrower'**
  String get shellNarrower;

  /// No description provided for @shellNextValue.
  ///
  /// In en, this message translates to:
  /// **'next value'**
  String get shellNextValue;

  /// No description provided for @shellNoRules.
  ///
  /// In en, this message translates to:
  /// **'No rule present in this chart involves it.'**
  String get shellNoRules;

  /// No description provided for @shellNodeMean.
  ///
  /// In en, this message translates to:
  /// **'mean'**
  String get shellNodeMean;

  /// No description provided for @shellNodeTrue.
  ///
  /// In en, this message translates to:
  /// **'true'**
  String get shellNodeTrue;

  /// No description provided for @shellOccupants.
  ///
  /// In en, this message translates to:
  /// **'Occupants'**
  String get shellOccupants;

  /// No description provided for @shellOptionsUsed.
  ///
  /// In en, this message translates to:
  /// **'Options used'**
  String get shellOptionsUsed;

  /// No description provided for @shellOverlay.
  ///
  /// In en, this message translates to:
  /// **'Overlay (bi-wheel)'**
  String get shellOverlay;

  /// No description provided for @shellPeriods.
  ///
  /// In en, this message translates to:
  /// **'periods'**
  String get shellPeriods;

  /// No description provided for @shellPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get shellPresent;

  /// No description provided for @shellRemovePane.
  ///
  /// In en, this message translates to:
  /// **'Remove pane'**
  String get shellRemovePane;

  /// No description provided for @shellReopenSession.
  ///
  /// In en, this message translates to:
  /// **'Reopen last session'**
  String get shellReopenSession;

  /// No description provided for @shellResetLayout.
  ///
  /// In en, this message translates to:
  /// **'Reset layout'**
  String get shellResetLayout;

  /// No description provided for @shellRulesPresent.
  ///
  /// In en, this message translates to:
  /// **'Rules present'**
  String get shellRulesPresent;

  /// No description provided for @shellRunningDasha.
  ///
  /// In en, this message translates to:
  /// **'Running dasha'**
  String get shellRunningDasha;

  /// No description provided for @shellSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get shellSource;

  /// No description provided for @shellSourceEphemeris.
  ///
  /// In en, this message translates to:
  /// **'Swiss Ephemeris (sidereal, the profile\'s ayanamsa); star and sub lords: KP table'**
  String get shellSourceEphemeris;

  /// No description provided for @shellStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get shellStart;

  /// No description provided for @shellStepLarger.
  ///
  /// In en, this message translates to:
  /// **'Larger time step'**
  String get shellStepLarger;

  /// No description provided for @shellStepSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller time step'**
  String get shellStepSmaller;

  /// No description provided for @shellTithi.
  ///
  /// In en, this message translates to:
  /// **'Tithi'**
  String get shellTithi;

  /// No description provided for @shellTransitPositions.
  ///
  /// In en, this message translates to:
  /// **'Transit positions'**
  String get shellTransitPositions;

  /// No description provided for @shellUntil.
  ///
  /// In en, this message translates to:
  /// **'to {date}'**
  String shellUntil(String date);

  /// No description provided for @shellWeekday.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get shellWeekday;

  /// No description provided for @shellWider.
  ///
  /// In en, this message translates to:
  /// **'Wider'**
  String get shellWider;

  /// No description provided for @shellYearSaura.
  ///
  /// In en, this message translates to:
  /// **'Saura 365.2422'**
  String get shellYearSaura;

  /// No description provided for @shellYearSavana.
  ///
  /// In en, this message translates to:
  /// **'Savana 360'**
  String get shellYearSavana;

  /// No description provided for @shellYearSidereal.
  ///
  /// In en, this message translates to:
  /// **'sidereal 365.25636'**
  String get shellYearSidereal;

  /// No description provided for @shellAyanamsaKpNew.
  ///
  /// In en, this message translates to:
  /// **'KP New'**
  String get shellAyanamsaKpNew;

  /// No description provided for @shellAyanamsaKpOld.
  ///
  /// In en, this message translates to:
  /// **'KP Old'**
  String get shellAyanamsaKpOld;

  /// No description provided for @shellAyanamsaLahiri.
  ///
  /// In en, this message translates to:
  /// **'Lahiri'**
  String get shellAyanamsaLahiri;

  /// No description provided for @shellAyanamsaRaman.
  ///
  /// In en, this message translates to:
  /// **'Raman'**
  String get shellAyanamsaRaman;

  /// No description provided for @shellHousesPlacidus.
  ///
  /// In en, this message translates to:
  /// **'Placidus'**
  String get shellHousesPlacidus;

  /// No description provided for @shellHousesSripati.
  ///
  /// In en, this message translates to:
  /// **'Sripati'**
  String get shellHousesSripati;

  /// No description provided for @shellKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, horary{Horary (chart for now)} transit{Transit} other{{kind}}}'**
  String shellKind(String kind);

  /// No description provided for @shellProfileKp.
  ///
  /// In en, this message translates to:
  /// **'KP'**
  String get shellProfileKp;

  /// No description provided for @shellProfileParashari.
  ///
  /// In en, this message translates to:
  /// **'Parashari-Lahiri'**
  String get shellProfileParashari;

  /// No description provided for @shellSunriseAstronomical.
  ///
  /// In en, this message translates to:
  /// **'astronomical'**
  String get shellSunriseAstronomical;

  /// No description provided for @shellSunriseCrc.
  ///
  /// In en, this message translates to:
  /// **'CRC'**
  String get shellSunriseCrc;

  /// No description provided for @shellSunriseHindu.
  ///
  /// In en, this message translates to:
  /// **'Hindu (disc centre)'**
  String get shellSunriseHindu;

  /// No description provided for @shellZoneRule.
  ///
  /// In en, this message translates to:
  /// **'{rule, select, iana{time zone database} lmt{local mean time of the place} manual{entered by hand} other{historical local rule}}'**
  String shellZoneRule(String rule);

  /// No description provided for @uiDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get uiDetails;

  /// No description provided for @uiErrorCompute.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t compute this for the chart.'**
  String get uiErrorCompute;

  /// No description provided for @uiSpan.
  ///
  /// In en, this message translates to:
  /// **'{y} y {m} m {d} d'**
  String uiSpan(int y, int m, int d);

  /// No description provided for @shellTzFold.
  ///
  /// In en, this message translates to:
  /// **'{when} occurs twice on the clock here (clocks were set back): choose a reading below.'**
  String shellTzFold(String when);

  /// No description provided for @shellTzGap.
  ///
  /// In en, this message translates to:
  /// **'{when} never showed on the clock here (clocks were set forward): choose a reading below.'**
  String shellTzGap(String when);

  /// No description provided for @shellTzLmt.
  ///
  /// In en, this message translates to:
  /// **'Before standard time here: the place\'s local mean time is used; the other reading is the zone city\'s mean time.'**
  String get shellTzLmt;

  /// No description provided for @shellTzNearChange.
  ///
  /// In en, this message translates to:
  /// **'Within 3 hours of a clock change whose exact hour is not well recorded: check the other readings.'**
  String get shellTzNearChange;

  /// No description provided for @shellPlanetColours.
  ///
  /// In en, this message translates to:
  /// **'Planet colours'**
  String get shellPlanetColours;

  /// No description provided for @frameBirthData.
  ///
  /// In en, this message translates to:
  /// **'Birth data'**
  String get frameBirthData;

  /// No description provided for @frameRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get frameRecent;

  /// No description provided for @frameSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get frameSearch;

  /// No description provided for @frameNewLive.
  ///
  /// In en, this message translates to:
  /// **'New chart · live preview'**
  String get frameNewLive;

  /// No description provided for @frameEditLive.
  ///
  /// In en, this message translates to:
  /// **'Edit birth data · live'**
  String get frameEditLive;

  /// No description provided for @framePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview · not saved'**
  String get framePreview;

  /// No description provided for @frameSaveOpen.
  ///
  /// In en, this message translates to:
  /// **'Save & open'**
  String get frameSaveOpen;

  /// No description provided for @frameQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick'**
  String get frameQuick;

  /// No description provided for @frameQuickHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. name, date, time, place, then Enter'**
  String get frameQuickHint;

  /// No description provided for @frameEg.
  ///
  /// In en, this message translates to:
  /// **'e.g. {value}'**
  String frameEg(String value);

  /// No description provided for @frameMore.
  ///
  /// In en, this message translates to:
  /// **'More: accuracy, profile, folder, notes'**
  String get frameMore;

  /// No description provided for @frameNowAt.
  ///
  /// In en, this message translates to:
  /// **'Now · {place}'**
  String frameNowAt(String place);

  /// No description provided for @frameUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get frameUntitled;

  /// No description provided for @frameChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes: {list}'**
  String frameChanges(String list);

  /// No description provided for @frameNoChanges.
  ///
  /// In en, this message translates to:
  /// **'No change to lagna, Moon or dasha'**
  String get frameNoChanges;

  /// No description provided for @frameChangedHere.
  ///
  /// In en, this message translates to:
  /// **'changed for this chart'**
  String get frameChangedHere;

  /// No description provided for @frameSetFor.
  ///
  /// In en, this message translates to:
  /// **'{setting}: {value}, for this chart'**
  String frameSetFor(String setting, String value);

  /// No description provided for @frameUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get frameUndo;

  /// No description provided for @frameSameAsLast.
  ///
  /// In en, this message translates to:
  /// **'Same as last: {place}'**
  String frameSameAsLast(String place);

  /// No description provided for @frameHomePlace.
  ///
  /// In en, this message translates to:
  /// **'Home place'**
  String get frameHomePlace;

  /// No description provided for @frameHomeHelp.
  ///
  /// In en, this message translates to:
  /// **'The app opens on the chart for now at this place. Change it any time from ⚙.'**
  String get frameHomeHelp;

  /// No description provided for @frameSetHome.
  ///
  /// In en, this message translates to:
  /// **'Set home place…'**
  String get frameSetHome;

  /// No description provided for @frameHomeNotSet.
  ///
  /// In en, this message translates to:
  /// **'home place not set'**
  String get frameHomeNotSet;

  /// No description provided for @frameDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display and language'**
  String get frameDisplay;

  /// No description provided for @frameLayoutButton.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get frameLayoutButton;

  /// No description provided for @frameStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get frameStyle;

  /// No description provided for @frameTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get frameTime;

  /// No description provided for @frameYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get frameYear;

  /// No description provided for @shellAvakhada.
  ///
  /// In en, this message translates to:
  /// **'Avakhada'**
  String get shellAvakhada;

  /// No description provided for @shellBirth.
  ///
  /// In en, this message translates to:
  /// **'Birth'**
  String get shellBirth;

  /// No description provided for @shellColC.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get shellColC;

  /// No description provided for @shellColH.
  ///
  /// In en, this message translates to:
  /// **'H'**
  String get shellColH;

  /// No description provided for @shellColNl.
  ///
  /// In en, this message translates to:
  /// **'NL'**
  String get shellColNl;

  /// No description provided for @shellColPa.
  ///
  /// In en, this message translates to:
  /// **'Pa'**
  String get shellColPa;

  /// No description provided for @shellColPl.
  ///
  /// In en, this message translates to:
  /// **'Pl'**
  String get shellColPl;

  /// No description provided for @shellColR.
  ///
  /// In en, this message translates to:
  /// **'R'**
  String get shellColR;

  /// No description provided for @shellColSl.
  ///
  /// In en, this message translates to:
  /// **'SL'**
  String get shellColSl;

  /// No description provided for @shellDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}} left in {lord} {level}'**
  String shellDaysLeft(int n, String lord, String level);

  /// No description provided for @shellFewerLevels.
  ///
  /// In en, this message translates to:
  /// **'Fewer levels'**
  String get shellFewerLevels;

  /// No description provided for @shellGana.
  ///
  /// In en, this message translates to:
  /// **'Gana'**
  String get shellGana;

  /// No description provided for @shellJumpToNow.
  ///
  /// In en, this message translates to:
  /// **'Jump to now'**
  String get shellJumpToNow;

  /// No description provided for @shellMoreLevels.
  ///
  /// In en, this message translates to:
  /// **'More levels'**
  String get shellMoreLevels;

  /// No description provided for @shellNadi.
  ///
  /// In en, this message translates to:
  /// **'Nadi'**
  String get shellNadi;

  /// No description provided for @shellNakshatraLord.
  ///
  /// In en, this message translates to:
  /// **'Nak. lord'**
  String get shellNakshatraLord;

  /// No description provided for @shellNameSyllable.
  ///
  /// In en, this message translates to:
  /// **'Name letter'**
  String get shellNameSyllable;

  /// No description provided for @shellPaya.
  ///
  /// In en, this message translates to:
  /// **'Paya'**
  String get shellPaya;

  /// No description provided for @shellPeriodsIn.
  ///
  /// In en, this message translates to:
  /// **'{sub} in {lord} {level}'**
  String shellPeriodsIn(String sub, String lord, String level);

  /// No description provided for @shellPlanets.
  ///
  /// In en, this message translates to:
  /// **'Planets'**
  String get shellPlanets;

  /// No description provided for @shellRasiLord.
  ///
  /// In en, this message translates to:
  /// **'Rasi lord'**
  String get shellRasiLord;

  /// No description provided for @shellTatva.
  ///
  /// In en, this message translates to:
  /// **'Tatva'**
  String get shellTatva;

  /// No description provided for @shellVarna.
  ///
  /// In en, this message translates to:
  /// **'Varna'**
  String get shellVarna;

  /// No description provided for @shellVashya.
  ///
  /// In en, this message translates to:
  /// **'Vashya'**
  String get shellVashya;

  /// No description provided for @shellYoni.
  ///
  /// In en, this message translates to:
  /// **'Yoni'**
  String get shellYoni;

  /// No description provided for @shellYunja.
  ///
  /// In en, this message translates to:
  /// **'Yunja'**
  String get shellYunja;

  /// No description provided for @uiChangePanel.
  ///
  /// In en, this message translates to:
  /// **'change panel'**
  String get uiChangePanel;

  /// No description provided for @uiFindPanel.
  ///
  /// In en, this message translates to:
  /// **'Find a panel: D9, नवांश, dasha…'**
  String get uiFindPanel;

  /// No description provided for @uiNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get uiNext;

  /// No description provided for @uiPanelMenu.
  ///
  /// In en, this message translates to:
  /// **'Panel menu'**
  String get uiPanelMenu;

  /// No description provided for @uiPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get uiPrevious;

  /// No description provided for @matchPickPartner.
  ///
  /// In en, this message translates to:
  /// **'Pick the partner\'s chart, or make a new one, to see the Ashtakoota score out of 36, the doshas and Manglik.'**
  String get matchPickPartner;

  /// No description provided for @shellToggleRail.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the sidebar'**
  String get shellToggleRail;

  /// No description provided for @shellKpFixed.
  ///
  /// In en, this message translates to:
  /// **'KP uses Placidus houses and its own ayanamsa: KP New unless changed in the KP view\'s settings'**
  String get shellKpFixed;

  /// No description provided for @flowRepeated.
  ///
  /// In en, this message translates to:
  /// **'Repeated'**
  String get flowRepeated;

  /// No description provided for @flowRepeatedInImport.
  ///
  /// In en, this message translates to:
  /// **'Also earlier in this import (same name and birth time); unticked'**
  String get flowRepeatedInImport;

  /// No description provided for @flowSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get flowSharePdf;

  /// No description provided for @reportModel.
  ///
  /// In en, this message translates to:
  /// **'{id, select, brief{Client brief} technical{Full technical} kp{KP} match{Match} traditional{Traditional kundli} other{{id}}}'**
  String reportModel(String id);

  /// No description provided for @reportModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get reportModelLabel;

  /// No description provided for @reportPage.
  ///
  /// In en, this message translates to:
  /// **'{id, select, cover{Cover} birth{Birth particulars} charts{Lagna + Navamsa} chandra{Chandra kundli} bhava_chalit{Bhava Chalit} positions{Graha spasht} positions_lords{Positions with lords} avakhada{Avakhada chakra} panchang{Panchang at birth} vargas{Shodashvarga (16)} shadbala{Shadbala} ashtakavarga{Ashtakavarga} dasha_current{Running dasha} dasha_table{Vimshottari (2 levels)} kp{KP cusps and significators} transit{Transits today} yogas_key{Key yogas} yogas{All yogas with sources} phal{Readings (phal)} explain{Understand the kundli} match{Match (Ashtakoota)} notes{Notes} provenance{How it was computed} other{{id}}}'**
  String reportPage(String id);

  /// No description provided for @reportPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get reportPages;

  /// No description provided for @reportPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get reportPaper;

  /// No description provided for @reportPaperName.
  ///
  /// In en, this message translates to:
  /// **'{id, select, a4{A4} us_letter{Letter} a5{A5} other{{id}}}'**
  String reportPaperName(String id);

  /// No description provided for @reportTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get reportTheme;

  /// No description provided for @reportThemeName.
  ///
  /// In en, this message translates to:
  /// **'{id, select, plain{Plain} traditional{Traditional} saffron{Saffron} other{{id}}}'**
  String reportThemeName(String id);

  /// No description provided for @reportColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get reportColour;

  /// No description provided for @reportBw.
  ///
  /// In en, this message translates to:
  /// **'Black and white'**
  String get reportBw;

  /// No description provided for @reportFamily.
  ///
  /// In en, this message translates to:
  /// **'Family details'**
  String get reportFamily;

  /// No description provided for @reportFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get reportFather;

  /// No description provided for @reportMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get reportMother;

  /// No description provided for @reportGotra.
  ///
  /// In en, this message translates to:
  /// **'Gotra'**
  String get reportGotra;

  /// No description provided for @reportPartner.
  ///
  /// In en, this message translates to:
  /// **'Partner for the match page'**
  String get reportPartner;

  /// No description provided for @reportPartnerNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose the partner\'s chart to print the match page.'**
  String get reportPartnerNeeded;

  /// No description provided for @reportPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get reportPrint;

  /// No description provided for @reportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportShare;

  /// No description provided for @reportPrintOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened in the system PDF viewer; print from there.'**
  String get reportPrintOpened;

  /// No description provided for @chartLabels.
  ///
  /// In en, this message translates to:
  /// **'Chart and table labels'**
  String get chartLabels;

  /// No description provided for @chartLabelsUi.
  ///
  /// In en, this message translates to:
  /// **'As the UI'**
  String get chartLabelsUi;

  /// No description provided for @chartLabelsEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get chartLabelsEn;

  /// No description provided for @chartLabelsHi.
  ///
  /// In en, this message translates to:
  /// **'देवनागरी'**
  String get chartLabelsHi;

  /// No description provided for @matchComputing.
  ///
  /// In en, this message translates to:
  /// **'Computing the match…'**
  String get matchComputing;

  /// No description provided for @shellAspectedBy.
  ///
  /// In en, this message translates to:
  /// **'Aspected by'**
  String get shellAspectedBy;

  /// No description provided for @shellAspectsGiven.
  ///
  /// In en, this message translates to:
  /// **'Aspects houses'**
  String get shellAspectsGiven;

  /// No description provided for @shellHitAspect.
  ///
  /// In en, this message translates to:
  /// **'aspect'**
  String get shellHitAspect;

  /// No description provided for @shellHitIn.
  ///
  /// In en, this message translates to:
  /// **'in the sign'**
  String get shellHitIn;

  /// No description provided for @shellHitsIntro.
  ///
  /// In en, this message translates to:
  /// **'Mars, Jupiter, Saturn, Rahu and Ketu in {sign} or aspecting it, next 12 months'**
  String shellHitsIntro(String sign);

  /// No description provided for @shellNoHits.
  ///
  /// In en, this message translates to:
  /// **'None in the next 12 months.'**
  String get shellNoHits;

  /// No description provided for @shellTabFacts.
  ///
  /// In en, this message translates to:
  /// **'Facts'**
  String get shellTabFacts;

  /// No description provided for @shellTabHits.
  ///
  /// In en, this message translates to:
  /// **'Hits'**
  String get shellTabHits;

  /// No description provided for @shellTabStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get shellTabStrength;

  /// No description provided for @shellYearSauraShort.
  ///
  /// In en, this message translates to:
  /// **'Saura'**
  String get shellYearSauraShort;

  /// No description provided for @shellYearSavanaShort.
  ///
  /// In en, this message translates to:
  /// **'Savana'**
  String get shellYearSavanaShort;

  /// No description provided for @shellYearSiderealShort.
  ///
  /// In en, this message translates to:
  /// **'Sidereal'**
  String get shellYearSiderealShort;

  /// No description provided for @mobileSwapCharts.
  ///
  /// In en, this message translates to:
  /// **'Switch between the birth chart and its transits'**
  String get mobileSwapCharts;

  /// No description provided for @kpRpNow.
  ///
  /// In en, this message translates to:
  /// **'Ruling planets for now'**
  String get kpRpNow;

  /// No description provided for @kpTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Chart, significators and ruling planets'**
  String get kpTabOverview;

  /// No description provided for @strengthLordCells.
  ///
  /// In en, this message translates to:
  /// **'Brihat Parashara Hora Shastra gives this varga as lords, not signs: one cell per lord, holding the bodies in its part'**
  String get strengthLordCells;

  /// No description provided for @timeDashaTimeline.
  ///
  /// In en, this message translates to:
  /// **'Dasha timeline'**
  String get timeDashaTimeline;

  /// No description provided for @timeSecondSystem.
  ///
  /// In en, this message translates to:
  /// **'Second system'**
  String get timeSecondSystem;

  /// No description provided for @timeTimelineHint.
  ///
  /// In en, this message translates to:
  /// **'Click a date to move the time cursor there; the transit chart follows it.'**
  String get timeTimelineHint;

  /// No description provided for @step1s.
  ///
  /// In en, this message translates to:
  /// **'1 s'**
  String get step1s;

  /// No description provided for @step10min.
  ///
  /// In en, this message translates to:
  /// **'10 min'**
  String get step10min;

  /// No description provided for @step1w.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get step1w;

  /// No description provided for @stepLagnaNavamsa.
  ///
  /// In en, this message translates to:
  /// **'Lagna navamsa'**
  String get stepLagnaNavamsa;

  /// No description provided for @stepLagnaRashi.
  ///
  /// In en, this message translates to:
  /// **'Lagna rashi'**
  String get stepLagnaRashi;

  /// No description provided for @stepMoonNakshatra.
  ///
  /// In en, this message translates to:
  /// **'Moon nakshatra'**
  String get stepMoonNakshatra;

  /// No description provided for @stepIngress.
  ///
  /// In en, this message translates to:
  /// **'{planet} ingress'**
  String stepIngress(String planet);

  /// No description provided for @stepDasha.
  ///
  /// In en, this message translates to:
  /// **'Dasha boundary'**
  String get stepDasha;

  /// No description provided for @stepNone.
  ///
  /// In en, this message translates to:
  /// **'No such change within 3 years'**
  String get stepNone;

  /// No description provided for @timePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get timePlay;

  /// No description provided for @timePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get timePause;

  /// No description provided for @timeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get timeLive;

  /// No description provided for @timeGoToDate.
  ///
  /// In en, this message translates to:
  /// **'Go to date'**
  String get timeGoToDate;

  /// No description provided for @timeGoToDateHint.
  ///
  /// In en, this message translates to:
  /// **'DD-MM-YYYY HH:MM'**
  String get timeGoToDateHint;

  /// No description provided for @timeDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Type the date as DD-MM-YYYY HH:MM'**
  String get timeDateInvalid;

  /// No description provided for @timeGo.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get timeGo;

  /// No description provided for @timeMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving'**
  String get timeMoving;

  /// No description provided for @timeMovingBirth.
  ///
  /// In en, this message translates to:
  /// **'Birth (rectify)'**
  String get timeMovingBirth;

  /// No description provided for @timeRectify.
  ///
  /// In en, this message translates to:
  /// **'Rectify birth time'**
  String get timeRectify;

  /// No description provided for @rectifyBanner.
  ///
  /// In en, this message translates to:
  /// **'Rectifying: {time} ({delta}), not saved'**
  String rectifyBanner(String time, String delta);

  /// No description provided for @rectifySave.
  ///
  /// In en, this message translates to:
  /// **'Save time'**
  String get rectifySave;

  /// No description provided for @rectifyDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get rectifyDiscard;

  /// No description provided for @rectifyHints.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get rectifyHints;

  /// No description provided for @rectifyHintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rectification hints'**
  String get rectifyHintsTitle;

  /// No description provided for @rectifyHintsNote.
  ///
  /// In en, this message translates to:
  /// **'When lagna, navamsa lagna, Moon pada and antardasha change near the birth time. Step to one, then check the chart; the birth time is kept only when you press Save time.'**
  String get rectifyHintsNote;

  /// No description provided for @rectifyWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get rectifyWindow;

  /// No description provided for @rectifyWindowValue.
  ///
  /// In en, this message translates to:
  /// **'±{n} min'**
  String rectifyWindowValue(String n);

  /// No description provided for @rectifyNone.
  ///
  /// In en, this message translates to:
  /// **'No change within ±{n} min'**
  String rectifyNone(String n);

  /// No description provided for @rectifyStepTo.
  ///
  /// In en, this message translates to:
  /// **'Step to it'**
  String get rectifyStepTo;

  /// No description provided for @rectifyKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, lagna_sign{Lagna} d9_lagna{Navamsa lagna} moon_pada{Moon pada} antardasha{Antardasha} other{{kind}}}'**
  String rectifyKind(String kind);

  /// No description provided for @rectifyFactor.
  ///
  /// In en, this message translates to:
  /// **'Factor'**
  String get rectifyFactor;

  /// No description provided for @rectifyChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get rectifyChange;

  /// No description provided for @rectifyAt.
  ///
  /// In en, this message translates to:
  /// **'At'**
  String get rectifyAt;

  /// No description provided for @timeHoras.
  ///
  /// In en, this message translates to:
  /// **'Horas'**
  String get timeHoras;

  /// No description provided for @timeHoraLord.
  ///
  /// In en, this message translates to:
  /// **'Lord'**
  String get timeHoraLord;

  /// No description provided for @timeMoonrise.
  ///
  /// In en, this message translates to:
  /// **'Moonrise'**
  String get timeMoonrise;

  /// No description provided for @timeMoonset.
  ///
  /// In en, this message translates to:
  /// **'Moonset'**
  String get timeMoonset;

  /// No description provided for @timeNoneThatDay.
  ///
  /// In en, this message translates to:
  /// **'none this day'**
  String get timeNoneThatDay;

  /// No description provided for @timeTaraBala.
  ///
  /// In en, this message translates to:
  /// **'Tara bala'**
  String get timeTaraBala;

  /// No description provided for @timeChandraBala.
  ///
  /// In en, this message translates to:
  /// **'Chandra bala'**
  String get timeChandraBala;

  /// No description provided for @timeTaraName.
  ///
  /// In en, this message translates to:
  /// **'{name, select, janma{Janma} sampat{Sampat} vipat{Vipat} kshema{Kshema} pratyari{Pratyari} sadhaka{Sadhaka} vadha{Vadha} maitra{Maitra} atimaitra{Atimaitra} other{{name}}}'**
  String timeTaraName(String name);

  /// No description provided for @timeBalaVerdict.
  ///
  /// In en, this message translates to:
  /// **'{v, select, good{good} bad{bad} mixed{mixed} other{{v}}}'**
  String timeBalaVerdict(String v);

  /// No description provided for @timeTaraValue.
  ///
  /// In en, this message translates to:
  /// **'{name} ({n} of 9, round {round}): {verdict}'**
  String timeTaraValue(String name, String n, String round, String verdict);

  /// No description provided for @timeChandraValue.
  ///
  /// In en, this message translates to:
  /// **'house {house} from the natal Moon: {verdict}'**
  String timeChandraValue(String house, String verdict);

  /// No description provided for @timeBalaNote.
  ///
  /// In en, this message translates to:
  /// **'Tara and chandra bala at the time cursor, counted from the natal Moon on Lahiri (Muhurta Chintamani 4.1, 4.11-12; vedha not applied).'**
  String get timeBalaNote;

  /// No description provided for @kpStrong.
  ///
  /// In en, this message translates to:
  /// **'strong'**
  String get kpStrong;

  /// No description provided for @kpStrongLegend.
  ///
  /// In en, this message translates to:
  /// **'Bold with ● = strong: no planet in its star. – = none at this level.'**
  String get kpStrongLegend;

  /// No description provided for @kpByHouse.
  ///
  /// In en, this message translates to:
  /// **'By house'**
  String get kpByHouse;

  /// No description provided for @kpByPlanet.
  ///
  /// In en, this message translates to:
  /// **'By planet'**
  String get kpByPlanet;

  /// No description provided for @kpKsk.
  ///
  /// In en, this message translates to:
  /// **'KSK'**
  String get kpKsk;

  /// Planet table header: nakshatra (star) lord
  ///
  /// In en, this message translates to:
  /// **'NL'**
  String get uxAColNl;

  /// Planet table header: sub lord (KP)
  ///
  /// In en, this message translates to:
  /// **'SL'**
  String get uxAColSl;

  /// No description provided for @uxBAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{n} d ago'**
  String uxBAgoDays(int n);

  /// No description provided for @uxBAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String uxBAgoHours(int n);

  /// No description provided for @uxBAgoMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String uxBAgoMinutes(int n);

  /// No description provided for @uxBChartForNow.
  ///
  /// In en, this message translates to:
  /// **'Chart for now'**
  String get uxBChartForNow;

  /// No description provided for @uxBWholeSignViews.
  ///
  /// In en, this message translates to:
  /// **'Vargas, strength, ashtakavarga, Jaimini and yogas count houses by whole sign: their methods are defined on signs'**
  String get uxBWholeSignViews;

  /// No description provided for @uxBGroupCharts.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get uxBGroupCharts;

  /// No description provided for @uxBGroupTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get uxBGroupTime;

  /// No description provided for @uxBGroupViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get uxBGroupViews;

  /// No description provided for @uxBJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get uxBJustNow;

  /// No description provided for @uxBLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get uxBLastUsed;

  /// No description provided for @uxBMoreColumns.
  ///
  /// In en, this message translates to:
  /// **'Lagna, Moon and dasha columns'**
  String get uxBMoreColumns;

  /// No description provided for @uxBStepMoves.
  ///
  /// In en, this message translates to:
  /// **'Step moves'**
  String get uxBStepMoves;

  /// No description provided for @uxBTransitTime.
  ///
  /// In en, this message translates to:
  /// **'Transit time'**
  String get uxBTransitTime;

  /// No description provided for @uxCWholeSignHouses.
  ///
  /// In en, this message translates to:
  /// **'Houses by whole sign (these methods count signs)'**
  String get uxCWholeSignHouses;

  /// No description provided for @shellChalitCaption.
  ///
  /// In en, this message translates to:
  /// **'Planets by Sripati bhava, between its sandhis (Raman, Manual ch. X)'**
  String get shellChalitCaption;

  /// No description provided for @uxCMatchGood.
  ///
  /// In en, this message translates to:
  /// **'Favourable · {score} of 36 (above 18)'**
  String uxCMatchGood(String score);

  /// No description provided for @uxCMatchBad.
  ///
  /// In en, this message translates to:
  /// **'Not favourable · {score} of 36, needs more than 18'**
  String uxCMatchBad(String score);

  /// No description provided for @uxCFaultStands.
  ///
  /// In en, this message translates to:
  /// **'fault stands, not cancelled'**
  String get uxCFaultStands;

  /// No description provided for @uxCArudhas.
  ///
  /// In en, this message translates to:
  /// **'Arudhas'**
  String get uxCArudhas;

  /// No description provided for @uxCKarakas.
  ///
  /// In en, this message translates to:
  /// **'Karakas'**
  String get uxCKarakas;

  /// No description provided for @uxCYearSaura.
  ///
  /// In en, this message translates to:
  /// **'Saura (solar)'**
  String get uxCYearSaura;

  /// No description provided for @uxCDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{d} d {h} h'**
  String uxCDaysHours(int d, int h);

  /// No description provided for @uxCFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get uxCFilters;

  /// No description provided for @uxCList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get uxCList;

  /// No description provided for @uxDAllPeriods.
  ///
  /// In en, this message translates to:
  /// **'All periods'**
  String get uxDAllPeriods;

  /// No description provided for @uxEPageGroup.
  ///
  /// In en, this message translates to:
  /// **'{group, select, report{In this report} basics{Basics} charts{Charts} timing{Timing} detailed{Detailed} other{{group}}}'**
  String uxEPageGroup(String group);

  /// No description provided for @uxEFitWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit width'**
  String get uxEFitWidth;

  /// No description provided for @uxEFitPage.
  ///
  /// In en, this message translates to:
  /// **'Fit page'**
  String get uxEFitPage;

  /// No description provided for @dataAutoCopies.
  ///
  /// In en, this message translates to:
  /// **'Automatic copies'**
  String get dataAutoCopies;

  /// No description provided for @dataAutoCopiesHelp.
  ///
  /// In en, this message translates to:
  /// **'A copy of the chart database is made each day the app is opened; the last 5 are kept on this device.'**
  String get dataAutoCopiesHelp;

  /// No description provided for @dataBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up chart database'**
  String get dataBackup;

  /// No description provided for @dataBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not write the backup'**
  String get dataBackupFailed;

  /// No description provided for @dataBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'One file with every chart, tag and setting. Keep it somewhere other than this device.'**
  String get dataBackupHelp;

  /// No description provided for @dataBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get dataBackupSaved;

  /// No description provided for @dataBackupTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of the app; update the app to restore it.'**
  String get dataBackupTooNew;

  /// No description provided for @dataChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file…'**
  String get dataChooseFile;

  /// No description provided for @dataCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get dataCopied;

  /// No description provided for @dataCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get dataCopy;

  /// No description provided for @dataCopyBefore.
  ///
  /// In en, this message translates to:
  /// **'Before restore, {date}'**
  String dataCopyBefore(String date);

  /// No description provided for @dataCopyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily copy, {date}'**
  String dataCopyDaily(String date);

  /// No description provided for @dataCopyDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get dataCopyDetails;

  /// No description provided for @dataErrorLog.
  ///
  /// In en, this message translates to:
  /// **'Error log'**
  String get dataErrorLog;

  /// No description provided for @dataErrorLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No errors recorded.'**
  String get dataErrorLogEmpty;

  /// No description provided for @dataErrorLogHelp.
  ///
  /// In en, this message translates to:
  /// **'Errors are written to a file on this device only; nothing is sent. Share it when reporting a problem.'**
  String get dataErrorLogHelp;

  /// No description provided for @dataExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export to CSV'**
  String get dataExportCsv;

  /// No description provided for @dataMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get dataMerge;

  /// No description provided for @dataMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged: {n} charts added or updated'**
  String dataMerged(int n);

  /// No description provided for @dataNotBackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a readable chart database backup.'**
  String get dataNotBackup;

  /// No description provided for @dataReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get dataReplace;

  /// No description provided for @dataRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup…'**
  String get dataRestore;

  /// No description provided for @dataRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore'**
  String get dataRestoreFailed;

  /// No description provided for @dataRestoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Replace: the chart database becomes the backup. Merge: charts not here are added; where both have a chart, the newer copy is kept. Either way a copy of the current database is saved first.'**
  String get dataRestoreHelp;

  /// No description provided for @dataRestoreSummary.
  ///
  /// In en, this message translates to:
  /// **'{n} charts, last changed {date}'**
  String dataRestoreSummary(int n, String date);

  /// No description provided for @dataRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get dataRestoreTitle;

  /// No description provided for @dataRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored: {n} charts'**
  String dataRestored(int n);

  /// No description provided for @dataSaveShare.
  ///
  /// In en, this message translates to:
  /// **'Save or share'**
  String get dataSaveShare;

  /// No description provided for @dataView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get dataView;

  /// No description provided for @dataYourData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get dataYourData;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get licences;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @timeYearSiderealYear.
  ///
  /// In en, this message translates to:
  /// **'Sidereal 365.256364'**
  String get timeYearSiderealYear;

  /// No description provided for @timeYearTropicalYear.
  ///
  /// In en, this message translates to:
  /// **'Tropical 365.24219'**
  String get timeYearTropicalYear;

  /// No description provided for @shellYearSiderealYear.
  ///
  /// In en, this message translates to:
  /// **'sidereal 365.256364'**
  String get shellYearSiderealYear;

  /// No description provided for @shellProfileSidereal.
  ///
  /// In en, this message translates to:
  /// **'Lahiri, sidereal year'**
  String get shellProfileSidereal;

  /// No description provided for @shellYearSiderealYearShort.
  ///
  /// In en, this message translates to:
  /// **'Sidereal (J2000)'**
  String get shellYearSiderealYearShort;

  /// No description provided for @brandAddress.
  ///
  /// In en, this message translates to:
  /// **'Address or city'**
  String get brandAddress;

  /// No description provided for @brandChooseSignature.
  ///
  /// In en, this message translates to:
  /// **'Choose signature…'**
  String get brandChooseSignature;

  /// No description provided for @brandEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get brandEmail;

  /// No description provided for @brandHindiHelp.
  ///
  /// In en, this message translates to:
  /// **'Hindi reports and the Hindi screens use these when set, else the English ones.'**
  String get brandHindiHelp;

  /// No description provided for @brandLaterInSettings.
  ///
  /// In en, this message translates to:
  /// **'Printed on your reports and shown in the app. You can change this later in Settings.'**
  String get brandLaterInSettings;

  /// No description provided for @brandMadeFor.
  ///
  /// In en, this message translates to:
  /// **'Made for {name}'**
  String brandMadeFor(String name);

  /// No description provided for @brandMonogram.
  ///
  /// In en, this message translates to:
  /// **'Monogram'**
  String get brandMonogram;

  /// No description provided for @brandMonogramDisc.
  ///
  /// In en, this message translates to:
  /// **'C · Disc'**
  String get brandMonogramDisc;

  /// No description provided for @brandMonogramHelp.
  ///
  /// In en, this message translates to:
  /// **'Drawn from your initials; used when no logo is chosen.'**
  String get brandMonogramHelp;

  /// No description provided for @brandMonogramRing.
  ///
  /// In en, this message translates to:
  /// **'A · Ring'**
  String get brandMonogramRing;

  /// No description provided for @brandMonogramSeal.
  ///
  /// In en, this message translates to:
  /// **'B · Seal'**
  String get brandMonogramSeal;

  /// No description provided for @brandName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get brandName;

  /// No description provided for @brandNameHi.
  ///
  /// In en, this message translates to:
  /// **'Name in Hindi'**
  String get brandNameHi;

  /// No description provided for @brandNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Add a name to print a letterhead.'**
  String get brandNameNeeded;

  /// No description provided for @brandNoSignature.
  ///
  /// In en, this message translates to:
  /// **'None: reports leave a line to sign on'**
  String get brandNoSignature;

  /// No description provided for @brandPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone / WhatsApp'**
  String get brandPhone;

  /// No description provided for @brandPreparedBy.
  ///
  /// In en, this message translates to:
  /// **'End reports with “Prepared by”, the date and the signature'**
  String get brandPreparedBy;

  /// No description provided for @brandPreview.
  ///
  /// In en, this message translates to:
  /// **'Letterhead preview'**
  String get brandPreview;

  /// No description provided for @brandRemoveSignature.
  ///
  /// In en, this message translates to:
  /// **'Remove signature'**
  String get brandRemoveSignature;

  /// No description provided for @brandSignature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get brandSignature;

  /// No description provided for @brandSignatureSet.
  ///
  /// In en, this message translates to:
  /// **'Signature set'**
  String get brandSignatureSet;

  /// No description provided for @brandTitle.
  ///
  /// In en, this message translates to:
  /// **'Title or qualification'**
  String get brandTitle;

  /// No description provided for @brandTitleHi.
  ///
  /// In en, this message translates to:
  /// **'Title in Hindi'**
  String get brandTitleHi;

  /// No description provided for @brandTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Jyotish Acharya'**
  String get brandTitleHint;

  /// No description provided for @brandLogoHelp.
  ///
  /// In en, this message translates to:
  /// **'The mark goes in small places (side bar, top bar, later report pages); the logo with your name goes at the top of the report\'s first page, in place of the printed name.'**
  String get brandLogoHelp;

  /// No description provided for @brandWordmark.
  ///
  /// In en, this message translates to:
  /// **'Logo with name (wide)'**
  String get brandWordmark;

  /// No description provided for @brandNoWordmark.
  ///
  /// In en, this message translates to:
  /// **'None: the mark and the name print side by side'**
  String get brandNoWordmark;

  /// No description provided for @brandWordmarkSet.
  ///
  /// In en, this message translates to:
  /// **'Logo with name set ({kb} KB)'**
  String brandWordmarkSet(int kb);

  /// No description provided for @brandChooseWordmark.
  ///
  /// In en, this message translates to:
  /// **'Choose logo with name…'**
  String get brandChooseWordmark;

  /// No description provided for @brandRemoveWordmark.
  ///
  /// In en, this message translates to:
  /// **'Remove logo with name'**
  String get brandRemoveWordmark;

  /// No description provided for @brandWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get brandWebsite;

  /// No description provided for @brandWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String brandWelcome(String name);

  /// No description provided for @brandWindowTitle.
  ///
  /// In en, this message translates to:
  /// **'Phalit — {name}'**
  String brandWindowTitle(String name);

  /// No description provided for @brandYourPractice.
  ///
  /// In en, this message translates to:
  /// **'Your practice'**
  String get brandYourPractice;

  /// No description provided for @kpTabCuspSubLords.
  ///
  /// In en, this message translates to:
  /// **'Cusp sub lords'**
  String get kpTabCuspSubLords;

  /// No description provided for @kpTabEphemeris.
  ///
  /// In en, this message translates to:
  /// **'KP ephemeris'**
  String get kpTabEphemeris;

  /// No description provided for @kpCuspSubLordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cuspal sub lords and the houses they signify'**
  String get kpCuspSubLordsTitle;

  /// No description provided for @kpSubLordSignifies.
  ///
  /// In en, this message translates to:
  /// **'Sub lord signifies'**
  String get kpSubLordSignifies;

  /// No description provided for @kpCuspTapHint.
  ///
  /// In en, this message translates to:
  /// **'Select a cusp to see its chain and sources.'**
  String get kpCuspTapHint;

  /// No description provided for @kpOccupiesOwns.
  ///
  /// In en, this message translates to:
  /// **'in house {house}; owns {owns}'**
  String kpOccupiesOwns(int house, String owns);

  /// No description provided for @kpCuspChain.
  ///
  /// In en, this message translates to:
  /// **'Cusp {n}: the sub lord\'s chain'**
  String kpCuspChain(int n);

  /// No description provided for @kpSubInStarOf.
  ///
  /// In en, this message translates to:
  /// **'{planet} is in the star of'**
  String kpSubInStarOf(String planet);

  /// No description provided for @kpThroughStarLord.
  ///
  /// In en, this message translates to:
  /// **'Through its star lord {planet}'**
  String kpThroughStarLord(String planet);

  /// No description provided for @kpItself.
  ///
  /// In en, this message translates to:
  /// **'{planet} itself'**
  String kpItself(String planet);

  /// No description provided for @kpByLevel.
  ///
  /// In en, this message translates to:
  /// **'In the house significator table'**
  String get kpByLevel;

  /// No description provided for @kpCuspSubSources.
  ///
  /// In en, this message translates to:
  /// **'KSK, Reader III: a cusp\'s sub lord decides whether the matters of that house come to pass (pp. 136, 144-145); a planet signifies the houses that its star lord and it occupy and own (pp. 144-146); significator levels (p. 182).'**
  String get kpCuspSubSources;

  /// No description provided for @kpPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get kpPreviousDay;

  /// No description provided for @kpNextDay.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get kpNextDay;

  /// No description provided for @kpDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get kpDays;

  /// No description provided for @kpOtherPlanets.
  ///
  /// In en, this message translates to:
  /// **'Other planets'**
  String get kpOtherPlanets;

  /// No description provided for @kpWithSubSub.
  ///
  /// In en, this message translates to:
  /// **'Sub-subs (lagna, Moon)'**
  String get kpWithSubSub;

  /// No description provided for @kpStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get kpStar;

  /// No description provided for @kpSub.
  ///
  /// In en, this message translates to:
  /// **'Sub'**
  String get kpSub;

  /// No description provided for @kpSubSub.
  ///
  /// In en, this message translates to:
  /// **'Sub-sub'**
  String get kpSubSub;

  /// No description provided for @kpTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get kpTime;

  /// No description provided for @kpEnters.
  ///
  /// In en, this message translates to:
  /// **'Enters'**
  String get kpEnters;

  /// No description provided for @kpEphemerisTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign, star and sub changes ({n})'**
  String kpEphemerisTitle(int n);

  /// No description provided for @kpEphemerisNote.
  ///
  /// In en, this message translates to:
  /// **'Times in {zone}, when the body enters the new division; lords are those of the division entered. Lagna for the chart\'s place. (R) = entered moving backwards.'**
  String kpEphemerisNote(String zone);

  /// No description provided for @kpNodeFromProfile.
  ///
  /// In en, this message translates to:
  /// **'The node follows the chart\'s profile'**
  String get kpNodeFromProfile;

  /// No description provided for @kpHoraryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get kpHoraryQuestion;

  /// No description provided for @kpHoraryMomentAt.
  ///
  /// In en, this message translates to:
  /// **'Moment and place: {moment}, {place}'**
  String kpHoraryMomentAt(String moment, String place);

  /// No description provided for @kpHorarySave.
  ///
  /// In en, this message translates to:
  /// **'Save question'**
  String get kpHorarySave;

  /// No description provided for @kpHorarySavedOn.
  ///
  /// In en, this message translates to:
  /// **'Saved question of {moment}'**
  String kpHorarySavedOn(String moment);

  /// No description provided for @kpHoraryNew.
  ///
  /// In en, this message translates to:
  /// **'New question'**
  String get kpHoraryNew;

  /// No description provided for @kpHoraryLog.
  ///
  /// In en, this message translates to:
  /// **'Horary questions for this chart'**
  String get kpHoraryLog;

  /// No description provided for @kpHoraryLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No horary questions saved for this chart yet.'**
  String get kpHoraryLogEmpty;

  /// No description provided for @kpHoraryNo.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get kpHoraryNo;

  /// No description provided for @kpHoraryOpen.
  ///
  /// In en, this message translates to:
  /// **'Select to open'**
  String get kpHoraryOpen;

  /// No description provided for @rulesPhal.
  ///
  /// In en, this message translates to:
  /// **'Phal'**
  String get rulesPhal;

  /// No description provided for @rulesPhalAntar.
  ///
  /// In en, this message translates to:
  /// **'{planet} antardasha in the {maha} mahadasha · {from} – {to}'**
  String rulesPhalAntar(String planet, String maha, String from, String to);

  /// No description provided for @rulesPhalDasha.
  ///
  /// In en, this message translates to:
  /// **'Running periods'**
  String get rulesPhalDasha;

  /// No description provided for @rulesPhalDraft.
  ///
  /// In en, this message translates to:
  /// **'Hindi readings are draft translations of the English, not yet reviewed by an astrologer.'**
  String get rulesPhalDraft;

  /// No description provided for @rulesPhalHouse.
  ///
  /// In en, this message translates to:
  /// **'{n, select, 1{1st house} 2{2nd house} 3{3rd house} 4{4th house} 5{5th house} 6{6th house} 7{7th house} 8{8th house} 9{9th house} 10{10th house} 11{11th house} 12{12th house} other{{n}}}'**
  String rulesPhalHouse(String n);

  /// No description provided for @rulesPhalHouseLord.
  ///
  /// In en, this message translates to:
  /// **'{house} ({sign}): its lord {planet} in the {lordHouse}'**
  String rulesPhalHouseLord(
    String house,
    String sign,
    String planet,
    String lordHouse,
  );

  /// No description provided for @rulesPhalHouses.
  ///
  /// In en, this message translates to:
  /// **'The houses and their lords'**
  String get rulesPhalHouses;

  /// No description provided for @rulesPhalIntro.
  ///
  /// In en, this message translates to:
  /// **'The client readings of the PDF report for this chart: houses by whole sign, the running dasha at the time cursor. Each reading cites its source.'**
  String get rulesPhalIntro;

  /// No description provided for @rulesPhalLagna.
  ///
  /// In en, this message translates to:
  /// **'{sign} ascendant'**
  String rulesPhalLagna(String sign);

  /// No description provided for @rulesPhalMaha.
  ///
  /// In en, this message translates to:
  /// **'{planet} mahadasha · {from} – {to}'**
  String rulesPhalMaha(String planet, String from, String to);

  /// No description provided for @rulesPhalNext.
  ///
  /// In en, this message translates to:
  /// **'Coming antardashas'**
  String get rulesPhalNext;

  /// No description provided for @rulesPhalNone.
  ///
  /// In en, this message translates to:
  /// **'No reading from the classical texts used here applies.'**
  String get rulesPhalNone;

  /// No description provided for @rulesPhalPlanetIn.
  ///
  /// In en, this message translates to:
  /// **'{planet} in the {house}, in {sign}'**
  String rulesPhalPlanetIn(String planet, String house, String sign);

  /// No description provided for @rulesPhalPlanets.
  ///
  /// In en, this message translates to:
  /// **'The planets'**
  String get rulesPhalPlanets;

  /// No description provided for @reportPhalDetail.
  ///
  /// In en, this message translates to:
  /// **'Readings detail'**
  String get reportPhalDetail;

  /// No description provided for @reportPhalSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get reportPhalSummary;

  /// No description provided for @reportPhalFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get reportPhalFull;

  /// No description provided for @rulesPhalWhy.
  ///
  /// In en, this message translates to:
  /// **'In this chart:'**
  String get rulesPhalWhy;

  /// No description provided for @rulesPhalSupports.
  ///
  /// In en, this message translates to:
  /// **'What supports'**
  String get rulesPhalSupports;

  /// No description provided for @rulesPhalWatch.
  ///
  /// In en, this message translates to:
  /// **'What to watch'**
  String get rulesPhalWatch;

  /// No description provided for @rulesPhalTiming.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get rulesPhalTiming;

  /// No description provided for @rulesPhalBoth.
  ///
  /// In en, this message translates to:
  /// **'The texts give both pictures here. Which one prevails depends on the whole chart and on the astrologer\'s judgement.'**
  String get rulesPhalBoth;

  /// No description provided for @rulesPhalNakshatraSec.
  ///
  /// In en, this message translates to:
  /// **'Janma nakshatra'**
  String get rulesPhalNakshatraSec;

  /// No description provided for @rulesPhalNakshatra.
  ///
  /// In en, this message translates to:
  /// **'Moon in {nakshatra}, pada {pada}'**
  String rulesPhalNakshatra(String nakshatra, String pada);

  /// No description provided for @rulesPhalGocharSec.
  ///
  /// In en, this message translates to:
  /// **'Current transits on {date}'**
  String rulesPhalGocharSec(String date);

  /// No description provided for @rulesPhalGochar.
  ///
  /// In en, this message translates to:
  /// **'{planet} · until {date}'**
  String rulesPhalGochar(String planet, String date);

  /// No description provided for @brandDraftNotice.
  ///
  /// In en, this message translates to:
  /// **'Print draft-translation notice on reports'**
  String get brandDraftNotice;

  /// No description provided for @brandDraftNoticeHelp.
  ///
  /// In en, this message translates to:
  /// **'Hindi readings and yoga texts are draft translations. The app always marks them; reports say so only when this is on.'**
  String get brandDraftNoticeHelp;

  /// No description provided for @timeHoraMethod.
  ///
  /// In en, this message translates to:
  /// **'Horas'**
  String get timeHoraMethod;

  /// No description provided for @timeHoraEqual.
  ///
  /// In en, this message translates to:
  /// **'Equal'**
  String get timeHoraEqual;

  /// No description provided for @timeHoraKala.
  ///
  /// In en, this message translates to:
  /// **'Kala hora (by the rising ecliptic)'**
  String get timeHoraKala;

  /// No description provided for @timeHoraEqualNote.
  ///
  /// In en, this message translates to:
  /// **'Equal horas: sunrise to sunset and sunset to the next sunrise, each divided into 12, the first hora the day lord’s. This is the almanac convention; no classical verse for it was found.'**
  String get timeHoraEqualNote;

  /// No description provided for @timeHoraKalaNote.
  ///
  /// In en, this message translates to:
  /// **'Kala horas by the rising ecliptic: a new hora each time the lagna moves 15° further from the Sun (Muhurta Martanda, vivaha 32; Vivaha Vrindavana, quoted in the Piyushadhara on Muhurta Chintamani 1.55).'**
  String get timeHoraKalaNote;

  /// No description provided for @bookMuhurtaChintamani.
  ///
  /// In en, this message translates to:
  /// **'Muhurta Chintamani'**
  String get bookMuhurtaChintamani;

  /// More: the client readings (phal) of the chart, on their own page
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get navReadings;

  /// Report preview: under the page count
  ///
  /// In en, this message translates to:
  /// **'Tap a page to read it full screen'**
  String get reportTapToRead;

  /// A book's name in source citations
  ///
  /// In en, this message translates to:
  /// **'Brihat Parashara Hora Shastra'**
  String get reportBookBphs;

  /// No description provided for @entryPickPlace.
  ///
  /// In en, this message translates to:
  /// **'Pick the place from the list'**
  String get entryPickPlace;

  /// No description provided for @entryDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get entryDiscardTitle;

  /// No description provided for @entryKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get entryKeepEditing;

  /// No description provided for @entryDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get entryDiscard;

  /// No description provided for @entryDupTitle.
  ///
  /// In en, this message translates to:
  /// **'Already in your charts?'**
  String get entryDupTitle;

  /// No description provided for @entryDupHelp.
  ///
  /// In en, this message translates to:
  /// **'These saved charts have the same birth date and a close time, with a similar name or a place nearby.'**
  String get entryDupHelp;

  /// No description provided for @entryOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open existing'**
  String get entryOpenExisting;

  /// No description provided for @entrySaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get entrySaveAnyway;

  /// No description provided for @entryPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get entryPickDate;

  /// No description provided for @entryPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get entryPickTime;

  /// No description provided for @entrySexForMatch.
  ///
  /// In en, this message translates to:
  /// **'Matchmaking needs the gender'**
  String get entrySexForMatch;

  /// No description provided for @backupSaveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Save to a folder'**
  String get backupSaveToFolder;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get backupShare;

  /// No description provided for @backupLastOut.
  ///
  /// In en, this message translates to:
  /// **'Last backup saved outside the app: {date}'**
  String backupLastOut(String date);

  /// No description provided for @backupNeverOut.
  ///
  /// In en, this message translates to:
  /// **'No backup saved outside the app yet. Save one to a folder or share it (Drive, e-mail), so the charts survive a lost phone.'**
  String get backupNeverOut;

  /// No description provided for @dbAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get dbAdvanced;

  /// No description provided for @dbAllColumns.
  ///
  /// In en, this message translates to:
  /// **'All columns'**
  String get dbAllColumns;

  /// No description provided for @dbAlreadyInDb.
  ///
  /// In en, this message translates to:
  /// **'Probably already in the database (same birth, with a similar name or a place nearby); unticked'**
  String get dbAlreadyInDb;

  /// No description provided for @dbProfilesHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile to make it the default for new charts. Each chart keeps its own profile; change it from the chart.'**
  String get dbProfilesHelp;

  /// No description provided for @chartvChartLabel.
  ///
  /// In en, this message translates to:
  /// **'{style} Indian chart'**
  String chartvChartLabel(String style);

  /// No description provided for @horaryMomentNow.
  ///
  /// In en, this message translates to:
  /// **'Set to now'**
  String get horaryMomentNow;

  /// No description provided for @horaryMomentChange.
  ///
  /// In en, this message translates to:
  /// **'Change moment'**
  String get horaryMomentChange;

  /// No description provided for @horaryMomentNote.
  ///
  /// In en, this message translates to:
  /// **'A new question\'s moment is the time of asking: taken when it is entered, and again when it is saved unless you set it.'**
  String get horaryMomentNote;

  /// No description provided for @dashaGoToDate.
  ///
  /// In en, this message translates to:
  /// **'Go to this date ({date})'**
  String dashaGoToDate(String date);

  /// No description provided for @dashaTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'tap to show its {sub}'**
  String dashaTapToOpen(String sub);

  /// No description provided for @dashaShowSubs.
  ///
  /// In en, this message translates to:
  /// **'{level} in {lord}'**
  String dashaShowSubs(String level, String lord);

  /// No description provided for @dashaPath.
  ///
  /// In en, this message translates to:
  /// **'Period path'**
  String get dashaPath;

  /// No description provided for @dashaDaysLeftOn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}} left in {lord} {level} on {date}'**
  String dashaDaysLeftOn(int n, String lord, String level, String date);

  /// Subject of the Manglik line on the match card ("Manglik: neither has it")
  ///
  /// In en, this message translates to:
  /// **'Manglik'**
  String get v102dManglik;

  /// A book's author in source citations
  ///
  /// In en, this message translates to:
  /// **'B.V. Raman'**
  String get v102dBookRaman;

  /// A book's name in source citations
  ///
  /// In en, this message translates to:
  /// **'Brihat Samhita'**
  String get v102dBookBrihatSamhita;

  /// A book's name in source citations
  ///
  /// In en, this message translates to:
  /// **'Saravali'**
  String get v102dBookSaravali;

  /// A book's name in source citations
  ///
  /// In en, this message translates to:
  /// **'Laghu Parashari'**
  String get v102dBookLaghuParashari;

  /// A book's name in source citations
  ///
  /// In en, this message translates to:
  /// **'Jataka Parijata'**
  String get v102dBookJatakaParijata;

  /// A book's author in source citations
  ///
  /// In en, this message translates to:
  /// **'Adawal'**
  String get v102dBookAdawal;

  /// A dictionary's author in source citations
  ///
  /// In en, this message translates to:
  /// **'Monier-Williams'**
  String get v102dBookMonierWilliams;

  /// A book's authors in source citations
  ///
  /// In en, this message translates to:
  /// **'Sewell and Dikshit'**
  String get v102dBookSewellDikshit;

  /// A book's author in source citations
  ///
  /// In en, this message translates to:
  /// **'P.V.R. Narasimha Rao'**
  String get v102dBookNarasimhaRao;

  /// Which edition numbers the verses of a citation
  ///
  /// In en, this message translates to:
  /// **'Mishra numbering'**
  String get v102dRefMishra;

  /// Chapter, abbreviated, in a citation ("ch. XX")
  ///
  /// In en, this message translates to:
  /// **'ch.'**
  String get v102dRefChapter;

  /// Page, abbreviated, in a citation ("p. 110")
  ///
  /// In en, this message translates to:
  /// **'p.'**
  String get v102dRefPage;

  /// Verse, abbreviated, in a citation ("v.12")
  ///
  /// In en, this message translates to:
  /// **'v.'**
  String get v102dRefVerse;

  /// Item number in a citation ("item 3")
  ///
  /// In en, this message translates to:
  /// **'item'**
  String get v102dRefItem;

  /// No description provided for @v102vEventChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose event'**
  String get v102vEventChoose;

  /// No description provided for @v102vEventSearch.
  ///
  /// In en, this message translates to:
  /// **'Search events'**
  String get v102vEventSearch;

  /// No description provided for @v102vEventCommon.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get v102vEventCommon;

  /// No description provided for @v102vEventAll.
  ///
  /// In en, this message translates to:
  /// **'All events'**
  String get v102vEventAll;

  /// No description provided for @v102vEventNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose the event this question is about to see its verdict.'**
  String get v102vEventNeeded;

  /// No description provided for @v102vHoraryName.
  ///
  /// In en, this message translates to:
  /// **'Horary {n}'**
  String v102vHoraryName(int n);

  /// No description provided for @v102vHoraryPlace.
  ///
  /// In en, this message translates to:
  /// **'Place of judgment'**
  String get v102vHoraryPlace;

  /// No description provided for @v102vHoraryPlaceChange.
  ///
  /// In en, this message translates to:
  /// **'Change place'**
  String get v102vHoraryPlaceChange;

  /// No description provided for @v102vHoraryNumbered.
  ///
  /// In en, this message translates to:
  /// **'KP horary (1–249)'**
  String get v102vHoraryNumbered;

  /// No description provided for @v102vFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get v102vFrozen;

  /// No description provided for @v102vAllMahas.
  ///
  /// In en, this message translates to:
  /// **'All mahadashas'**
  String get v102vAllMahas;

  /// Chart form: the place's name in Hindi, shown in Hindi mode and Hindi reports
  ///
  /// In en, this message translates to:
  /// **'Hindi name'**
  String get v102dPlaceHindi;

  /// Chart form: a Devanagari reading of the place name the user can take with one tap
  ///
  /// In en, this message translates to:
  /// **'Suggestion: {name} — use'**
  String v102dPlaceHindiSuggest(String name);

  /// Chart form: what an empty Hindi place name means
  ///
  /// In en, this message translates to:
  /// **'Empty: the English name is shown in Hindi too.'**
  String get v102dPlaceHindiHelp;

  /// Chart form: the client's mobile number
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get sendPhone;

  /// Chart form: example and the default country code
  ///
  /// In en, this message translates to:
  /// **'+91 98765 43210 (no code: India)'**
  String get sendPhoneHint;

  /// Chart form: phone error
  ///
  /// In en, this message translates to:
  /// **'Not a mobile number: 10 digits, or + and the country code'**
  String get sendPhoneBad;

  /// Chart form: the client's e-mail
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get sendEmail;

  /// Chart form: e-mail error
  ///
  /// In en, this message translates to:
  /// **'Not an e-mail address'**
  String get sendEmailBad;

  /// Report: send the PDF to WhatsApp
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get sendWhatsApp;

  /// Report: send the PDF by e-mail
  ///
  /// In en, this message translates to:
  /// **'Send by e-mail'**
  String get sendByEmail;

  /// Report send sheet: the system share sheet
  ///
  /// In en, this message translates to:
  /// **'Other apps'**
  String get sendOtherApps;

  /// Report send sheet: open the client's WhatsApp chat (wa.me)
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get sendOpenChat;

  /// Report send sheet: copy the client's number
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get sendCopyNumber;

  /// Snack bar
  ///
  /// In en, this message translates to:
  /// **'Number copied'**
  String get sendNumberCopied;

  /// Report send sheet title
  ///
  /// In en, this message translates to:
  /// **'Send the report'**
  String get sendTitle;

  /// Report: button that opens the send sheet
  ///
  /// In en, this message translates to:
  /// **'More ways to send'**
  String get sendMore;

  /// Report send sheet: the honest WhatsApp flow
  ///
  /// In en, this message translates to:
  /// **'WhatsApp opens with the PDF: pick the client there. Android cannot put a file into one chat by itself.'**
  String get sendHow;

  /// Report send sheet: tip when the client has a number
  ///
  /// In en, this message translates to:
  /// **'Copy the number first, then paste it into WhatsApp\'s search.'**
  String get sendHowNumber;

  /// Snack bar
  ///
  /// In en, this message translates to:
  /// **'WhatsApp is not installed: pick an app.'**
  String get sendNoWhatsApp;

  /// E-mail body
  ///
  /// In en, this message translates to:
  /// **'Your report is attached ({file}).'**
  String sendEmailBody(String file);

  /// Desktop: after Save, the mail app opens; the user attaches the file
  ///
  /// In en, this message translates to:
  /// **'E-mail opened: attach the saved PDF {path}'**
  String sendAttachSaved(String path);

  /// Snack bar
  ///
  /// In en, this message translates to:
  /// **'No mail app opened'**
  String get sendNoMailApp;

  /// Chart menu: make the last report again and send it
  ///
  /// In en, this message translates to:
  /// **'Resend last report'**
  String get sendResend;

  /// Chart menu, with the date it was sent
  ///
  /// In en, this message translates to:
  /// **'Resend last report ({date})'**
  String sendResendOn(String date);

  /// Chart info: the report log
  ///
  /// In en, this message translates to:
  /// **'Reports sent'**
  String get sendSent;

  /// Chart info: empty report log
  ///
  /// In en, this message translates to:
  /// **'No report sent yet'**
  String get sendNoneSent;

  /// How a report left the app
  ///
  /// In en, this message translates to:
  /// **'{via, select, whatsapp{WhatsApp} email{E-mail} share{Shared} save{Saved} other{{via}}}'**
  String sendVia(String via);

  /// Chart menu and sheet: phone, e-mail and reports sent
  ///
  /// In en, this message translates to:
  /// **'Client details'**
  String get sendClient;

  /// Chart form: opens the Hindi place name field when the place already has one
  ///
  /// In en, this message translates to:
  /// **'Change the Hindi name'**
  String get sendPlaceHindiEdit;

  /// No description provided for @chart11PinVargas.
  ///
  /// In en, this message translates to:
  /// **'Pin vargas'**
  String get chart11PinVargas;

  /// No description provided for @chart11ThirdTab.
  ///
  /// In en, this message translates to:
  /// **'Third tab: {name}'**
  String chart11ThirdTab(String name);

  /// No description provided for @chart11TextBigger.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get chart11TextBigger;

  /// No description provided for @chart11TextSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get chart11TextSmaller;

  /// No description provided for @chart11DarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get chart11DarkMode;

  /// No description provided for @chart11LightMode.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get chart11LightMode;

  /// No description provided for @chart11StepLook.
  ///
  /// In en, this message translates to:
  /// **'Text size and theme'**
  String get chart11StepLook;

  /// No description provided for @chart11TextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get chart11TextSize;

  /// No description provided for @chart11SizeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get chart11SizeNormal;

  /// No description provided for @chart11SizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get chart11SizeLarge;

  /// No description provided for @chart11SizeHuge.
  ///
  /// In en, this message translates to:
  /// **'Very large'**
  String get chart11SizeHuge;

  /// No description provided for @chart11KpDaily.
  ///
  /// In en, this message translates to:
  /// **'Do you use KP daily?'**
  String get chart11KpDaily;

  /// No description provided for @chart11KpDailyHelp.
  ///
  /// In en, this message translates to:
  /// **'On a phone, KP takes the place of Transit on the bottom bar. Long-press that tab to change it later.'**
  String get chart11KpDailyHelp;

  /// No description provided for @chart11Ruling.
  ///
  /// In en, this message translates to:
  /// **'Ruling'**
  String get chart11Ruling;

  /// Home: the panchang strip title
  ///
  /// In en, this message translates to:
  /// **'Today · {place}'**
  String homeToday(String place);

  /// Home: the client search field
  ///
  /// In en, this message translates to:
  /// **'Search clients by name (Hindi or English)'**
  String get homeSearchHint;

  /// Home: heading over the search results
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get homeResults;

  /// Home: quick action, a numbered KP horary for now
  ///
  /// In en, this message translates to:
  /// **'Horary'**
  String get homeHorary;

  /// Home: quick action, matchmaking
  ///
  /// In en, this message translates to:
  /// **'Matching'**
  String get homeMatch;

  /// New chart: chip that fills the form from birth details on the clipboard
  ///
  /// In en, this message translates to:
  /// **'Fill from clipboard'**
  String get homeClipFill;

  /// No description provided for @chart11HoraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Horary (now, {place})'**
  String chart11HoraryTitle(String place);

  /// No description provided for @chart11HoraryLogStandalone.
  ///
  /// In en, this message translates to:
  /// **'Questions without a chart'**
  String get chart11HoraryLogStandalone;

  /// No description provided for @chart11HoraryLogStandaloneEmpty.
  ///
  /// In en, this message translates to:
  /// **'No questions saved yet.'**
  String get chart11HoraryLogStandaloneEmpty;

  /// Settings: Transit or KP as the phone's third bottom tab
  ///
  /// In en, this message translates to:
  /// **'Phone: third tab'**
  String get sendThirdTab;

  /// New chart: quick entry filled a time of 1-12 o'clock with no am/pm or day part
  ///
  /// In en, this message translates to:
  /// **'Morning or evening? The message does not say: check the time.'**
  String get v111AmPmCheck;

  /// Home panchang strip: an end time on the next day
  ///
  /// In en, this message translates to:
  /// **'tomorrow {time}'**
  String v111Tomorrow(String time);

  /// New chart: a message was shared while the form had the user's own changes
  ///
  /// In en, this message translates to:
  /// **'Replace this form with the newly shared details? Your changes here will be lost.'**
  String get v111ReplaceForm;

  /// New chart: replace the open form with the shared details
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get v111Replace;

  /// Reports sent log: how a report left the app; the phone cannot confirm a send
  ///
  /// In en, this message translates to:
  /// **'{via, select, whatsapp{Opened in WhatsApp (not confirmed)} email{Opened in e-mail (not confirmed)} share{Shared (not confirmed)} save{Saved} other{{via}}}'**
  String v111SentVia(String via);

  /// Home matching chip: title of the chart list picking the first person
  ///
  /// In en, this message translates to:
  /// **'Matching: pick the groom or the bride'**
  String get v111MatchPickFirst;

  /// Phone chart menu: opens the display options sheet
  ///
  /// In en, this message translates to:
  /// **'Display (text size, theme, language)'**
  String get v111Display;

  /// First-run carousel: the left arrow, shows the previous choice
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get onb2Previous;

  /// First-run carousel: the right arrow, shows the next choice
  ///
  /// In en, this message translates to:
  /// **'Next choice'**
  String get onb2NextChoice;

  /// Home panchang strip: link to set the home place (shown until one is set)
  ///
  /// In en, this message translates to:
  /// **'Choose place'**
  String get onb2PickPlace;

  /// Home today card: badge on Rahu kalam while it is running
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get home2Now;

  /// Home tile: all clients (the chart database)
  ///
  /// In en, this message translates to:
  /// **'Clients'**
  String get home2Clients;

  /// Home tile: the chart for this moment at the home place
  ///
  /// In en, this message translates to:
  /// **'Chart now'**
  String get home2NowChart;

  /// Home tile: back up the chart database
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get home2Backup;

  /// Home tile: import charts (.jhd, CSV, .kundli.json)
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get home2Import;

  /// Home: heading over the feature tiles
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get home2Tools;

  /// Home: heading over the recently opened clients
  ///
  /// In en, this message translates to:
  /// **'Recent clients'**
  String get home2Recent;

  /// Home: opens the full client list
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get home2SeeAll;

  /// Home tile that needs a chart: title of the client picker
  ///
  /// In en, this message translates to:
  /// **'{what}: pick a client'**
  String home2PickFor(String what);

  /// Home, no charts yet: welcome card title
  ///
  /// In en, this message translates to:
  /// **'Make your first chart'**
  String get home2FirstTitle;

  /// Home, no charts yet: welcome card text
  ///
  /// In en, this message translates to:
  /// **'Enter the name, birth date, time and place. Every chart you make is saved here for next time.'**
  String get home2FirstBody;

  /// Home, no charts yet: restore a .kundlidb backup
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get home2Restore;

  /// Home: long-press a recent client; the chart stays saved
  ///
  /// In en, this message translates to:
  /// **'Remove from recent'**
  String get home2Remove;

  /// Home: long-press a recent client
  ///
  /// In en, this message translates to:
  /// **'Open chart'**
  String get home2Open;

  /// Home app bar: search button tooltip
  ///
  /// In en, this message translates to:
  /// **'Search clients'**
  String get home2Search;

  /// Phone More tab: group of analysis views
  ///
  /// In en, this message translates to:
  /// **'Analysis'**
  String get home2GroupAnalysis;

  /// Phone More tab: group of matching, panchang, transit chart
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get home2GroupTools;

  /// Home today card: the hora running now
  ///
  /// In en, this message translates to:
  /// **'Hora'**
  String get home2Hora;

  /// Phone More tab: opens the transit chart of this client
  ///
  /// In en, this message translates to:
  /// **'Transit chart'**
  String get home2TransitChart;

  /// Client actions: phone the client
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get uxcCall;

  /// Client actions: open the client's WhatsApp chat
  ///
  /// In en, this message translates to:
  /// **'WhatsApp chat'**
  String get uxcWhatsApp;

  /// Client actions: a new e-mail to the client
  ///
  /// In en, this message translates to:
  /// **'Write e-mail'**
  String get uxcEmail;

  /// Client actions: make a report for the client
  ///
  /// In en, this message translates to:
  /// **'New report'**
  String get uxcNewReport;

  /// Client actions: open the client's birth chart
  ///
  /// In en, this message translates to:
  /// **'Open chart'**
  String get uxcOpenChart;

  /// Client page: no phone saved, opens the edit form
  ///
  /// In en, this message translates to:
  /// **'Add mobile number'**
  String get uxcAddPhone;

  /// Client page: the running mahadasha–antardasha
  ///
  /// In en, this message translates to:
  /// **'Running dasha'**
  String get uxcRunningDasha;

  /// Client page: the client's birth chart and horary questions
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get uxcCharts;

  /// Client page: the client's natal chart row
  ///
  /// In en, this message translates to:
  /// **'Birth chart'**
  String get uxcBirthChart;

  /// Client page: phone and e-mail section
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get uxcContact;

  /// Client page: age in years
  ///
  /// In en, this message translates to:
  /// **'{n} years'**
  String uxcAge(int n);

  /// Snackbar after moving charts to the trash (Hindi: the same noun as the Move to trash button)
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 chart moved to the trash} other{{n} charts moved to the trash}}'**
  String uxcTrashed(int n);

  /// Call / WhatsApp / e-mail link not handled
  ///
  /// In en, this message translates to:
  /// **'No app could open this'**
  String get uxcOpenFailed;

  /// Send sheet: the client has no e-mail
  ///
  /// In en, this message translates to:
  /// **'No address saved: type it in the mail app'**
  String get uxcNoEmail;

  /// Send sheet: WhatsApp row subtitle
  ///
  /// In en, this message translates to:
  /// **'You pick the client\'s chat in WhatsApp'**
  String get uxcSendHowShort;

  /// First run on a phone: the step line above the progress bar
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total} · {name}'**
  String uxcStep(int n, int total, String name);

  /// Chart list: tap the initials to select a chart
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get uxcSelectMode;

  /// Client row: the actions button
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get uxcMore;

  /// Client page: no horary questions saved for the client
  ///
  /// In en, this message translates to:
  /// **'No horary questions yet'**
  String get uxcNoQuestions;

  /// Chart header: the chip that shows this chart's transits at the time cursor (a check mark while on)
  ///
  /// In en, this message translates to:
  /// **'Transit now'**
  String get uxvTransitNow;

  /// Matching score card: the score passes but an uncancelled dosha or Manglik dosha remains
  ///
  /// In en, this message translates to:
  /// **'{score} of 36 (above 18), but a dosha stands'**
  String uxvMatchDoshaStands(String score);

  /// Horary answer banner: one line of reasoning; for/against are the signified supporting and negating houses
  ///
  /// In en, this message translates to:
  /// **'Cusp {cusp} sub lord {lord}: for {support}; against {negate}'**
  String uxvHoraryReason(
    String cusp,
    String lord,
    String support,
    String negate,
  );

  /// Horary: opens the full event list with search
  ///
  /// In en, this message translates to:
  /// **'More…'**
  String get uxvEventMore;

  /// KP tab, short label (phone): the chart, significators and ruling planets
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get uxvKpTabChart;

  /// KP tab, short label (phone): the cusp sub lords
  ///
  /// In en, this message translates to:
  /// **'Cusps'**
  String get uxvKpTabCusps;

  /// KP tab, short label (phone): promise and timing
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get uxvKpTabPromise;

  /// KP tab, short label (phone): the KP change table (ephemeris)
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get uxvKpTabTable;

  /// Dasha row menu (long-press): moves the app's time cursor to the period's start
  ///
  /// In en, this message translates to:
  /// **'Set the time to this period\'s start ({date})'**
  String uxvDashaGoStart(String date);

  /// Snackbar after a dasha row moved the app's time cursor
  ///
  /// In en, this message translates to:
  /// **'Time held at {date}'**
  String uxvTimeHeld(String date);

  /// Snackbar action: puts the time cursor back where it was
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get uxvUndo;

  /// Chart header while the transit chart is shown
  ///
  /// In en, this message translates to:
  /// **'Transit view'**
  String get uxvTransitShown;

  /// KP table header on a phone: the star lord column, short
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get uxvKpStarShort;

  /// KP table header on a phone: the sub lord column, short
  ///
  /// In en, this message translates to:
  /// **'Sub'**
  String get uxvKpSubShort;

  /// KP table header on a phone: the sub-sub lord column, short
  ///
  /// In en, this message translates to:
  /// **'Sub-sub'**
  String get uxvKpSubSubShort;

  /// No description provided for @pol1PickCityPrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose your city to see today\'s panchang'**
  String get pol1PickCityPrompt;

  /// No description provided for @pol1PickCity.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get pol1PickCity;

  /// No description provided for @pol1ChangeCity.
  ///
  /// In en, this message translates to:
  /// **'Change city…'**
  String get pol1ChangeCity;

  /// No description provided for @pol1HomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get pol1HomeTitle;

  /// No description provided for @pol1HomeHelp.
  ///
  /// In en, this message translates to:
  /// **'Today\'s panchang, Rahu kalam, hora and the Now chart are worked out for this city. You can change it at any time.'**
  String get pol1HomeHelp;

  /// No description provided for @pol1Now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get pol1Now;

  /// No description provided for @pol1AllClients.
  ///
  /// In en, this message translates to:
  /// **'All clients'**
  String get pol1AllClients;

  /// No description provided for @pol1Display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get pol1Display;

  /// How many charts a list shows; zero says none
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No charts} =1{1 chart} other{{n} charts}}'**
  String pol1ChartCount(int n);

  /// No description provided for @pol1EmptyDb.
  ///
  /// In en, this message translates to:
  /// **'No charts yet. Enter a birth chart, or import your client list from .jhd, CSV or .kundli.json files.'**
  String get pol1EmptyDb;

  /// Settings page: theme, text size, chart style, language
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get pol3Appearance;

  /// No description provided for @pol3AppearanceSub.
  ///
  /// In en, this message translates to:
  /// **'Theme, text size, chart style, language'**
  String get pol3AppearanceSub;

  /// Settings page: the default calculation profile for new charts
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get pol3Calculation;

  /// No description provided for @pol3CalculationSub.
  ///
  /// In en, this message translates to:
  /// **'New charts: {profile}'**
  String pol3CalculationSub(String profile);

  /// Settings page: the report's logo, signature and notices
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get pol3Reports;

  /// No description provided for @pol3ReportsSub.
  ///
  /// In en, this message translates to:
  /// **'Logo, signature, letterhead'**
  String get pol3ReportsSub;

  /// Settings page: backup, restore, import, export
  ///
  /// In en, this message translates to:
  /// **'Data and backup'**
  String get pol3DataBackup;

  /// No description provided for @pol3DataSub.
  ///
  /// In en, this message translates to:
  /// **'Backup, restore, import, export'**
  String get pol3DataSub;

  /// Settings page: version, licences, source code
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get pol3AboutApp;

  /// No description provided for @pol3AboutSub.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · licences · source code'**
  String pol3AboutSub(String version);

  /// Settings list: Your practice, before a name is entered
  ///
  /// In en, this message translates to:
  /// **'Your name and contact on reports'**
  String get pol3PracticeSub;

  /// Home place dialog: what the place is used for
  ///
  /// In en, this message translates to:
  /// **'Today\'s panchang on home is worked out for this place. Change it any time.'**
  String get pol3HomeHelp;

  /// Settings › About: the app's version number
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get pol3Version;

  /// Matching: the bride's slot (Hindi वधू; not कन्या, which is also a sign)
  ///
  /// In en, this message translates to:
  /// **'Bride'**
  String get pol2Bride;

  /// Matching: the empty slot's button and the picker's title; slot is Groom or Bride
  ///
  /// In en, this message translates to:
  /// **'Choose {slot}'**
  String pol2MatchChoose(String slot);

  /// Report screen on a phone: the report type picker
  ///
  /// In en, this message translates to:
  /// **'Report type'**
  String get pol2ReportType;

  /// One line on what each report type holds, under its name in the picker
  ///
  /// In en, this message translates to:
  /// **'{id, select, brief{Birth details, D1 and D9, planet positions, the running dasha, key yogas and a short reading} technical{Every table: divisional charts, shadbala, ashtakavarga, Vimshottari to two levels, KP, transits and all yogas with sources} kp{Birth details, charts, KP cusps and significators, and the Vimshottari periods} match{The couple\'s Ashtakoota score, doshas and Manglik, with both births} traditional{A cover page, birth panchang, avakhada chakra, lagna and Moon charts, positions, dashas and the reading} other{}}'**
  String pol2ReportTypeInfo(String id);

  /// Home: the main action card title
  ///
  /// In en, this message translates to:
  /// **'Make a new chart'**
  String get hsNewTitle;

  /// Home: the main action card, one line under its title
  ///
  /// In en, this message translates to:
  /// **'From birth date, time and place'**
  String get hsNewSub;

  /// Home: the second action card title (all saved charts)
  ///
  /// In en, this message translates to:
  /// **'My charts'**
  String get hsMineTitle;

  /// Home: the second action card, one line under its title
  ///
  /// In en, this message translates to:
  /// **'See your saved charts'**
  String get hsMineSub;

  /// Home: small action, kundli matching
  ///
  /// In en, this message translates to:
  /// **'Matching'**
  String get hsMatch;

  /// Home: small action, the full panchang for today
  ///
  /// In en, this message translates to:
  /// **'Today\'s panchang'**
  String get hsPanchang;

  /// Home: small action, KP horary (prashna)
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get hsAsk;

  /// Home: the one-line today card starts with this word
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get hsToday;

  /// Home: heading over the charts opened last
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get hsRecent;

  /// Home, no charts yet: welcome title
  ///
  /// In en, this message translates to:
  /// **'Welcome to Phalit'**
  String get hsWelcomeTitle;

  /// Home, no charts yet: one short line on what the app does
  ///
  /// In en, this message translates to:
  /// **'Make a birth chart from the date, time and place of birth. See planets, dashas, matching and the panchang, all on your phone, even offline.'**
  String get hsWelcomeBody;

  /// Home, no charts yet: the one big button
  ///
  /// In en, this message translates to:
  /// **'Make your first chart'**
  String get hsFirst;

  /// Home app bar: search button tooltip
  ///
  /// In en, this message translates to:
  /// **'Search charts'**
  String get hsSearch;

  /// Home search field hint
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get hsSearchHint;

  /// Home ⋮ menu: the chart for this moment at the home place
  ///
  /// In en, this message translates to:
  /// **'Chart for this moment'**
  String get hsNowChart;

  /// Home ⋮ menu: import .jhd, CSV or .kundli.json
  ///
  /// In en, this message translates to:
  /// **'Import charts'**
  String get hsImport;

  /// Home ⋮ menu: back up the chart database
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get hsBackup;

  /// No description provided for @modeBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get modeBasic;

  /// No description provided for @modePro.
  ///
  /// In en, this message translates to:
  /// **'Astrologer'**
  String get modePro;

  /// No description provided for @modeTitle.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get modeTitle;

  /// Settings' first row
  ///
  /// In en, this message translates to:
  /// **'Mode: {mode}'**
  String modeRow(String mode);

  /// No description provided for @modeBasicHelp.
  ///
  /// In en, this message translates to:
  /// **'Your chart, the running dasha, panchang and matching, in plain words'**
  String get modeBasicHelp;

  /// No description provided for @modeProHelp.
  ///
  /// In en, this message translates to:
  /// **'Every system and number: KP, vargas, strengths, all dashas, client tools'**
  String get modeProHelp;

  /// First-run step: basic or astrologer
  ///
  /// In en, this message translates to:
  /// **'Who are you?'**
  String get modeWho;

  /// No description provided for @modeWhoHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick one. You can change it any time in Settings.'**
  String get modeWhoHelp;

  /// No description provided for @modeBasicCard.
  ///
  /// In en, this message translates to:
  /// **'General user'**
  String get modeBasicCard;

  /// No description provided for @modeBasicCardSub.
  ///
  /// In en, this message translates to:
  /// **'For my own and my family\'s charts, in plain words'**
  String get modeBasicCardSub;

  /// No description provided for @modeProCard.
  ///
  /// In en, this message translates to:
  /// **'Astrologer'**
  String get modeProCard;

  /// No description provided for @modeProCardSub.
  ///
  /// In en, this message translates to:
  /// **'For practice: KP, vargas, strengths, every dasha and client tools'**
  String get modeProCardSub;

  /// Snackbar after switching modes
  ///
  /// In en, this message translates to:
  /// **'{mode} mode on'**
  String modeSwitched(String mode);

  /// ⋮ menu item
  ///
  /// In en, this message translates to:
  /// **'Switch to {mode} mode'**
  String modeSwitchTo(String mode);

  /// More grid group in Basic mode: report, my charts, settings
  ///
  /// In en, this message translates to:
  /// **'Reports and charts'**
  String get modeGroupMine;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get undTab;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Understand the kundli'**
  String get undTitle;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Who you are'**
  String get undWho;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Moon sign'**
  String get undMoonSign;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'The running dasha'**
  String get undDasha;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Doshas'**
  String get undDoshas;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Key yogas'**
  String get undYogas;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'What is running now'**
  String get undNow;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Life areas'**
  String get undAreas;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get undAreaNature;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Career'**
  String get undAreaCareer;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Wealth'**
  String get undAreaWealth;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Marriage and family'**
  String get undAreaFamily;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get undAreaHealth;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get undAreaEducation;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Fortune and dharma'**
  String get undAreaFortune;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'+{n} more'**
  String undMore(int n);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get undDetails;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Show to client'**
  String get undShowClient;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Next: from {date}, {chain}'**
  String undNext(String date, String chain);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get undPresent;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get undAbsent;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get undCancelled;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Cancellation'**
  String get undCancellation;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'A modern belief, not in the classical texts'**
  String get undModernBelief;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'modern'**
  String get undModern;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'{planet} in house {house} from the Moon ({sign})'**
  String undFromMoon(String planet, int house, String sign);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Dhaiya'**
  String get undDhaiya;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'None of these doshas is in this chart'**
  String get undNoDosha;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'None of the listed yogas is formed in this chart'**
  String get undNoYoga;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'All yogas ({n})'**
  String undAllYogas(int n);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Dasha table'**
  String get undDashaTable;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Lagna lord {planet} in house {house}'**
  String undLagnaLord(String planet, int house);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'Nakshatra lord {planet}'**
  String undNakLord(String planet);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'{planet}: {sign} {deg}, house {house}'**
  String undPlaced(String planet, String sign, String deg, int house);

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'This page sets out what the classical texts indicate for this chart, not a certain forecast. Do not base an important decision on it alone.'**
  String get undDisclaimer;

  /// Explain page (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'For a health problem, consult a doctor.'**
  String get undHealthNote;

  /// Explain page: Manglik relieved by a benefic (BPHS 80.47), the tag
  ///
  /// In en, this message translates to:
  /// **'Relieved'**
  String get rfRelieved;

  /// Snackbar: the KP launcher shortcut in Basic mode
  ///
  /// In en, this message translates to:
  /// **'KP questions are in {mode} mode'**
  String rfKpInPro(String mode);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'The birth time is uncertain; what depends on the lagna may change.'**
  String get exfUncertainTime;

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'From the Moon: the 2nd (house {h2}) holds {p2}; the 12th (house {h12}) holds {p12}.'**
  String exfKemaHouses(int h2, String p2, int h12, String p12);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'none of Mars to Saturn'**
  String get exfKemaNone;

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'{antar} sub-period in the {maha} major period'**
  String exfDashaPlain(String maha, String antar);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'{maha} major period'**
  String exfDashaMaha(String maha);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'The next Sade Sati begins on {date}'**
  String exfSadeSatiNext(String date);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'This Sade Sati ends on {date}'**
  String exfSadeSatiEnds(String date);

  /// Explain page follow-ups (कुंडली समझें)
  ///
  /// In en, this message translates to:
  /// **'From the Moon, neither the 2nd (house {h2}) nor the 12th (house {h12}) holds any planet from Mars to Saturn.'**
  String exfKemaEmpty(int h2, int h12);

  /// Basic panchang: a limb's end time, after its name
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String bscUntil(String time);

  /// Basic matching: the closing line under the result
  ///
  /// In en, this message translates to:
  /// **'Don\'t decide a marriage on guna matching alone.'**
  String get bscMatchNotAlone;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'hi':
      return LHi();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
