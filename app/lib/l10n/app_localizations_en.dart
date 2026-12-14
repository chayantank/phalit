// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Phalit';

  @override
  String get about => 'About';

  @override
  String get aboutText =>
      'Phalit. Copyright © 2026 Chayan Tank. Licensed under AGPL-3.0-or-later. Place data © GeoNames (geonames.org), CC BY 4.0; Swiss Ephemeris © Astrodienst AG, AGPL-3.0, data files DE441; tzdata 2026.6 (public domain); fonts: Noto (SIL OFL 1.1).';

  @override
  String get accuracy => 'Accuracy';

  @override
  String get allCharts => 'All charts';

  @override
  String get maha => 'Maha';

  @override
  String get antar => 'Antar';

  @override
  String get pratyantar => 'Pratyantar';

  @override
  String get ashtakavarga => 'Ashtakavarga';

  @override
  String get at => 'at';

  @override
  String get ayanamsa => 'Ayanamsa';

  @override
  String get badDateTime =>
      'Date: DD-MM-YYYY (or 12 Mar 1984); time: HH:MM (24 h) or with am/pm.';

  @override
  String get bigStepBack => 'Big step back';

  @override
  String get bigStepForward => 'Big step forward';

  @override
  String get birthFacts => 'Birth facts';

  @override
  String get body => 'Body';

  @override
  String get cancel => 'Cancel';

  @override
  String get changeProfile => 'Change profile of this chart';

  @override
  String get chart => 'Chart';

  @override
  String get chartDatabase => 'Chart database';

  @override
  String get chooseReading =>
      'This clock time is ambiguous here: choose one reading.';

  @override
  String get close => 'Close';

  @override
  String get closeChart => 'Close chart';

  @override
  String get commandPalette => 'Command palette';

  @override
  String get cursorNow => 'Time cursor to now';

  @override
  String get dasha => 'Dasha';

  @override
  String get dashaYear => 'Dasha year';

  @override
  String get data => 'Data';

  @override
  String get databaseFile => 'Database file';

  @override
  String get date => 'Date';

  @override
  String get dateTime => 'date and time';

  @override
  String get defaultLabel => 'default';

  @override
  String get defaultProfile => 'Default profile';

  @override
  String get degree => 'Degree';

  @override
  String get derivedChart => 'derived chart';

  @override
  String get display => 'Display';

  @override
  String get edit => 'Edit';

  @override
  String get editChart => 'Edit birth data';

  @override
  String get export => 'Export';

  @override
  String get exportAll => 'Export all charts (.kundli.json)';

  @override
  String get exportShown => 'Export shown charts';

  @override
  String exported(int n) {
    return 'Exported $n charts';
  }

  @override
  String get exportFailed => 'Export failed';

  @override
  String get female => 'Female';

  @override
  String get folder => 'Folder';

  @override
  String get followsCursor => 'follows the time cursor';

  @override
  String get houses => 'Houses';

  @override
  String get houseWholeSign => 'House (whole sign)';

  @override
  String get import => 'Import .kundli.json';

  @override
  String imported(int n) {
    return 'Imported $n charts';
  }

  @override
  String get importFailed => 'Import failed';

  @override
  String get jaimini => 'Jaimini';

  @override
  String get karana => 'Karana';

  @override
  String get keyboard => 'Keyboard shortcuts';

  @override
  String get kp => 'KP';

  @override
  String get lagna => 'Lagna';

  @override
  String get language => 'Language';

  @override
  String get latitude => 'Latitude';

  @override
  String get layout => 'Layout';

  @override
  String get localTime => 'Local time';

  @override
  String get longitude => 'Longitude';

  @override
  String get male => 'Male';

  @override
  String get matchmaking => 'Matchmaking';

  @override
  String missingFields(String fields) {
    return 'Missing: $fields';
  }

  @override
  String get more => 'More';

  @override
  String get moveToTrash => 'Move to trash';

  @override
  String get nakshatra => 'Nakshatra';

  @override
  String get name => 'Name';

  @override
  String get newChart => 'New chart';

  @override
  String get nextChart => 'Next chart';

  @override
  String get prevChart => 'Previous chart';

  @override
  String get noChartOpen => 'No chart open';

  @override
  String get noCharts => 'No charts';

  @override
  String get node => 'Node';

  @override
  String get noMatches => 'No matches';

  @override
  String get notComputable => 'Not computable';

  @override
  String get notes => 'Notes';

  @override
  String get notGiven => 'Not given';

  @override
  String get now => 'Now';

  @override
  String get noWarnings => 'No warnings';

  @override
  String get nowChart => 'Chart for now (horary)';

  @override
  String get open => 'Open';

  @override
  String get openCharts => 'Open charts';

  @override
  String get openTransitChart => 'Open transit chart (derived)';

  @override
  String get outsideCycle => 'Outside the 120-year cycle';

  @override
  String get pada => 'Pada';

  @override
  String get paletteHint => 'Type a command, view, option or chart name';

  @override
  String paletteTip(String key) {
    return '$key opens the command palette';
  }

  @override
  String get panchang => 'Panchang';

  @override
  String pendingBridge(String module) {
    return 'Coming in a later version.';
  }

  @override
  String get place => 'Place';

  @override
  String get placeHint => 'Type a city (offline atlas)';

  @override
  String get placeName => 'Place name';

  @override
  String get placeNotInList => 'Place not in list: enter coordinates';

  @override
  String get planetAbbr => 'As,Su,Mo,Ma,Me,Ju,Ve,Sa,Ra,Ke';

  @override
  String get population => 'pop.';

  @override
  String get positions => 'Positions';

  @override
  String get presetClassic => 'Classic';

  @override
  String get presetNatal => 'Natal';

  @override
  String get profile => 'Profile';

  @override
  String get profiles => 'Profiles';

  @override
  String get recommended => 'recommended';

  @override
  String get rectification => 'Rectification';

  @override
  String get rectificationPending =>
      'the time looks rounded (whole, half or quarter hour); confirm it with the client if you can.';

  @override
  String get save => 'Save';

  @override
  String get searchAtlas => 'Search the atlas instead';

  @override
  String get searchCharts => 'Search name, place, date or tag';

  @override
  String get settings => 'Settings';

  @override
  String get settingsLine => 'Active calculation settings';

  @override
  String get sex => 'Sex';

  @override
  String get sign => 'Sign';

  @override
  String get signAbbr => 'Ar,Ta,Ge,Cn,Le,Vi,Li,Sc,Sg,Cp,Aq,Pi';

  @override
  String get source => 'source';

  @override
  String get starLord => 'Star lord';

  @override
  String get subLord => 'Sub lord';

  @override
  String get step => 'Step';

  @override
  String get step1min => '1 min';

  @override
  String get step1h => '1 hour';

  @override
  String get step1d => '1 day';

  @override
  String get step1mo => '1 month';

  @override
  String get step1y => '1 year';

  @override
  String get stepBack => 'Step back';

  @override
  String get stepForward => 'Step forward';

  @override
  String get strength => 'Strength (shadbala)';

  @override
  String get sunrise => 'Sunrise';

  @override
  String get sunset => 'Sunset';

  @override
  String get switchChart => 'Switch chart';

  @override
  String get tags => 'Tags';

  @override
  String get tagsHint => 'comma separated';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeContrast => 'High contrast';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get timeCursor => 'Time cursor';

  @override
  String get timeZone => 'Time zone';

  @override
  String get transit => 'Transit';

  @override
  String get transitNote =>
      'Positions at the time cursor; houses counted from the natal lagna (whole sign).';

  @override
  String get tzWaiting =>
      'Enter date, time and place to resolve the time zone.';

  @override
  String get uncertaintyMin => '± minutes';

  @override
  String get utcOffset => 'UTC offset';

  @override
  String get varga => 'Varga';

  @override
  String get vargas => 'Vargas';

  @override
  String get view => 'View';

  @override
  String get warning => 'Warning';

  @override
  String get yoga => 'Yoga';

  @override
  String get yogas => 'Yogas';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get zoomReset => 'Reset zoom';

  @override
  String get chartStyle => 'Chart style';

  @override
  String get styleNorth => 'North';

  @override
  String get styleSouth => 'South';

  @override
  String get styleEast => 'East';

  @override
  String get flowAccA => 'A · from memory (a parent)';

  @override
  String get flowAccAA => 'AA · birth certificate';

  @override
  String get flowAccB => 'B · rounded';

  @override
  String get flowAccC => 'C · approximate';

  @override
  String get flowAccDD => 'DD · conflicting sources';

  @override
  String get flowAction => 'Action';

  @override
  String get flowAddTag => 'Add tag…';

  @override
  String get flowAlreadyInDb =>
      'Already in the database (same name and birth time); unticked';

  @override
  String get flowBack => 'Back';

  @override
  String get flowBadDate => 'Not a date';

  @override
  String get flowBadTime => 'Not a time';

  @override
  String get flowBirthPlace => 'Birth place';

  @override
  String get flowBirthTime => 'Birth time';

  @override
  String get flowBorn => 'Born (local time)';

  @override
  String flowChartCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n charts',
      one: '1 chart',
    );
    return '$_temp0';
  }

  @override
  String get flowChooseLogo => 'Choose logo…';

  @override
  String get flowClearSelection => 'Clear selection';

  @override
  String get flowClient => 'Client';

  @override
  String get flowClientName => 'Client name on the report';

  @override
  String get flowContent => 'Content';

  @override
  String get flowCoordinates => 'Coordinates';

  @override
  String flowCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String flowCsvLine(String file, int line) {
    return '$file, line $line';
  }

  @override
  String get flowDatabaseError => 'Database file not changed';

  @override
  String get flowDatabaseHelp =>
      'All charts are kept in one file on this computer. Keep it in a folder you back up; you can move it later in Settings.';

  @override
  String get flowDatabaseLocation => 'Database location';

  @override
  String flowDatabaseMoved(String to, String old) {
    return 'Now using $to. The old file is still at $old.';
  }

  @override
  String flowDatabaseOpened(String path) {
    return 'Now using $path';
  }

  @override
  String get flowDateHint => 'DD-MM-YYYY or 12 Mar 1984';

  @override
  String flowDbMissing(String path) {
    return 'The chart database was not found at $path. The drive may be unplugged, or the file moved or renamed.';
  }

  @override
  String flowDbMissingHelp(String path) {
    return 'Locate the file to keep working with your charts, or start with the default database at $path (it is empty unless you used it before). Nothing is deleted either way.';
  }

  @override
  String get flowDbMissingTitle => 'Database file not found';

  @override
  String get flowDuplicate => 'Duplicate';

  @override
  String get flowEmptyDb =>
      'No charts yet. Enter a birth chart, or import your client list from .jhd, CSV or .kundli.json files.';

  @override
  String get flowError => 'Error';

  @override
  String get flowFiling => 'Filing';

  @override
  String get flowFilters => 'Filters';

  @override
  String get flowFolders => 'Folders';

  @override
  String get flowImport => 'Import';

  @override
  String get flowImportCharts => 'Import charts (.jhd, CSV, .kundli.json)';

  @override
  String get flowImportExport => 'Import and export';

  @override
  String flowImportN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Import $n charts',
      one: 'Import 1 chart',
    );
    return '$_temp0';
  }

  @override
  String flowImportSummary(int take, int total, int errors) {
    return '$take of $total ticked · $errors could not be read';
  }

  @override
  String get flowImportTitle => 'Import preview';

  @override
  String get flowInDatabase => 'In database';

  @override
  String get flowIncludeBroad => 'Include broad rules';

  @override
  String get flowIncludeSensitive => 'Include sensitive rules';

  @override
  String get flowKarakas => 'Karakas';

  @override
  String get flowLocateFile => 'Locate file…';

  @override
  String get flowLogo => 'Logo mark (square)';

  @override
  String flowLogoSet(int kb) {
    return 'Logo set ($kb KB)';
  }

  @override
  String get flowLogoTooBig => 'Logo too large (2 MB at most)';

  @override
  String get flowMoveDatabase => 'Move database file…';

  @override
  String get flowMoveToFolder => 'Move to folder…';

  @override
  String get flowNext => 'Next';

  @override
  String get flowNoLogo => 'No logo';

  @override
  String get flowNoProblems => 'No warnings or errors in these files';

  @override
  String get flowNote => 'Note';

  @override
  String get flowOpenDatabase => 'Open another database file…';

  @override
  String flowPdfInfo(int pages, int kb) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0 · $kb KB';
  }

  @override
  String get flowPdfSaved => 'PDF saved';

  @override
  String flowPdfSize(int kb) {
    return '$kb KB';
  }

  @override
  String get flowPdfTitle => 'PDF';

  @override
  String get flowPerson => 'Person';

  @override
  String get flowPin => 'Pin';

  @override
  String get flowPinned => 'Pinned';

  @override
  String get flowPreset => 'Preset';

  @override
  String get flowPresetBrief => 'Client brief';

  @override
  String get flowPresetTechnical => 'Full technical';

  @override
  String get flowPreview => 'Preview';

  @override
  String get flowPreviewHint =>
      'Press Preview to render the report and see its pages and size.';

  @override
  String get flowProblems => 'Warnings and errors';

  @override
  String get flowProfilesHelp =>
      'Click a profile to make it the default for new charts. A chart keeps its own profile; change it from the chart.';

  @override
  String get flowQuickBad =>
      'Could not find a date followed by a time in that line';

  @override
  String get flowQuickEntry => 'Quick entry';

  @override
  String get flowQuickHelp =>
      'Type or paste a line and press Enter: name, date, time, place';

  @override
  String get flowQuickHint => 'Ramesh Kumar 12-03-1984 6:40 am Pune';

  @override
  String get flowReading => 'Reading files…';

  @override
  String get flowReady => 'Ready';

  @override
  String get flowRecent => 'Recently opened';

  @override
  String get flowRemoveLogo => 'Remove logo';

  @override
  String get flowRendering => 'Rendering…';

  @override
  String get flowReport => 'Report';

  @override
  String get flowReportLanguage => 'Report language';

  @override
  String get flowReportOptions => 'Report options';

  @override
  String get flowRequired => 'Required';

  @override
  String get flowSavePdf => 'Save PDF';

  @override
  String get flowSearchHint => 'Search name, place, date, tag, folder or notes';

  @override
  String get flowSelectAll => 'Select all';

  @override
  String flowSelectChart(String name) {
    return 'Select $name';
  }

  @override
  String get flowSelectNone => 'Select none';

  @override
  String flowSelected(int n) {
    return '$n selected';
  }

  @override
  String get flowSensitiveHint =>
      'Off by default: client reports leave sensitive and broad rules out unless ticked here.';

  @override
  String get flowSerif => 'Serif font';

  @override
  String get flowShortcut => 'Shortcut';

  @override
  String get flowSkip => 'Skip';

  @override
  String get flowSortAdded => 'Recently added';

  @override
  String get flowSortBorn => 'Birth date';

  @override
  String get flowSortBy => 'Sort';

  @override
  String get flowSortName => 'Name';

  @override
  String get flowSortOpened => 'Last opened';

  @override
  String get flowSourceFile => 'File';

  @override
  String get flowStart => 'Start';

  @override
  String get flowStatus => 'Status';

  @override
  String get flowTimeHint => 'HH:MM or 6:40 pm';

  @override
  String flowTrashed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n charts moved to the trash',
      one: '1 chart moved to the trash',
    );
    return '$_temp0';
  }

  @override
  String get flowTzAlternatives =>
      'This clock time has other possible readings.';

  @override
  String get flowTzChoiceHelp =>
      'Each reading below gives a different UT moment, and so a different chart. Pick the one the birth record\'s clock followed; if unsure, ask the client and note it in the chart.';

  @override
  String get flowUncertaintyInvalid => 'Whole minutes, 0 to 1440';

  @override
  String get flowUndo => 'Undo';

  @override
  String get flowUnpin => 'Unpin';

  @override
  String get flowUnsupportedFile => 'Not a .jhd, .csv or .kundli.json file';

  @override
  String get flowUseDefault => 'Use the default database';

  @override
  String flowWarnings(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n warnings',
      one: '1 warning',
    );
    return '$_temp0';
  }

  @override
  String get flowWelcome => 'Welcome to Phalit';

  @override
  String get flowWelcomeText =>
      'A few choices to start with. Each can be changed later in Settings.';

  @override
  String get names => 'Names';

  @override
  String get toggleLanguage => 'Language: English / Hindi';

  @override
  String get toggleNames => 'Names: English / Sanskrit';

  @override
  String get uiComputing => 'Computing';

  @override
  String kpActsFor(String node) {
    return '$node acts for';
  }

  @override
  String get kpAspectOrb => 'orb 8°';

  @override
  String get kpAspectSign => 'by sign';

  @override
  String get kpAspects => 'Aspects';

  @override
  String get kpAuthor => 'Author';

  @override
  String get kpChartTitle => 'KP chart (Placidus cusps)';

  @override
  String get kpComponent => 'Component';

  @override
  String get kpCusp => 'Cusp';

  @override
  String kpCuspN(int n) {
    return 'Cusp $n';
  }

  @override
  String get kpCuspSubLord => 'Cuspal sub lord';

  @override
  String kpCuspSubLordValue(int cusp, String sub, String star) {
    return 'Cusp $cusp: $sub, in the star of $star';
  }

  @override
  String get kpCuspsPlacidus => 'Cusps (Placidus)';

  @override
  String kpDayLord(String sunrise) {
    return 'Day lord (sunrise: $sunrise)';
  }

  @override
  String get kpEvent => 'Event';

  @override
  String kpEventName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'marriage': 'Marriage',
      'service': 'Service',
      'promotion': 'Promotion',
      'business': 'Business',
      'retirement': 'Retirement',
      'transfer': 'Transfer',
      'children': 'Children',
      'education': 'Education',
      'higher_studies_abroad': 'Higher studies abroad',
      'property_purchase': 'Property purchase',
      'vehicle': 'Vehicle',
      'foreign_travel': 'Foreign travel',
      'litigation_competition': 'Litigation, competition',
      'money_gain': 'Money gain',
      'borrowing': 'Borrowing',
      'debt_repayment': 'Debt repayment',
      'disease': 'Disease',
      'recovery': 'Recovery',
      'imprisonment': 'Imprisonment',
      'politics': 'Politics',
      'pension': 'Pension',
      'danger_to_life': 'Danger to life',
      'accident': 'Accident',
      'suicide': 'Suicide',
      'foreign_settlement': 'Foreign settlement',
      'second_marriage': 'Second marriage',
      'journey': 'Journey',
      'love': 'Love',
      'children_count': 'Number of children',
      'abortion': 'Abortion',
      'lottery_speculation': 'Lottery, speculation',
      'divorce_separation': 'Divorce, separation',
      'multiple_marriage': 'Multiple marriages',
      'widow_marriage': 'Widow remarriage',
      'inheritance': 'Inheritance',
      'cheating': 'Cheating',
      'raid': 'Raid',
      'timing': 'Timing',
      'horary': 'Horary',
      'reunion': 'Reunion',
      'tenant': 'Tenant',
      'lost_property': 'Lost property',
      'missing_person': 'Missing person',
      'residence_change': 'Change of residence',
      'marital_happiness': 'Marital happiness',
      'surgery': 'Surgery',
      'pilgrimage': 'Pilgrimage',
      'vehicle_sale': 'Vehicle sale',
      'adoption': 'Adoption',
      'hospitalisation': 'Hospitalisation',
      'child_health': 'Child health',
      'delivery': 'Delivery (childbirth)',
      'assault': 'Assault',
      'meetings': 'Meetings',
      'lost_document': 'Lost document',
      'travel': 'Travel',
      'sports': 'Sports',
      'spiritual': 'Spiritual',
      'status': 'Status',
      'illicit_relation': 'Illicit relation',
      'enemies': 'Enemies',
      'residence': 'Residence',
      'theft': 'Theft',
      'misc': 'Miscellaneous',
      'general_promise': 'General promise',
      'significators': 'Significators',
      'horary_general': 'Horary (general)',
      'retrograde': 'Retrograde planets',
      'marital_harmony': 'Marital harmony',
      'extramarital': 'Extramarital relation',
      'gain_through_spouse': 'Gain through spouse',
      'popularity': 'Popularity',
      'lost_article': 'Lost article',
      'delay': 'Delay',
      'suspension': 'Suspension',
      'return_home': 'Return home',
      'property_sale': 'Property sale',
      'eyesight': 'Eyesight',
      'publication': 'Publication',
      'spirituality': 'Spirituality',
      'news': 'News',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get kpEventSignificators => 'Event significators';

  @override
  String get kpExperimental => 'experimental';

  @override
  String get kpExperimentalTip =>
      'Experimental: these rules are a guide, and the timing they give is approximate. Check against the chart before relying on it.';

  @override
  String get kpFrom => 'From';

  @override
  String get kpHorary => 'Horary';

  @override
  String kpHoraryChart(int n) {
    return 'Horary chart, number $n';
  }

  @override
  String get kpHoraryError => 'Enter a whole number from 1 to 249';

  @override
  String kpHoraryMoment(String moment) {
    return 'Moment and place: $moment, chart place';
  }

  @override
  String get kpHoraryNumber => 'Horary number (1-249)';

  @override
  String get kpHouse => 'House';

  @override
  String get kpHouseSignificators => 'House significators, strongest first';

  @override
  String kpInStarOfRetro(String planet, String retro) {
    return 'in the star of $planet ($retro)';
  }

  @override
  String get kpLevel1 => '1 · In occupants\' stars';

  @override
  String get kpLevel2 => '2 · Occupants';

  @override
  String get kpLevel3 => '3 · In lord\'s star';

  @override
  String get kpLevel4 => '4 · Lord';

  @override
  String get kpLevel5 => '5 · Conjoined / aspecting';

  @override
  String get kpLevel5Toggle => 'Level 5';

  @override
  String get kpNeedAll => 'all houses';

  @override
  String get kpNeedAny => 'any house';

  @override
  String kpNeedIs(String need) {
    String _temp0 = intl.Intl.selectLogic(need, {
      'any': 'need any',
      'all': 'need all',
      'other': 'need $need',
    });
    return '$_temp0';
  }

  @override
  String get kpNeedLabel => 'Need';

  @override
  String get kpNeedRule => 'rule\'s own';

  @override
  String kpNeedsPlanet(String planet) {
    return 'KSK also asks for a link to $planet (not checked here).';
  }

  @override
  String get kpNegatingHouses => 'Negating houses';

  @override
  String get kpNoPeriods =>
      'No period in this span has all its lords among the significators.';

  @override
  String get kpNoRule => 'This author gives no cusp and houses for this event.';

  @override
  String get kpNodeAll => 'all';

  @override
  String get kpNodeRule => 'Node rule';

  @override
  String get kpNodeSign => 'sign';

  @override
  String get kpNone => 'none';

  @override
  String get kpPlanetSignifies => 'Houses signified by each planet';

  @override
  String get kpPlanets => 'Planets';

  @override
  String get kpPopular => 'popular';

  @override
  String kpPromiseOf(String event) {
    return 'Promise: $event';
  }

  @override
  String get kpRankByRp => 'Rank by ruling planets';

  @override
  String get kpRejected => 'Rejected';

  @override
  String get kpRetroDeniesHorary => 'denies in horary';

  @override
  String get kpRetroNatal => 'noted only in a natal chart';

  @override
  String get kpRpAtCursor => 'Ruling planets at the cursor';

  @override
  String get kpRpHits => 'RP hits';

  @override
  String get kpRpOrder => 'RP order';

  @override
  String get kpRule => 'Rule';

  @override
  String kpRulingAt(String moment) {
    return 'Ruling planets at $moment';
  }

  @override
  String get kpRulingStrongestFirst => 'Ruling, strongest first';

  @override
  String get kpSecondary => 'secondary';

  @override
  String get kpSignLord => 'Sign lord';

  @override
  String kpSignLordOf(String point) {
    return '$point sign lord';
  }

  @override
  String get kpSignified => 'signified';

  @override
  String get kpSignifiesHouses => 'Sub lord signifies houses';

  @override
  String get kpSources => 'Sources';

  @override
  String get kpSpan => 'Span';

  @override
  String kpStarLordOf(String point) {
    return '$point star lord';
  }

  @override
  String get kpStarRetroHorary => 'a yes becomes qualified in horary';

  @override
  String get kpSubSubLord => 'Sub-sub lord';

  @override
  String get kpSunriseAstronomical => 'astronomical';

  @override
  String get kpSunriseHindu => 'Hindu';

  @override
  String get kpSupportingHouses => 'Supporting houses';

  @override
  String get kpTabCusps => 'Cusps and planets';

  @override
  String get kpTabPromise => 'Promise and timing';

  @override
  String get kpTabRuling => 'Ruling planets';

  @override
  String get kpTabSignificators => 'Significators';

  @override
  String kpTimingFrom(String date) {
    return 'Timing from $date';
  }

  @override
  String get kpTo => 'To';

  @override
  String get kpToConfirm => 'to confirm';

  @override
  String kpUsesProfile(String ayanamsa) {
    return 'KP New $ayanamsa · Placidus · mean node';
  }

  @override
  String get kpVerdict => 'Verdict';

  @override
  String get kpVerdictNo => 'no';

  @override
  String get kpVerdictQualified => 'qualified';

  @override
  String get kpVerdictUnknown => 'unknown';

  @override
  String get kpVerdictYes => 'yes';

  @override
  String kpYears(int n) {
    return '$n years';
  }

  @override
  String get rulesAgrees => 'agrees';

  @override
  String get rulesAll => 'all';

  @override
  String get rulesAshtakoota => 'Ashtakoota';

  @override
  String get rulesAuspicious => 'auspicious (above 18)';

  @override
  String get rulesBride => 'Bride';

  @override
  String get rulesBroad => 'Broad';

  @override
  String get rulesBroadNote => 'Broad: fires in most charts.';

  @override
  String get rulesCancelNote =>
      'A cancellation removes the fault, not the points: the total is unchanged.';

  @override
  String get rulesCancelled => 'cancelled';

  @override
  String get rulesCatalogue => 'Catalogue';

  @override
  String get rulesCategory => 'Category';

  @override
  String get rulesChooseChart => 'choose a chart';

  @override
  String get rulesClassical => 'Classical';

  @override
  String get rulesCompleteNote =>
      'Complete: hides rules whose condition encodes only part of the classical rule.';

  @override
  String get rulesCompleteOnly => 'Complete only';

  @override
  String rulesDashaItem(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'dina': 'Dina',
      'gana': 'Gana',
      'mahendra': 'Mahendra',
      'stri_dirgha': 'Stri dirgha',
      'yoni': 'Yoni',
      'rasi': 'Rasi',
      'rasyadhipati': 'Rasyadhipati',
      'vasya': 'Vasya',
      'rajju': 'Rajju',
      'vedha': 'Vedha',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesDashakoota => 'Dashakoota (Kalaprakasika ch. XIII)';

  @override
  String rulesDashakootaResult(int n) {
    return '$n of 10 agree (5 needed).';
  }

  @override
  String get rulesDosha => 'dosha';

  @override
  String get rulesDoshaCancelled => 'dosha, cancelled';

  @override
  String get rulesDoshaCol => 'Dosha';

  @override
  String rulesDoshaOf(String koota) {
    return '$koota dosha';
  }

  @override
  String get rulesDoshas => 'Doshas and cancellations';

  @override
  String get rulesEnglishOnly =>
      'Hindi rule names and texts are draft translations of the English, not yet reviewed by an astrologer.';

  @override
  String get rulesFail => 'fail';

  @override
  String get rulesFault => 'fault';

  @override
  String get rulesFaultIgnored =>
      'fault (ignored: sign lords friendly or signs 7th apart)';

  @override
  String get rulesGroom => 'Groom';

  @override
  String rulesGroup(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'arishta': 'Arishta',
      'arishta_bhanga': 'Arishta bhanga',
      'auspicious': 'Auspicious',
      'chandra': 'Chandra',
      'chaturgraha': 'Four-planet',
      'daridra': 'Daridra',
      'dhana': 'Dhana',
      'dvigraha': 'Two-planet',
      'inauspicious': 'Inauspicious',
      'intellect': 'Intellect',
      'mahapurusha': 'Mahapurusha',
      'nabhasa': 'Nabhasa',
      'panchagraha': 'Five-planet',
      'parivartana': 'Parivartana',
      'pravrajya': 'Pravrajya',
      'raja': 'Raja',
      'royal_association': 'Royal association',
      'shadgraha': 'Six-planet',
      'surya': 'Surya',
      'trigraha': 'Three-planet',
      'viparita_raja': 'Viparita raja',
      'appearance': 'Appearance',
      'birth': 'Birth',
      'career': 'Career',
      'children': 'Children',
      'courage': 'Courage',
      'dharma': 'Dharma',
      'education': 'Education',
      'expenditure': 'Expenditure',
      'family': 'Family',
      'father': 'Father',
      'fortune': 'Fortune',
      'gains': 'Gains',
      'health': 'Health',
      'home': 'Home',
      'legal': 'Legal',
      'longevity': 'Longevity',
      'marriage': 'Marriage',
      'personality': 'Personality',
      'property': 'Property',
      'relations': 'Relations',
      'siblings': 'Siblings',
      'status': 'Status',
      'timing': 'Timing',
      'travel': 'Travel',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String rulesHouseN(int n) {
    return 'house $n';
  }

  @override
  String rulesHouses(String list) {
    return 'houses $list';
  }

  @override
  String get rulesInvolves => 'Involves';

  @override
  String rulesInvolving(String what) {
    return 'Rules involving $what';
  }

  @override
  String rulesKoota(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'varna': 'Varna',
      'vashya': 'Vashya',
      'tara': 'Tara',
      'yoni': 'Yoni',
      'graha_maitri': 'Graha maitri',
      'gana': 'Gana',
      'bhakoot': 'Bhakoot',
      'nadi': 'Nadi',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesKootaCol => 'Koota';

  @override
  String rulesKootaValue(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'shudra': 'Shudra',
      'vaishya': 'Vaishya',
      'kshatriya': 'Kshatriya',
      'brahmin': 'Brahmin',
      'horse': 'Horse',
      'buffalo': 'Buffalo',
      'lion': 'Lion',
      'elephant': 'Elephant',
      'sheep': 'Sheep',
      'monkey': 'Monkey',
      'mongoose': 'Mongoose',
      'serpent': 'Serpent',
      'deer': 'Deer',
      'dog': 'Dog',
      'cat': 'Cat',
      'rat': 'Rat',
      'tiger': 'Tiger',
      'cow': 'Cow',
      'deva': 'Deva',
      'manushya': 'Manushya',
      'rakshasa': 'Rakshasa',
      'adi': 'Adi',
      'madhya': 'Madhya',
      'antya': 'Antya',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesManglik => 'Manglik (Brihat Parashara Hora Shastra 80.47)';

  @override
  String get rulesManglikBoth =>
      'both have it: cancelled (Brihat Parashara Hora Shastra 80.49)';

  @override
  String get rulesManglikNeither => 'neither has it';

  @override
  String rulesManglikNo(int house) {
    return 'no (Mars in house $house)';
  }

  @override
  String get rulesManglikNoMars => 'no Mars in chart';

  @override
  String get rulesManglikOne => 'only one has it: Manglik dosha';

  @override
  String rulesManglikRelieved(int house, String planets) {
    return 'relieved (Mars in house $house; $planets aspect or join it)';
  }

  @override
  String get rulesManglikVariant => 'Variant (Mars in 4, 7, 8, 12 only)';

  @override
  String rulesManglikYes(int house) {
    return 'yes (Mars in house $house, no benefic relief)';
  }

  @override
  String get rulesMatchWith => 'Match with';

  @override
  String get rulesMax => 'Max';

  @override
  String rulesNeeds(String what) {
    return 'needs $what (not available yet)';
  }

  @override
  String get rulesNo => 'no';

  @override
  String get rulesNoMatch => 'No rules match these filters.';

  @override
  String get rulesNoRuling => 'no ruling';

  @override
  String get rulesNonClassical => 'Non-classical';

  @override
  String get rulesNone => 'None.';

  @override
  String get rulesNoneInvolve => 'No rule present in this chart involves it.';

  @override
  String get rulesNotAuspicious => 'not auspicious (18 or less)';

  @override
  String get rulesNotCancelled => 'not cancelled';

  @override
  String get rulesNotPresent => 'not present';

  @override
  String get rulesNoteAuspiciousPada =>
      'Same star and sign, different pada: auspicious (Muhurta Chintamani 6.36)';

  @override
  String get rulesNoteBhakootNadi =>
      'Bhakoot dosha cannot be cancelled: same nadi (Muhurta Chintamani 6.32)';

  @override
  String get rulesNoteCondemnedPada =>
      'Same star, sign and pada: condemned (Muhurta Martanda, vivaha 6)';

  @override
  String get rulesNoteTara1019 =>
      '10th/19th star with a bad bhakoot is forbidden (Piyushadhara commentary on Muhurta Chintamani 6.24)';

  @override
  String get rulesPartial => 'partly checked';

  @override
  String get rulesPass => 'pass';

  @override
  String get rulesPoints => 'Points';

  @override
  String get rulesPresent => 'present';

  @override
  String rulesPresentCounts(int yogas, int readings) {
    return '$yogas yogas, $readings readings present';
  }

  @override
  String get rulesPrimary => 'Primary';

  @override
  String get rulesReadings => 'Readings';

  @override
  String get rulesResult => 'Result';

  @override
  String get rulesSearch => 'Search name, text or source';

  @override
  String get rulesSecondary => 'Secondary';

  @override
  String get rulesSensitive => 'Sensitive';

  @override
  String get rulesSensitiveNote =>
      'Sensitive: death, longevity, widowhood, morality, family loss; left out of client reports unless ticked.';

  @override
  String rulesShown(int shown, int total) {
    return '$shown of $total shown';
  }

  @override
  String get rulesSourceBook => 'Source';

  @override
  String get rulesSources => 'Sources';

  @override
  String get rulesSwap => 'Swap';

  @override
  String get rulesToConfirm => 'to confirm';

  @override
  String get rulesTopic => 'Topic';

  @override
  String get rulesTotal => 'Total';

  @override
  String get rulesTotalMc => 'Total gunas';

  @override
  String get rulesUnverified => 'unverified';

  @override
  String get rulesVashyaNote =>
      'Source: Muhurta Chintamani 6.21-34 (vashya 6.23, with Kalaprakasika p.75 where it leaves it to usage; yoni 6.25-26). Popular apps use modern vashya and yoni tables, so their totals can differ.';

  @override
  String get rulesVerdict => 'Verdict';

  @override
  String get rulesVerifiedNote =>
      'Verified: condition checked against a primary verse.';

  @override
  String get rulesVerifiedOnly => 'Verified only';

  @override
  String get rulesWhyGoodBhakoot => 'good bhakoot';

  @override
  String get rulesWhyNavamsaLords => 'navamsa lords friends';

  @override
  String get rulesWhyNavamsaLordsUnchecked =>
      'navamsa lords friends (their strength not checked)';

  @override
  String get rulesWhyOneLord => 'one lord';

  @override
  String get rulesWhySameSign => 'same sign, different star';

  @override
  String get rulesWhySameStar => 'same star, different sign';

  @override
  String get rulesWhySignLords => 'sign lords friends';

  @override
  String get rulesWhyTara => 'tara good both ways';

  @override
  String get rulesWhyVashya => 'bride\'s sign vashya to groom\'s';

  @override
  String get rulesYes => 'yes';

  @override
  String get rulesDraftTranslation => 'draft translation';

  @override
  String get strengthAfterReduction => 'After reduction';

  @override
  String strengthArudha(String n) {
    return 'Arudha of house $n';
  }

  @override
  String get strengthArudhaLagna => 'Arudha lagna';

  @override
  String get strengthAspects => 'Aspects';

  @override
  String get strengthAyana => 'Ayana';

  @override
  String strengthBavChart(String planet) {
    return 'BAV of $planet';
  }

  @override
  String get strengthBeforeReduction => 'Before reduction';

  @override
  String get strengthBhavaBala => 'Bhava bala';

  @override
  String get strengthBhavaLagna => 'Bhava lagna';

  @override
  String get strengthBindus => 'Bindus (BAV and SAV)';

  @override
  String strengthBindusIn(int n, String sign) {
    return '$n bindus in $sign';
  }

  @override
  String strengthBirthPeriod(String period) {
    return 'Birth period: $period';
  }

  @override
  String get strengthCharaCount => 'Chara count';

  @override
  String get strengthCharaCycles => 'Chara cycles';

  @override
  String get strengthCharaDasha => 'Chara dasha (year of 365.2422 days)';

  @override
  String get strengthCharaKarakas => 'Chara karakas';

  @override
  String get strengthCheshta => 'Cheshta';

  @override
  String get strengthCheshtaRasmi => 'Cheshta rasmi';

  @override
  String get strengthCoLords => 'Co-lords used';

  @override
  String get strengthContributor => 'Contributor';

  @override
  String get strengthDasavarga => 'Dasavarga';

  @override
  String get strengthDay => 'day';

  @override
  String get strengthDeclination => 'Declination';

  @override
  String get strengthDig => 'Dig';

  @override
  String get strengthDignity => 'Dignity';

  @override
  String get strengthDoubleSunAyana => 'Double Sun ayana';

  @override
  String get strengthDrekkana => 'Drekkana';

  @override
  String get strengthDrik => 'Drik';

  @override
  String get strengthFromAries => 'From Aries';

  @override
  String get strengthGhatikaLagna => 'Ghatika lagna';

  @override
  String get strengthGrade => 'Grade';

  @override
  String get strengthGradeAdv => 'adverse';

  @override
  String get strengthGradeFav => 'favourable';

  @override
  String get strengthGradeMed => 'medium';

  @override
  String get strengthGrahaPinda => 'Graha pinda';

  @override
  String get strengthHoraLagna => 'Hora lagna';

  @override
  String get strengthHouse => 'House';

  @override
  String get strengthInclusive => 'Inclusive';

  @override
  String get strengthIshta => 'Ishta';

  @override
  String get strengthIshtaKashta => 'Ishta / kashta';

  @override
  String get strengthKala => 'Kala';

  @override
  String get strengthKalaParts => 'Kala parts';

  @override
  String get strengthKaraka => 'Karaka';

  @override
  String get strengthKarakamsa => 'Karakamsa (navamsa sign of the atmakaraka)';

  @override
  String get strengthKarakas => 'Karakas';

  @override
  String get strengthKashta => 'Kashta';

  @override
  String get strengthKendradi => 'Kendradi';

  @override
  String get strengthLongitude => 'Longitude';

  @override
  String get strengthLord => 'Lord';

  @override
  String get strengthLordNotSign => 'This scheme gives a lord, not a sign:';

  @override
  String get strengthMadhya => 'Madhya';

  @override
  String get strengthMinusOne => 'Minus one';

  @override
  String get strengthModeGrid => 'Grid';

  @override
  String get strengthModeSingle => 'Single';

  @override
  String get strengthModeTable => 'Table';

  @override
  String get strengthModern => 'Modern';

  @override
  String get strengthNaisargika => 'Naisargika';

  @override
  String get strengthNathonnata => 'Nathonnata';

  @override
  String get strengthNextVarga => 'Next varga (Right arrow)';

  @override
  String get strengthNight => 'night';

  @override
  String strengthNoEffect(String options) {
    return 'No effect on this chart: $options.';
  }

  @override
  String get strengthOjayugma => 'Ojayugma';

  @override
  String get strengthPadaSigns => 'Arudha padas';

  @override
  String get strengthPadas => 'Arudha padas and upapada';

  @override
  String get strengthPaksha => 'Paksha';

  @override
  String get strengthParivritti => 'Parivritti';

  @override
  String get strengthPart => 'Part';

  @override
  String get strengthPindas => 'Pindas (after shodhana)';

  @override
  String get strengthPlanet => 'Planet';

  @override
  String get strengthPrevVarga => 'Previous varga (Left arrow)';

  @override
  String get strengthPurposeD1 => 'body';

  @override
  String get strengthPurposeD10 => 'career';

  @override
  String get strengthPurposeD12 => 'parents';

  @override
  String get strengthPurposeD16 => 'vehicles';

  @override
  String get strengthPurposeD2 => 'wealth';

  @override
  String get strengthPurposeD20 => 'worship';

  @override
  String get strengthPurposeD24 => 'learning';

  @override
  String get strengthPurposeD27 => 'strength';

  @override
  String get strengthPurposeD3 => 'siblings';

  @override
  String get strengthPurposeD30 => 'misfortune';

  @override
  String get strengthPurposeD4 => 'property';

  @override
  String get strengthPurposeD40 => 'maternal line';

  @override
  String get strengthPurposeD45 => 'paternal line';

  @override
  String get strengthPurposeD60 => 'past deeds';

  @override
  String get strengthPurposeD7 => 'children';

  @override
  String get strengthPurposeD9 => 'spouse';

  @override
  String get strengthRamanRule12 => 'Raman rule 12';

  @override
  String get strengthRank => 'Rank';

  @override
  String get strengthRasiDrishti => 'Rasi drishti';

  @override
  String get strengthRasiPinda => 'Rasi pinda';

  @override
  String get strengthRatio => 'Ratio';

  @override
  String get strengthRequired => 'Required';

  @override
  String get strengthRupas => 'Rupas';

  @override
  String get strengthSaptavargaja => 'Saptavargaja';

  @override
  String get strengthSavChart => 'SAV chart (bindus per sign)';

  @override
  String get strengthSavNote =>
      'Grade: favourable > 30, medium 25-30, adverse < 25 (SAV, Brihat Parashara Hora Shastra 72.3-5). SAV excludes the lagna row.';

  @override
  String get strengthSevenRahuOnTie => '7, Rahu on a tie';

  @override
  String get strengthShadbala => 'Shadbala';

  @override
  String get strengthShadbalaNote =>
      'Virupas; 60 virupas = 1 rupa. Required minimum from Brihat Parashara Hora Shastra 27.32-33.';

  @override
  String get strengthShadvarga => 'Shadvarga';

  @override
  String get strengthShodasavarga => 'Shodasavarga';

  @override
  String get strengthShow => 'Show';

  @override
  String get strengthSpecialLagnas => 'Special lagnas';

  @override
  String get strengthSthana => 'Sthana';

  @override
  String get strengthSthanaParts => 'Sthana parts';

  @override
  String get strengthStrong => 'strong';

  @override
  String get strengthSuryaSiddhanta => 'Surya Siddhanta';

  @override
  String get strengthTable => 'Table';

  @override
  String get strengthTotal => 'Total';

  @override
  String get strengthTotalVirupas => 'Total (virupas)';

  @override
  String get strengthTribhaga => 'Tribhaga';

  @override
  String get strengthUchcha => 'Uchcha';

  @override
  String get strengthUchchaRasmi => 'Uchcha rasmi';

  @override
  String get strengthUnfilled => 'unfilled (tie above)';

  @override
  String get strengthUnknown => '?';

  @override
  String get strengthUpagraha => 'Upagraha';

  @override
  String get strengthUpagrahas => 'Upagrahas';

  @override
  String get strengthUpapada => 'Upapada';

  @override
  String get strengthUpapadaA12 => '12th pada';

  @override
  String get strengthUpapadaOddEven => 'Odd/even lagna';

  @override
  String get strengthVargaKeys =>
      'Type a varga number, or use Left/Right arrow, to switch.';

  @override
  String get strengthVerdict => 'Verdict';

  @override
  String get strengthVerse => 'Verse';

  @override
  String get strengthVimshopaka => 'Vimshopaka';

  @override
  String get strengthVimshopakaNote => 'Vimshopaka bala out of 20.';

  @override
  String get strengthVmdh => 'Varsha-masa-dina-hora';

  @override
  String get strengthWarNotApplied => 'Planetary war: not applied.';

  @override
  String get strengthWeak => 'weak';

  @override
  String get strengthYears => 'Years';

  @override
  String get strengthYogaPinda => 'Yoga pinda';

  @override
  String get timeAbhijit => 'Abhijit';

  @override
  String get timeAdhika => 'adhika';

  @override
  String get timeAmanta => 'Amanta';

  @override
  String get timeAshtamaShani => 'Ashtama Shani (8th)';

  @override
  String get timeAt => 'Date and time';

  @override
  String get timeAvTable => 'Table';

  @override
  String get timeBalance => 'Balance';

  @override
  String get timeBalanceAtBirth => 'Balance at birth';

  @override
  String timeBalanceValue(String lord, String years, String method) {
    return '$lord $years ($method)';
  }

  @override
  String get timeBav => 'BAV';

  @override
  String get timeBrihatJataka => 'Brihat Jataka';

  @override
  String get timeByLongitude => 'by longitude';

  @override
  String get timeByTime => 'by time';

  @override
  String timeChakraDetail(String segment) {
    return 'Born in the $segment part';
  }

  @override
  String get timeCharaDetail => 'Two cycles from birth; count rule: minus one';

  @override
  String get timeCollapsed => 'collapsed';

  @override
  String timeDashaTitle(String system) {
    return '$system dasha';
  }

  @override
  String get timeDay => 'Day';

  @override
  String get timeDayNote =>
      'The Hindu day runs from sunrise to the next sunrise.';

  @override
  String timeDaysShort(String n) {
    return '$n d';
  }

  @override
  String get timeEighths => 'Eighths of day and night';

  @override
  String get timeEnd => 'End';

  @override
  String get timeEnds => 'Ends';

  @override
  String get timeEnters => 'Enters';

  @override
  String timeEntersAt(String body, String sign, String at) {
    return '$body enters $sign $at';
  }

  @override
  String get timeExpanded => 'expanded';

  @override
  String get timeFavourable => 'Favourable';

  @override
  String get timeFromLagna => 'From lagna';

  @override
  String get timeFromMoon => 'From Moon';

  @override
  String timeFromTo(String start, String end) {
    return '$start to $end';
  }

  @override
  String get timeGochara => 'Gochara';

  @override
  String get timeGulikaKalam => 'Gulika kalam';

  @override
  String timeKalaDetail(String segment, String ghatis, String unit) {
    return 'Born in the $segment part, $ghatis ghatis in; unit $unit years';
  }

  @override
  String timeKalachakraDetail(String group, String pada, String years) {
    return '$group group, pada $pada, full span $years years';
  }

  @override
  String get timeKalas => 'Inauspicious periods';

  @override
  String get timeKantakaShani => 'Kantaka Shani (4th, 7th, 10th)';

  @override
  String get timeLength => 'Length';

  @override
  String get timeLimb => 'Limb';

  @override
  String get timeLimbs => 'Five limbs';

  @override
  String get timeLord => 'Lord';

  @override
  String get timeMonth => 'Month';

  @override
  String get timeNatalTransit => 'Natal + transit';

  @override
  String get timeNextBegins => 'Next begins';

  @override
  String get timeNextSignChanges => 'Next sign changes';

  @override
  String get timeNextSunrise => 'Next sunrise';

  @override
  String get timeNight => 'Night';

  @override
  String get timeNo => 'no';

  @override
  String get timeNowMark => '▲ now';

  @override
  String get timeObstructed => 'Favourable, blocked by vedha';

  @override
  String get timeOutsideCycle => 'outside this cycle';

  @override
  String get timePeriod => 'Period';

  @override
  String get timePhaladeepika => 'Phaladeepika';

  @override
  String get timePurnimanta => 'Purnimanta';

  @override
  String get timeRahuKalam => 'Rahu kalam';

  @override
  String get timeRelieved => 'Unfavourable, eased by vedha';

  @override
  String get timeRunning => 'Running';

  @override
  String get timeRunningNow => 'running now';

  @override
  String get timeSadeSati => 'Sade Sati';

  @override
  String get timeSadeSati1 => 'yes, 1st phase (12th from Moon)';

  @override
  String get timeSadeSati2 => 'yes, 2nd phase (over the Moon)';

  @override
  String get timeSadeSati3 => 'yes, 3rd phase (2nd from Moon)';

  @override
  String get timeSadeSatiNo => 'no';

  @override
  String get timeSamvatsara => 'Samvatsara';

  @override
  String timeSamvatsaraValue(String name, String saka) {
    return '$name, Saka $saka expired';
  }

  @override
  String get timeSaturnConvention =>
      'The names and groupings are popular; the house results are classical (Phaladeepika 26).';

  @override
  String get timeSaturnFromMoon => 'Saturn from the Moon';

  @override
  String get timeSav => 'SAV';

  @override
  String get timeSegKhanda => 'khanda';

  @override
  String get timeSegMugdha => 'mugdha';

  @override
  String get timeSegPurna => 'purna';

  @override
  String get timeSegSudha => 'sudha';

  @override
  String get timeSetToEnd => 'Set time to end';

  @override
  String get timeSetToStart => 'Set time to start';

  @override
  String get timeStart => 'Start';

  @override
  String get timeStartRule => 'Start';

  @override
  String get timeSunriseAstronomical => 'Astronomical (upper limb)';

  @override
  String get timeSunriseCrc =>
      'Calendar Reform Committee (disc centre, refraction)';

  @override
  String get timeSunriseHindu => 'Hindu (disc centre)';

  @override
  String get timeSystem => 'System';

  @override
  String get timeTithi => 'Tithi';

  @override
  String get timeUnfavourable => 'Unfavourable';

  @override
  String get timeUntil => 'Until';

  @override
  String get timeVara => 'Vara';

  @override
  String timeVaraValue(String vara, String lord) {
    return '$vara (lord $lord)';
  }

  @override
  String get timeVedha => 'Vedha';

  @override
  String timeVedhaBy(int house, String by) {
    return 'house $house by $by';
  }

  @override
  String timeVedhaClear(int house) {
    return 'house $house, clear';
  }

  @override
  String get timeVerdict => 'Verdict';

  @override
  String get timeYamagandam => 'Yamagandam';

  @override
  String timeYearDays(String days) {
    return '$days days';
  }

  @override
  String get timeYearSaura => 'Saura 365.2422';

  @override
  String get timeYearSavana => 'Savana 360';

  @override
  String get timeYearSidereal => 'Sidereal 365.25636';

  @override
  String get timeYearSolarReturn => 'Solar return';

  @override
  String get timeYearTithi => 'Tithi year';

  @override
  String get timeYes => 'yes';

  @override
  String get shellAction => 'Action';

  @override
  String get shellAddBelow => 'Add a pane below';

  @override
  String get shellAddPane => 'Add pane';

  @override
  String get shellBalance => 'balance at birth';

  @override
  String get shellChooseChart => 'choose a chart';

  @override
  String get shellCompare => 'Compare';

  @override
  String get shellCoordinates => 'Coordinates';

  @override
  String get shellCycleStyle => 'Chart style: next (North, South, East)';

  @override
  String get shellDelta => 'B − A';

  @override
  String get shellDerivation => 'Derived from';

  @override
  String get shellDifferences => 'Positions and dasha';

  @override
  String get shellDifferencesOnly => 'Differences only';

  @override
  String get shellDone => 'Done';

  @override
  String get shellEditLayout => 'Edit layout';

  @override
  String get shellEnd => 'End';

  @override
  String get shellExitMode =>
      'Leave Present mode, layout editing or the Inspector';

  @override
  String get shellExitPresent => 'Exit';

  @override
  String get shellFixedLahiri => 'Lahiri · mean node · whole-sign houses';

  @override
  String get shellGradeHint =>
      'Birth-time rectification grade (AA, A, B, C, DD) and its uncertainty';

  @override
  String get shellHouse => 'House';

  @override
  String get shellHousesWholeSign => 'whole sign';

  @override
  String get shellInspector => 'Inspector';

  @override
  String get shellInspectorEmpty =>
      'Select a planet, house or dasha period to see its details and sources.';

  @override
  String get shellKey => 'Key';

  @override
  String get shellKeyFacts => 'Key facts';

  @override
  String get shellLevel => 'Level';

  @override
  String get shellLongitude => 'Longitude';

  @override
  String get shellLord => 'Lord';

  @override
  String get shellMatchWith => 'Match with';

  @override
  String get shellMinutes => 'min';

  @override
  String get shellMoveLeft => 'Move left';

  @override
  String get shellMoveRight => 'Move right';

  @override
  String get shellNarrower => 'Narrower';

  @override
  String get shellNextValue => 'next value';

  @override
  String get shellNoRules => 'No rule present in this chart involves it.';

  @override
  String get shellNodeMean => 'mean';

  @override
  String get shellNodeTrue => 'true';

  @override
  String get shellOccupants => 'Occupants';

  @override
  String get shellOptionsUsed => 'Options used';

  @override
  String get shellOverlay => 'Overlay (bi-wheel)';

  @override
  String get shellPeriods => 'periods';

  @override
  String get shellPresent => 'Present';

  @override
  String get shellRemovePane => 'Remove pane';

  @override
  String get shellReopenSession => 'Reopen last session';

  @override
  String get shellResetLayout => 'Reset layout';

  @override
  String get shellRulesPresent => 'Rules present';

  @override
  String get shellRunningDasha => 'Running dasha';

  @override
  String get shellSource => 'Source';

  @override
  String get shellSourceEphemeris =>
      'Swiss Ephemeris (sidereal, the profile\'s ayanamsa); star and sub lords: KP table';

  @override
  String get shellStart => 'Start';

  @override
  String get shellStepLarger => 'Larger time step';

  @override
  String get shellStepSmaller => 'Smaller time step';

  @override
  String get shellTithi => 'Tithi';

  @override
  String get shellTransitPositions => 'Transit positions';

  @override
  String shellUntil(String date) {
    return 'to $date';
  }

  @override
  String get shellWeekday => 'Weekday';

  @override
  String get shellWider => 'Wider';

  @override
  String get shellYearSaura => 'Saura 365.2422';

  @override
  String get shellYearSavana => 'Savana 360';

  @override
  String get shellYearSidereal => 'sidereal 365.25636';

  @override
  String get shellAyanamsaKpNew => 'KP New';

  @override
  String get shellAyanamsaKpOld => 'KP Old';

  @override
  String get shellAyanamsaLahiri => 'Lahiri';

  @override
  String get shellAyanamsaRaman => 'Raman';

  @override
  String get shellHousesPlacidus => 'Placidus';

  @override
  String get shellHousesSripati => 'Sripati';

  @override
  String shellKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'horary': 'Horary (chart for now)',
      'transit': 'Transit',
      'other': '$kind',
    });
    return '$_temp0';
  }

  @override
  String get shellProfileKp => 'KP';

  @override
  String get shellProfileParashari => 'Parashari-Lahiri';

  @override
  String get shellSunriseAstronomical => 'astronomical';

  @override
  String get shellSunriseCrc => 'CRC';

  @override
  String get shellSunriseHindu => 'Hindu (disc centre)';

  @override
  String shellZoneRule(String rule) {
    String _temp0 = intl.Intl.selectLogic(rule, {
      'iana': 'time zone database',
      'lmt': 'local mean time of the place',
      'manual': 'entered by hand',
      'other': 'historical local rule',
    });
    return '$_temp0';
  }

  @override
  String get uiDetails => 'Details';

  @override
  String get uiErrorCompute => 'Couldn\'t compute this for the chart.';

  @override
  String uiSpan(int y, int m, int d) {
    return '$y y $m m $d d';
  }

  @override
  String shellTzFold(String when) {
    return '$when occurs twice on the clock here (clocks were set back): choose a reading below.';
  }

  @override
  String shellTzGap(String when) {
    return '$when never showed on the clock here (clocks were set forward): choose a reading below.';
  }

  @override
  String get shellTzLmt =>
      'Before standard time here: the place\'s local mean time is used; the other reading is the zone city\'s mean time.';

  @override
  String get shellTzNearChange =>
      'Within 3 hours of a clock change whose exact hour is not well recorded: check the other readings.';

  @override
  String get shellPlanetColours => 'Planet colours';

  @override
  String get frameBirthData => 'Birth data';

  @override
  String get frameRecent => 'Recent';

  @override
  String get frameSearch => 'Search';

  @override
  String get frameNewLive => 'New chart · live preview';

  @override
  String get frameEditLive => 'Edit birth data · live';

  @override
  String get framePreview => 'Preview · not saved';

  @override
  String get frameSaveOpen => 'Save & open';

  @override
  String get frameQuick => 'Quick';

  @override
  String get frameQuickHint => 'e.g. name, date, time, place, then Enter';

  @override
  String frameEg(String value) {
    return 'e.g. $value';
  }

  @override
  String get frameMore => 'More: accuracy, profile, folder, notes';

  @override
  String frameNowAt(String place) {
    return 'Now · $place';
  }

  @override
  String get frameUntitled => 'Untitled';

  @override
  String frameChanges(String list) {
    return 'Changes: $list';
  }

  @override
  String get frameNoChanges => 'No change to lagna, Moon or dasha';

  @override
  String get frameChangedHere => 'changed for this chart';

  @override
  String frameSetFor(String setting, String value) {
    return '$setting: $value, for this chart';
  }

  @override
  String get frameUndo => 'Undo';

  @override
  String frameSameAsLast(String place) {
    return 'Same as last: $place';
  }

  @override
  String get frameHomePlace => 'Home place';

  @override
  String get frameHomeHelp =>
      'The app opens on the chart for now at this place. Change it any time from ⚙.';

  @override
  String get frameSetHome => 'Set home place…';

  @override
  String get frameHomeNotSet => 'home place not set';

  @override
  String get frameDisplay => 'Display and language';

  @override
  String get frameLayoutButton => 'Layout';

  @override
  String get frameStyle => 'Style';

  @override
  String get frameTime => 'Time';

  @override
  String get frameYear => 'Year';

  @override
  String get shellAvakhada => 'Avakhada';

  @override
  String get shellBirth => 'Birth';

  @override
  String get shellColC => 'C';

  @override
  String get shellColH => 'H';

  @override
  String get shellColNl => 'NL';

  @override
  String get shellColPa => 'Pa';

  @override
  String get shellColPl => 'Pl';

  @override
  String get shellColR => 'R';

  @override
  String get shellColSl => 'SL';

  @override
  String shellDaysLeft(int n, String lord, String level) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0 left in $lord $level';
  }

  @override
  String get shellFewerLevels => 'Fewer levels';

  @override
  String get shellGana => 'Gana';

  @override
  String get shellJumpToNow => 'Jump to now';

  @override
  String get shellMoreLevels => 'More levels';

  @override
  String get shellNadi => 'Nadi';

  @override
  String get shellNakshatraLord => 'Nak. lord';

  @override
  String get shellNameSyllable => 'Name letter';

  @override
  String get shellPaya => 'Paya';

  @override
  String shellPeriodsIn(String sub, String lord, String level) {
    return '$sub in $lord $level';
  }

  @override
  String get shellPlanets => 'Planets';

  @override
  String get shellRasiLord => 'Rasi lord';

  @override
  String get shellTatva => 'Tatva';

  @override
  String get shellVarna => 'Varna';

  @override
  String get shellVashya => 'Vashya';

  @override
  String get shellYoni => 'Yoni';

  @override
  String get shellYunja => 'Yunja';

  @override
  String get uiChangePanel => 'change panel';

  @override
  String get uiFindPanel => 'Find a panel: D9, नवांश, dasha…';

  @override
  String get uiNext => 'Next';

  @override
  String get uiPanelMenu => 'Panel menu';

  @override
  String get uiPrevious => 'Previous';

  @override
  String get matchPickPartner =>
      'Pick the partner\'s chart, or make a new one, to see the Ashtakoota score out of 36, the doshas and Manglik.';

  @override
  String get shellToggleRail => 'Show or hide the sidebar';

  @override
  String get shellKpFixed =>
      'KP uses Placidus houses and its own ayanamsa: KP New unless changed in the KP view\'s settings';

  @override
  String get flowRepeated => 'Repeated';

  @override
  String get flowRepeatedInImport =>
      'Also earlier in this import (same name and birth time); unticked';

  @override
  String get flowSharePdf => 'Share PDF';

  @override
  String reportModel(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'brief': 'Client brief',
      'technical': 'Full technical',
      'kp': 'KP',
      'match': 'Match',
      'traditional': 'Traditional kundli',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportModelLabel => 'Model';

  @override
  String reportPage(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'cover': 'Cover',
      'birth': 'Birth particulars',
      'charts': 'Lagna + Navamsa',
      'chandra': 'Chandra kundli',
      'bhava_chalit': 'Bhava Chalit',
      'positions': 'Graha spasht',
      'positions_lords': 'Positions with lords',
      'avakhada': 'Avakhada chakra',
      'panchang': 'Panchang at birth',
      'vargas': 'Shodashvarga (16)',
      'shadbala': 'Shadbala',
      'ashtakavarga': 'Ashtakavarga',
      'dasha_current': 'Running dasha',
      'dasha_table': 'Vimshottari (2 levels)',
      'kp': 'KP cusps and significators',
      'transit': 'Transits today',
      'yogas_key': 'Key yogas',
      'yogas': 'All yogas with sources',
      'phal': 'Readings (phal)',
      'explain': 'Understand the kundli',
      'match': 'Match (Ashtakoota)',
      'notes': 'Notes',
      'provenance': 'How it was computed',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportPages => 'Pages';

  @override
  String get reportPaper => 'Paper';

  @override
  String reportPaperName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'a4': 'A4',
      'us_letter': 'Letter',
      'a5': 'A5',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportTheme => 'Theme';

  @override
  String reportThemeName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'plain': 'Plain',
      'traditional': 'Traditional',
      'saffron': 'Saffron',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportColour => 'Colour';

  @override
  String get reportBw => 'Black and white';

  @override
  String get reportFamily => 'Family details';

  @override
  String get reportFather => 'Father';

  @override
  String get reportMother => 'Mother';

  @override
  String get reportGotra => 'Gotra';

  @override
  String get reportPartner => 'Partner for the match page';

  @override
  String get reportPartnerNeeded =>
      'Choose the partner\'s chart to print the match page.';

  @override
  String get reportPrint => 'Print';

  @override
  String get reportShare => 'Share';

  @override
  String get reportPrintOpened =>
      'Opened in the system PDF viewer; print from there.';

  @override
  String get chartLabels => 'Chart and table labels';

  @override
  String get chartLabelsUi => 'As the UI';

  @override
  String get chartLabelsEn => 'English';

  @override
  String get chartLabelsHi => 'देवनागरी';

  @override
  String get matchComputing => 'Computing the match…';

  @override
  String get shellAspectedBy => 'Aspected by';

  @override
  String get shellAspectsGiven => 'Aspects houses';

  @override
  String get shellHitAspect => 'aspect';

  @override
  String get shellHitIn => 'in the sign';

  @override
  String shellHitsIntro(String sign) {
    return 'Mars, Jupiter, Saturn, Rahu and Ketu in $sign or aspecting it, next 12 months';
  }

  @override
  String get shellNoHits => 'None in the next 12 months.';

  @override
  String get shellTabFacts => 'Facts';

  @override
  String get shellTabHits => 'Hits';

  @override
  String get shellTabStrength => 'Strength';

  @override
  String get shellYearSauraShort => 'Saura';

  @override
  String get shellYearSavanaShort => 'Savana';

  @override
  String get shellYearSiderealShort => 'Sidereal';

  @override
  String get mobileSwapCharts =>
      'Switch between the birth chart and its transits';

  @override
  String get kpRpNow => 'Ruling planets for now';

  @override
  String get kpTabOverview => 'Chart, significators and ruling planets';

  @override
  String get strengthLordCells =>
      'Brihat Parashara Hora Shastra gives this varga as lords, not signs: one cell per lord, holding the bodies in its part';

  @override
  String get timeDashaTimeline => 'Dasha timeline';

  @override
  String get timeSecondSystem => 'Second system';

  @override
  String get timeTimelineHint =>
      'Click a date to move the time cursor there; the transit chart follows it.';

  @override
  String get step1s => '1 s';

  @override
  String get step10min => '10 min';

  @override
  String get step1w => '1 week';

  @override
  String get stepLagnaNavamsa => 'Lagna navamsa';

  @override
  String get stepLagnaRashi => 'Lagna rashi';

  @override
  String get stepMoonNakshatra => 'Moon nakshatra';

  @override
  String stepIngress(String planet) {
    return '$planet ingress';
  }

  @override
  String get stepDasha => 'Dasha boundary';

  @override
  String get stepNone => 'No such change within 3 years';

  @override
  String get timePlay => 'Play';

  @override
  String get timePause => 'Pause';

  @override
  String get timeLive => 'Live';

  @override
  String get timeGoToDate => 'Go to date';

  @override
  String get timeGoToDateHint => 'DD-MM-YYYY HH:MM';

  @override
  String get timeDateInvalid => 'Type the date as DD-MM-YYYY HH:MM';

  @override
  String get timeGo => 'Go';

  @override
  String get timeMoving => 'Moving';

  @override
  String get timeMovingBirth => 'Birth (rectify)';

  @override
  String get timeRectify => 'Rectify birth time';

  @override
  String rectifyBanner(String time, String delta) {
    return 'Rectifying: $time ($delta), not saved';
  }

  @override
  String get rectifySave => 'Save time';

  @override
  String get rectifyDiscard => 'Discard';

  @override
  String get rectifyHints => 'Hints';

  @override
  String get rectifyHintsTitle => 'Rectification hints';

  @override
  String get rectifyHintsNote =>
      'When lagna, navamsa lagna, Moon pada and antardasha change near the birth time. Step to one, then check the chart; the birth time is kept only when you press Save time.';

  @override
  String get rectifyWindow => 'Window';

  @override
  String rectifyWindowValue(String n) {
    return '±$n min';
  }

  @override
  String rectifyNone(String n) {
    return 'No change within ±$n min';
  }

  @override
  String get rectifyStepTo => 'Step to it';

  @override
  String rectifyKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'lagna_sign': 'Lagna',
      'd9_lagna': 'Navamsa lagna',
      'moon_pada': 'Moon pada',
      'antardasha': 'Antardasha',
      'other': '$kind',
    });
    return '$_temp0';
  }

  @override
  String get rectifyFactor => 'Factor';

  @override
  String get rectifyChange => 'Change';

  @override
  String get rectifyAt => 'At';

  @override
  String get timeHoras => 'Horas';

  @override
  String get timeHoraLord => 'Lord';

  @override
  String get timeMoonrise => 'Moonrise';

  @override
  String get timeMoonset => 'Moonset';

  @override
  String get timeNoneThatDay => 'none this day';

  @override
  String get timeTaraBala => 'Tara bala';

  @override
  String get timeChandraBala => 'Chandra bala';

  @override
  String timeTaraName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'janma': 'Janma',
      'sampat': 'Sampat',
      'vipat': 'Vipat',
      'kshema': 'Kshema',
      'pratyari': 'Pratyari',
      'sadhaka': 'Sadhaka',
      'vadha': 'Vadha',
      'maitra': 'Maitra',
      'atimaitra': 'Atimaitra',
      'other': '$name',
    });
    return '$_temp0';
  }

  @override
  String timeBalaVerdict(String v) {
    String _temp0 = intl.Intl.selectLogic(v, {
      'good': 'good',
      'bad': 'bad',
      'mixed': 'mixed',
      'other': '$v',
    });
    return '$_temp0';
  }

  @override
  String timeTaraValue(String name, String n, String round, String verdict) {
    return '$name ($n of 9, round $round): $verdict';
  }

  @override
  String timeChandraValue(String house, String verdict) {
    return 'house $house from the natal Moon: $verdict';
  }

  @override
  String get timeBalaNote =>
      'Tara and chandra bala at the time cursor, counted from the natal Moon on Lahiri (Muhurta Chintamani 4.1, 4.11-12; vedha not applied).';

  @override
  String get kpStrong => 'strong';

  @override
  String get kpStrongLegend =>
      'Bold with ● = strong: no planet in its star. – = none at this level.';

  @override
  String get kpByHouse => 'By house';

  @override
  String get kpByPlanet => 'By planet';

  @override
  String get kpKsk => 'KSK';

  @override
  String get uxAColNl => 'NL';

  @override
  String get uxAColSl => 'SL';

  @override
  String uxBAgoDays(int n) {
    return '$n d ago';
  }

  @override
  String uxBAgoHours(int n) {
    return '$n h ago';
  }

  @override
  String uxBAgoMinutes(int n) {
    return '$n min ago';
  }

  @override
  String get uxBChartForNow => 'Chart for now';

  @override
  String get uxBWholeSignViews =>
      'Vargas, strength, ashtakavarga, Jaimini and yogas count houses by whole sign: their methods are defined on signs';

  @override
  String get uxBGroupCharts => 'Charts';

  @override
  String get uxBGroupTime => 'Time';

  @override
  String get uxBGroupViews => 'Views';

  @override
  String get uxBJustNow => 'just now';

  @override
  String get uxBLastUsed => 'Last used';

  @override
  String get uxBMoreColumns => 'Lagna, Moon and dasha columns';

  @override
  String get uxBStepMoves => 'Step moves';

  @override
  String get uxBTransitTime => 'Transit time';

  @override
  String get uxCWholeSignHouses =>
      'Houses by whole sign (these methods count signs)';

  @override
  String get shellChalitCaption =>
      'Planets by Sripati bhava, between its sandhis (Raman, Manual ch. X)';

  @override
  String uxCMatchGood(String score) {
    return 'Favourable · $score of 36 (above 18)';
  }

  @override
  String uxCMatchBad(String score) {
    return 'Not favourable · $score of 36, needs more than 18';
  }

  @override
  String get uxCFaultStands => 'fault stands, not cancelled';

  @override
  String get uxCArudhas => 'Arudhas';

  @override
  String get uxCKarakas => 'Karakas';

  @override
  String get uxCYearSaura => 'Saura (solar)';

  @override
  String uxCDaysHours(int d, int h) {
    return '$d d $h h';
  }

  @override
  String get uxCFilters => 'Filters';

  @override
  String get uxCList => 'List';

  @override
  String get uxDAllPeriods => 'All periods';

  @override
  String uxEPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'report': 'In this report',
      'basics': 'Basics',
      'charts': 'Charts',
      'timing': 'Timing',
      'detailed': 'Detailed',
      'other': '$group',
    });
    return '$_temp0';
  }

  @override
  String get uxEFitWidth => 'Fit width';

  @override
  String get uxEFitPage => 'Fit page';

  @override
  String get dataAutoCopies => 'Automatic copies';

  @override
  String get dataAutoCopiesHelp =>
      'A copy of the chart database is made each day the app is opened; the last 5 are kept on this device.';

  @override
  String get dataBackup => 'Back up chart database';

  @override
  String get dataBackupFailed => 'Could not write the backup';

  @override
  String get dataBackupHelp =>
      'One file with every chart, tag and setting. Keep it somewhere other than this device.';

  @override
  String get dataBackupSaved => 'Backup saved';

  @override
  String get dataBackupTooNew =>
      'This backup was made by a newer version of the app; update the app to restore it.';

  @override
  String get dataChooseFile => 'Choose a file…';

  @override
  String get dataCopied => 'Copied';

  @override
  String get dataCopy => 'Copy';

  @override
  String dataCopyBefore(String date) {
    return 'Before restore, $date';
  }

  @override
  String dataCopyDaily(String date) {
    return 'Daily copy, $date';
  }

  @override
  String get dataCopyDetails => 'Copy details';

  @override
  String get dataErrorLog => 'Error log';

  @override
  String get dataErrorLogEmpty => 'No errors recorded.';

  @override
  String get dataErrorLogHelp =>
      'Errors are written to a file on this device only; nothing is sent. Share it when reporting a problem.';

  @override
  String get dataExportCsv => 'Export to CSV';

  @override
  String get dataMerge => 'Merge';

  @override
  String dataMerged(int n) {
    return 'Merged: $n charts added or updated';
  }

  @override
  String get dataNotBackup =>
      'This file is not a readable chart database backup.';

  @override
  String get dataReplace => 'Replace';

  @override
  String get dataRestore => 'Restore from backup…';

  @override
  String get dataRestoreFailed => 'Could not restore';

  @override
  String get dataRestoreHelp =>
      'Replace: the chart database becomes the backup. Merge: charts not here are added; where both have a chart, the newer copy is kept. Either way a copy of the current database is saved first.';

  @override
  String dataRestoreSummary(int n, String date) {
    return '$n charts, last changed $date';
  }

  @override
  String get dataRestoreTitle => 'Restore this backup?';

  @override
  String dataRestored(int n) {
    return 'Restored: $n charts';
  }

  @override
  String get dataSaveShare => 'Save or share';

  @override
  String get dataView => 'View';

  @override
  String get dataYourData => 'Your data';

  @override
  String get licences => 'Licences';

  @override
  String get sourceCode => 'Source code';

  @override
  String get timeYearSiderealYear => 'Sidereal 365.256364';

  @override
  String get timeYearTropicalYear => 'Tropical 365.24219';

  @override
  String get shellYearSiderealYear => 'sidereal 365.256364';

  @override
  String get shellProfileSidereal => 'Lahiri, sidereal year';

  @override
  String get shellYearSiderealYearShort => 'Sidereal (J2000)';

  @override
  String get brandAddress => 'Address or city';

  @override
  String get brandChooseSignature => 'Choose signature…';

  @override
  String get brandEmail => 'E-mail';

  @override
  String get brandHindiHelp =>
      'Hindi reports and the Hindi screens use these when set, else the English ones.';

  @override
  String get brandLaterInSettings =>
      'Printed on your reports and shown in the app. You can change this later in Settings.';

  @override
  String brandMadeFor(String name) {
    return 'Made for $name';
  }

  @override
  String get brandMonogram => 'Monogram';

  @override
  String get brandMonogramDisc => 'C · Disc';

  @override
  String get brandMonogramHelp =>
      'Drawn from your initials; used when no logo is chosen.';

  @override
  String get brandMonogramRing => 'A · Ring';

  @override
  String get brandMonogramSeal => 'B · Seal';

  @override
  String get brandName => 'Name';

  @override
  String get brandNameHi => 'Name in Hindi';

  @override
  String get brandNameNeeded => 'Add a name to print a letterhead.';

  @override
  String get brandNoSignature => 'None: reports leave a line to sign on';

  @override
  String get brandPhone => 'Phone / WhatsApp';

  @override
  String get brandPreparedBy =>
      'End reports with “Prepared by”, the date and the signature';

  @override
  String get brandPreview => 'Letterhead preview';

  @override
  String get brandRemoveSignature => 'Remove signature';

  @override
  String get brandSignature => 'Signature';

  @override
  String get brandSignatureSet => 'Signature set';

  @override
  String get brandTitle => 'Title or qualification';

  @override
  String get brandTitleHi => 'Title in Hindi';

  @override
  String get brandTitleHint => 'e.g. Jyotish Acharya';

  @override
  String get brandLogoHelp =>
      'The mark goes in small places (side bar, top bar, later report pages); the logo with your name goes at the top of the report\'s first page, in place of the printed name.';

  @override
  String get brandWordmark => 'Logo with name (wide)';

  @override
  String get brandNoWordmark =>
      'None: the mark and the name print side by side';

  @override
  String brandWordmarkSet(int kb) {
    return 'Logo with name set ($kb KB)';
  }

  @override
  String get brandChooseWordmark => 'Choose logo with name…';

  @override
  String get brandRemoveWordmark => 'Remove logo with name';

  @override
  String get brandWebsite => 'Website';

  @override
  String brandWelcome(String name) {
    return 'Welcome, $name';
  }

  @override
  String brandWindowTitle(String name) {
    return 'Phalit — $name';
  }

  @override
  String get brandYourPractice => 'Your practice';

  @override
  String get kpTabCuspSubLords => 'Cusp sub lords';

  @override
  String get kpTabEphemeris => 'KP ephemeris';

  @override
  String get kpCuspSubLordsTitle =>
      'Cuspal sub lords and the houses they signify';

  @override
  String get kpSubLordSignifies => 'Sub lord signifies';

  @override
  String get kpCuspTapHint => 'Select a cusp to see its chain and sources.';

  @override
  String kpOccupiesOwns(int house, String owns) {
    return 'in house $house; owns $owns';
  }

  @override
  String kpCuspChain(int n) {
    return 'Cusp $n: the sub lord\'s chain';
  }

  @override
  String kpSubInStarOf(String planet) {
    return '$planet is in the star of';
  }

  @override
  String kpThroughStarLord(String planet) {
    return 'Through its star lord $planet';
  }

  @override
  String kpItself(String planet) {
    return '$planet itself';
  }

  @override
  String get kpByLevel => 'In the house significator table';

  @override
  String get kpCuspSubSources =>
      'KSK, Reader III: a cusp\'s sub lord decides whether the matters of that house come to pass (pp. 136, 144-145); a planet signifies the houses that its star lord and it occupy and own (pp. 144-146); significator levels (p. 182).';

  @override
  String get kpPreviousDay => 'Earlier';

  @override
  String get kpNextDay => 'Later';

  @override
  String get kpDays => 'Days';

  @override
  String get kpOtherPlanets => 'Other planets';

  @override
  String get kpWithSubSub => 'Sub-subs (lagna, Moon)';

  @override
  String get kpStar => 'Star';

  @override
  String get kpSub => 'Sub';

  @override
  String get kpSubSub => 'Sub-sub';

  @override
  String get kpTime => 'Time';

  @override
  String get kpEnters => 'Enters';

  @override
  String kpEphemerisTitle(int n) {
    return 'Sign, star and sub changes ($n)';
  }

  @override
  String kpEphemerisNote(String zone) {
    return 'Times in $zone, when the body enters the new division; lords are those of the division entered. Lagna for the chart\'s place. (R) = entered moving backwards.';
  }

  @override
  String get kpNodeFromProfile => 'The node follows the chart\'s profile';

  @override
  String get kpHoraryQuestion => 'Question';

  @override
  String kpHoraryMomentAt(String moment, String place) {
    return 'Moment and place: $moment, $place';
  }

  @override
  String get kpHorarySave => 'Save question';

  @override
  String kpHorarySavedOn(String moment) {
    return 'Saved question of $moment';
  }

  @override
  String get kpHoraryNew => 'New question';

  @override
  String get kpHoraryLog => 'Horary questions for this chart';

  @override
  String get kpHoraryLogEmpty =>
      'No horary questions saved for this chart yet.';

  @override
  String get kpHoraryNo => 'No.';

  @override
  String get kpHoraryOpen => 'Select to open';

  @override
  String get rulesPhal => 'Phal';

  @override
  String rulesPhalAntar(String planet, String maha, String from, String to) {
    return '$planet antardasha in the $maha mahadasha · $from – $to';
  }

  @override
  String get rulesPhalDasha => 'Running periods';

  @override
  String get rulesPhalDraft =>
      'Hindi readings are draft translations of the English, not yet reviewed by an astrologer.';

  @override
  String rulesPhalHouse(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': '1st house',
      '2': '2nd house',
      '3': '3rd house',
      '4': '4th house',
      '5': '5th house',
      '6': '6th house',
      '7': '7th house',
      '8': '8th house',
      '9': '9th house',
      '10': '10th house',
      '11': '11th house',
      '12': '12th house',
      'other': '$n',
    });
    return '$_temp0';
  }

  @override
  String rulesPhalHouseLord(
    String house,
    String sign,
    String planet,
    String lordHouse,
  ) {
    return '$house ($sign): its lord $planet in the $lordHouse';
  }

  @override
  String get rulesPhalHouses => 'The houses and their lords';

  @override
  String get rulesPhalIntro =>
      'The client readings of the PDF report for this chart: houses by whole sign, the running dasha at the time cursor. Each reading cites its source.';

  @override
  String rulesPhalLagna(String sign) {
    return '$sign ascendant';
  }

  @override
  String rulesPhalMaha(String planet, String from, String to) {
    return '$planet mahadasha · $from – $to';
  }

  @override
  String get rulesPhalNext => 'Coming antardashas';

  @override
  String get rulesPhalNone =>
      'No reading from the classical texts used here applies.';

  @override
  String rulesPhalPlanetIn(String planet, String house, String sign) {
    return '$planet in the $house, in $sign';
  }

  @override
  String get rulesPhalPlanets => 'The planets';

  @override
  String get reportPhalDetail => 'Readings detail';

  @override
  String get reportPhalSummary => 'Summary';

  @override
  String get reportPhalFull => 'Full';

  @override
  String get rulesPhalWhy => 'In this chart:';

  @override
  String get rulesPhalSupports => 'What supports';

  @override
  String get rulesPhalWatch => 'What to watch';

  @override
  String get rulesPhalTiming => 'Timing';

  @override
  String get rulesPhalBoth =>
      'The texts give both pictures here. Which one prevails depends on the whole chart and on the astrologer\'s judgement.';

  @override
  String get rulesPhalNakshatraSec => 'Janma nakshatra';

  @override
  String rulesPhalNakshatra(String nakshatra, String pada) {
    return 'Moon in $nakshatra, pada $pada';
  }

  @override
  String rulesPhalGocharSec(String date) {
    return 'Current transits on $date';
  }

  @override
  String rulesPhalGochar(String planet, String date) {
    return '$planet · until $date';
  }

  @override
  String get brandDraftNotice => 'Print draft-translation notice on reports';

  @override
  String get brandDraftNoticeHelp =>
      'Hindi readings and yoga texts are draft translations. The app always marks them; reports say so only when this is on.';

  @override
  String get timeHoraMethod => 'Horas';

  @override
  String get timeHoraEqual => 'Equal';

  @override
  String get timeHoraKala => 'Kala hora (by the rising ecliptic)';

  @override
  String get timeHoraEqualNote =>
      'Equal horas: sunrise to sunset and sunset to the next sunrise, each divided into 12, the first hora the day lord’s. This is the almanac convention; no classical verse for it was found.';

  @override
  String get timeHoraKalaNote =>
      'Kala horas by the rising ecliptic: a new hora each time the lagna moves 15° further from the Sun (Muhurta Martanda, vivaha 32; Vivaha Vrindavana, quoted in the Piyushadhara on Muhurta Chintamani 1.55).';

  @override
  String get bookMuhurtaChintamani => 'Muhurta Chintamani';

  @override
  String get navReadings => 'Readings';

  @override
  String get reportTapToRead => 'Tap a page to read it full screen';

  @override
  String get reportBookBphs => 'Brihat Parashara Hora Shastra';

  @override
  String get entryPickPlace => 'Pick the place from the list';

  @override
  String get entryDiscardTitle => 'Discard changes?';

  @override
  String get entryKeepEditing => 'Keep editing';

  @override
  String get entryDiscard => 'Discard';

  @override
  String get entryDupTitle => 'Already in your charts?';

  @override
  String get entryDupHelp =>
      'These saved charts have the same birth date and a close time, with a similar name or a place nearby.';

  @override
  String get entryOpenExisting => 'Open existing';

  @override
  String get entrySaveAnyway => 'Save anyway';

  @override
  String get entryPickDate => 'Pick a date';

  @override
  String get entryPickTime => 'Pick a time';

  @override
  String get entrySexForMatch => 'Matchmaking needs the gender';

  @override
  String get backupSaveToFolder => 'Save to a folder';

  @override
  String get backupShare => 'Share';

  @override
  String backupLastOut(String date) {
    return 'Last backup saved outside the app: $date';
  }

  @override
  String get backupNeverOut =>
      'No backup saved outside the app yet. Save one to a folder or share it (Drive, e-mail), so the charts survive a lost phone.';

  @override
  String get dbAdvanced => 'Advanced';

  @override
  String get dbAllColumns => 'All columns';

  @override
  String get dbAlreadyInDb =>
      'Probably already in the database (same birth, with a similar name or a place nearby); unticked';

  @override
  String get dbProfilesHelp =>
      'Choose a profile to make it the default for new charts. Each chart keeps its own profile; change it from the chart.';

  @override
  String chartvChartLabel(String style) {
    return '$style Indian chart';
  }

  @override
  String get horaryMomentNow => 'Set to now';

  @override
  String get horaryMomentChange => 'Change moment';

  @override
  String get horaryMomentNote =>
      'A new question\'s moment is the time of asking: taken when it is entered, and again when it is saved unless you set it.';

  @override
  String dashaGoToDate(String date) {
    return 'Go to this date ($date)';
  }

  @override
  String dashaTapToOpen(String sub) {
    return 'tap to show its $sub';
  }

  @override
  String dashaShowSubs(String level, String lord) {
    return '$level in $lord';
  }

  @override
  String get dashaPath => 'Period path';

  @override
  String dashaDaysLeftOn(int n, String lord, String level, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0 left in $lord $level on $date';
  }

  @override
  String get v102dManglik => 'Manglik';

  @override
  String get v102dBookRaman => 'B.V. Raman';

  @override
  String get v102dBookBrihatSamhita => 'Brihat Samhita';

  @override
  String get v102dBookSaravali => 'Saravali';

  @override
  String get v102dBookLaghuParashari => 'Laghu Parashari';

  @override
  String get v102dBookJatakaParijata => 'Jataka Parijata';

  @override
  String get v102dBookAdawal => 'Adawal';

  @override
  String get v102dBookMonierWilliams => 'Monier-Williams';

  @override
  String get v102dBookSewellDikshit => 'Sewell and Dikshit';

  @override
  String get v102dBookNarasimhaRao => 'P.V.R. Narasimha Rao';

  @override
  String get v102dRefMishra => 'Mishra numbering';

  @override
  String get v102dRefChapter => 'ch.';

  @override
  String get v102dRefPage => 'p.';

  @override
  String get v102dRefVerse => 'v.';

  @override
  String get v102dRefItem => 'item';

  @override
  String get v102vEventChoose => 'Choose event';

  @override
  String get v102vEventSearch => 'Search events';

  @override
  String get v102vEventCommon => 'Common questions';

  @override
  String get v102vEventAll => 'All events';

  @override
  String get v102vEventNeeded =>
      'Choose the event this question is about to see its verdict.';

  @override
  String v102vHoraryName(int n) {
    return 'Horary $n';
  }

  @override
  String get v102vHoraryPlace => 'Place of judgment';

  @override
  String get v102vHoraryPlaceChange => 'Change place';

  @override
  String get v102vHoraryNumbered => 'KP horary (1–249)';

  @override
  String get v102vFrozen => 'Frozen';

  @override
  String get v102vAllMahas => 'All mahadashas';

  @override
  String get v102dPlaceHindi => 'Hindi name';

  @override
  String v102dPlaceHindiSuggest(String name) {
    return 'Suggestion: $name — use';
  }

  @override
  String get v102dPlaceHindiHelp =>
      'Empty: the English name is shown in Hindi too.';

  @override
  String get sendPhone => 'Mobile';

  @override
  String get sendPhoneHint => '+91 98765 43210 (no code: India)';

  @override
  String get sendPhoneBad =>
      'Not a mobile number: 10 digits, or + and the country code';

  @override
  String get sendEmail => 'E-mail';

  @override
  String get sendEmailBad => 'Not an e-mail address';

  @override
  String get sendWhatsApp => 'Send on WhatsApp';

  @override
  String get sendByEmail => 'Send by e-mail';

  @override
  String get sendOtherApps => 'Other apps';

  @override
  String get sendOpenChat => 'Open chat';

  @override
  String get sendCopyNumber => 'Copy number';

  @override
  String get sendNumberCopied => 'Number copied';

  @override
  String get sendTitle => 'Send the report';

  @override
  String get sendMore => 'More ways to send';

  @override
  String get sendHow =>
      'WhatsApp opens with the PDF: pick the client there. Android cannot put a file into one chat by itself.';

  @override
  String get sendHowNumber =>
      'Copy the number first, then paste it into WhatsApp\'s search.';

  @override
  String get sendNoWhatsApp => 'WhatsApp is not installed: pick an app.';

  @override
  String sendEmailBody(String file) {
    return 'Your report is attached ($file).';
  }

  @override
  String sendAttachSaved(String path) {
    return 'E-mail opened: attach the saved PDF $path';
  }

  @override
  String get sendNoMailApp => 'No mail app opened';

  @override
  String get sendResend => 'Resend last report';

  @override
  String sendResendOn(String date) {
    return 'Resend last report ($date)';
  }

  @override
  String get sendSent => 'Reports sent';

  @override
  String get sendNoneSent => 'No report sent yet';

  @override
  String sendVia(String via) {
    String _temp0 = intl.Intl.selectLogic(via, {
      'whatsapp': 'WhatsApp',
      'email': 'E-mail',
      'share': 'Shared',
      'save': 'Saved',
      'other': '$via',
    });
    return '$_temp0';
  }

  @override
  String get sendClient => 'Client details';

  @override
  String get sendPlaceHindiEdit => 'Change the Hindi name';

  @override
  String get chart11PinVargas => 'Pin vargas';

  @override
  String chart11ThirdTab(String name) {
    return 'Third tab: $name';
  }

  @override
  String get chart11TextBigger => 'Larger text';

  @override
  String get chart11TextSmaller => 'Smaller text';

  @override
  String get chart11DarkMode => 'Dark mode';

  @override
  String get chart11LightMode => 'Light mode';

  @override
  String get chart11StepLook => 'Text size and theme';

  @override
  String get chart11TextSize => 'Text size';

  @override
  String get chart11SizeNormal => 'Normal';

  @override
  String get chart11SizeLarge => 'Large';

  @override
  String get chart11SizeHuge => 'Very large';

  @override
  String get chart11KpDaily => 'Do you use KP daily?';

  @override
  String get chart11KpDailyHelp =>
      'On a phone, KP takes the place of Transit on the bottom bar. Long-press that tab to change it later.';

  @override
  String get chart11Ruling => 'Ruling';

  @override
  String homeToday(String place) {
    return 'Today · $place';
  }

  @override
  String get homeSearchHint => 'Search clients by name (Hindi or English)';

  @override
  String get homeResults => 'Search results';

  @override
  String get homeHorary => 'Horary';

  @override
  String get homeMatch => 'Matching';

  @override
  String get homeClipFill => 'Fill from clipboard';

  @override
  String chart11HoraryTitle(String place) {
    return 'Horary (now, $place)';
  }

  @override
  String get chart11HoraryLogStandalone => 'Questions without a chart';

  @override
  String get chart11HoraryLogStandaloneEmpty => 'No questions saved yet.';

  @override
  String get sendThirdTab => 'Phone: third tab';

  @override
  String get v111AmPmCheck =>
      'Morning or evening? The message does not say: check the time.';

  @override
  String v111Tomorrow(String time) {
    return 'tomorrow $time';
  }

  @override
  String get v111ReplaceForm =>
      'Replace this form with the newly shared details? Your changes here will be lost.';

  @override
  String get v111Replace => 'Replace';

  @override
  String v111SentVia(String via) {
    String _temp0 = intl.Intl.selectLogic(via, {
      'whatsapp': 'Opened in WhatsApp (not confirmed)',
      'email': 'Opened in e-mail (not confirmed)',
      'share': 'Shared (not confirmed)',
      'save': 'Saved',
      'other': '$via',
    });
    return '$_temp0';
  }

  @override
  String get v111MatchPickFirst => 'Matching: pick the groom or the bride';

  @override
  String get v111Display => 'Display (text size, theme, language)';

  @override
  String get onb2Previous => 'Previous';

  @override
  String get onb2NextChoice => 'Next choice';

  @override
  String get onb2PickPlace => 'Choose place';

  @override
  String get home2Now => 'now';

  @override
  String get home2Clients => 'Clients';

  @override
  String get home2NowChart => 'Chart now';

  @override
  String get home2Backup => 'Backup';

  @override
  String get home2Import => 'Import';

  @override
  String get home2Tools => 'Tools';

  @override
  String get home2Recent => 'Recent clients';

  @override
  String get home2SeeAll => 'See all';

  @override
  String home2PickFor(String what) {
    return '$what: pick a client';
  }

  @override
  String get home2FirstTitle => 'Make your first chart';

  @override
  String get home2FirstBody =>
      'Enter the name, birth date, time and place. Every chart you make is saved here for next time.';

  @override
  String get home2Restore => 'Restore from backup';

  @override
  String get home2Remove => 'Remove from recent';

  @override
  String get home2Open => 'Open chart';

  @override
  String get home2Search => 'Search clients';

  @override
  String get home2GroupAnalysis => 'Analysis';

  @override
  String get home2GroupTools => 'Tools';

  @override
  String get home2Hora => 'Hora';

  @override
  String get home2TransitChart => 'Transit chart';

  @override
  String get uxcCall => 'Call';

  @override
  String get uxcWhatsApp => 'WhatsApp chat';

  @override
  String get uxcEmail => 'Write e-mail';

  @override
  String get uxcNewReport => 'New report';

  @override
  String get uxcOpenChart => 'Open chart';

  @override
  String get uxcAddPhone => 'Add mobile number';

  @override
  String get uxcRunningDasha => 'Running dasha';

  @override
  String get uxcCharts => 'Charts';

  @override
  String get uxcBirthChart => 'Birth chart';

  @override
  String get uxcContact => 'Contact';

  @override
  String uxcAge(int n) {
    return '$n years';
  }

  @override
  String uxcTrashed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n charts moved to the trash',
      one: '1 chart moved to the trash',
    );
    return '$_temp0';
  }

  @override
  String get uxcOpenFailed => 'No app could open this';

  @override
  String get uxcNoEmail => 'No address saved: type it in the mail app';

  @override
  String get uxcSendHowShort => 'You pick the client\'s chat in WhatsApp';

  @override
  String uxcStep(int n, int total, String name) {
    return 'Step $n of $total · $name';
  }

  @override
  String get uxcSelectMode => 'Select';

  @override
  String get uxcMore => 'More actions';

  @override
  String get uxcNoQuestions => 'No horary questions yet';

  @override
  String get uxvTransitNow => 'Transit now';

  @override
  String uxvMatchDoshaStands(String score) {
    return '$score of 36 (above 18), but a dosha stands';
  }

  @override
  String uxvHoraryReason(
    String cusp,
    String lord,
    String support,
    String negate,
  ) {
    return 'Cusp $cusp sub lord $lord: for $support; against $negate';
  }

  @override
  String get uxvEventMore => 'More…';

  @override
  String get uxvKpTabChart => 'Chart';

  @override
  String get uxvKpTabCusps => 'Cusps';

  @override
  String get uxvKpTabPromise => 'Promise';

  @override
  String get uxvKpTabTable => 'Table';

  @override
  String uxvDashaGoStart(String date) {
    return 'Set the time to this period\'s start ($date)';
  }

  @override
  String uxvTimeHeld(String date) {
    return 'Time held at $date';
  }

  @override
  String get uxvUndo => 'Undo';

  @override
  String get uxvTransitShown => 'Transit view';

  @override
  String get uxvKpStarShort => 'Star';

  @override
  String get uxvKpSubShort => 'Sub';

  @override
  String get uxvKpSubSubShort => 'Sub-sub';

  @override
  String get pol1PickCityPrompt => 'Choose your city to see today\'s panchang';

  @override
  String get pol1PickCity => 'Choose city';

  @override
  String get pol1ChangeCity => 'Change city…';

  @override
  String get pol1HomeTitle => 'Your city';

  @override
  String get pol1HomeHelp =>
      'Today\'s panchang, Rahu kalam, hora and the Now chart are worked out for this city. You can change it at any time.';

  @override
  String get pol1Now => 'Now';

  @override
  String get pol1AllClients => 'All clients';

  @override
  String get pol1Display => 'Display';

  @override
  String pol1ChartCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n charts',
      one: '1 chart',
      zero: 'No charts',
    );
    return '$_temp0';
  }

  @override
  String get pol1EmptyDb =>
      'No charts yet. Enter a birth chart, or import your client list from .jhd, CSV or .kundli.json files.';

  @override
  String get pol3Appearance => 'Appearance';

  @override
  String get pol3AppearanceSub => 'Theme, text size, chart style, language';

  @override
  String get pol3Calculation => 'Calculation';

  @override
  String pol3CalculationSub(String profile) {
    return 'New charts: $profile';
  }

  @override
  String get pol3Reports => 'Reports';

  @override
  String get pol3ReportsSub => 'Logo, signature, letterhead';

  @override
  String get pol3DataBackup => 'Data and backup';

  @override
  String get pol3DataSub => 'Backup, restore, import, export';

  @override
  String get pol3AboutApp => 'About the app';

  @override
  String pol3AboutSub(String version) {
    return 'Version $version · licences · source code';
  }

  @override
  String get pol3PracticeSub => 'Your name and contact on reports';

  @override
  String get pol3HomeHelp =>
      'Today\'s panchang on home is worked out for this place. Change it any time.';

  @override
  String get pol3Version => 'Version';

  @override
  String get pol2Bride => 'Bride';

  @override
  String pol2MatchChoose(String slot) {
    return 'Choose $slot';
  }

  @override
  String get pol2ReportType => 'Report type';

  @override
  String pol2ReportTypeInfo(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'brief': 'Birth details, D1 and D9, planet positions, the running dasha, key yogas and a short reading',
      'technical': 'Every table: divisional charts, shadbala, ashtakavarga, Vimshottari to two levels, KP, transits and all yogas with sources',
      'kp': 'Birth details, charts, KP cusps and significators, and the Vimshottari periods',
      'match': 'The couple\'s Ashtakoota score, doshas and Manglik, with both births',
      'traditional': 'A cover page, birth panchang, avakhada chakra, lagna and Moon charts, positions, dashas and the reading',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get hsNewTitle => 'Make a new chart';

  @override
  String get hsNewSub => 'From birth date, time and place';

  @override
  String get hsMineTitle => 'My charts';

  @override
  String get hsMineSub => 'See your saved charts';

  @override
  String get hsMatch => 'Matching';

  @override
  String get hsPanchang => 'Today\'s panchang';

  @override
  String get hsAsk => 'Ask a question';

  @override
  String get hsToday => 'Today';

  @override
  String get hsRecent => 'Recently viewed';

  @override
  String get hsWelcomeTitle => 'Welcome to Phalit';

  @override
  String get hsWelcomeBody =>
      'Make a birth chart from the date, time and place of birth. See planets, dashas, matching and the panchang, all on your phone, even offline.';

  @override
  String get hsFirst => 'Make your first chart';

  @override
  String get hsSearch => 'Search charts';

  @override
  String get hsSearchHint => 'Search by name or phone';

  @override
  String get hsNowChart => 'Chart for this moment';

  @override
  String get hsImport => 'Import charts';

  @override
  String get hsBackup => 'Back up now';

  @override
  String get modeBasic => 'Basic';

  @override
  String get modePro => 'Astrologer';

  @override
  String get modeTitle => 'Mode';

  @override
  String modeRow(String mode) {
    return 'Mode: $mode';
  }

  @override
  String get modeBasicHelp =>
      'Your chart, the running dasha, panchang and matching, in plain words';

  @override
  String get modeProHelp =>
      'Every system and number: KP, vargas, strengths, all dashas, client tools';

  @override
  String get modeWho => 'Who are you?';

  @override
  String get modeWhoHelp => 'Pick one. You can change it any time in Settings.';

  @override
  String get modeBasicCard => 'General user';

  @override
  String get modeBasicCardSub =>
      'For my own and my family\'s charts, in plain words';

  @override
  String get modeProCard => 'Astrologer';

  @override
  String get modeProCardSub =>
      'For practice: KP, vargas, strengths, every dasha and client tools';

  @override
  String modeSwitched(String mode) {
    return '$mode mode on';
  }

  @override
  String modeSwitchTo(String mode) {
    return 'Switch to $mode mode';
  }

  @override
  String get modeGroupMine => 'Reports and charts';

  @override
  String get undTab => 'Explain';

  @override
  String get undTitle => 'Understand the kundli';

  @override
  String get undWho => 'Who you are';

  @override
  String get undMoonSign => 'Moon sign';

  @override
  String get undDasha => 'The running dasha';

  @override
  String get undDoshas => 'Doshas';

  @override
  String get undYogas => 'Key yogas';

  @override
  String get undNow => 'What is running now';

  @override
  String get undAreas => 'Life areas';

  @override
  String get undAreaNature => 'Nature';

  @override
  String get undAreaCareer => 'Career';

  @override
  String get undAreaWealth => 'Wealth';

  @override
  String get undAreaFamily => 'Marriage and family';

  @override
  String get undAreaHealth => 'Health';

  @override
  String get undAreaEducation => 'Education';

  @override
  String get undAreaFortune => 'Fortune and dharma';

  @override
  String undMore(int n) {
    return '+$n more';
  }

  @override
  String get undDetails => 'Details';

  @override
  String get undShowClient => 'Show to client';

  @override
  String undNext(String date, String chain) {
    return 'Next: from $date, $chain';
  }

  @override
  String get undPresent => 'Present';

  @override
  String get undAbsent => 'Absent';

  @override
  String get undCancelled => 'Cancelled';

  @override
  String get undCancellation => 'Cancellation';

  @override
  String get undModernBelief => 'A modern belief, not in the classical texts';

  @override
  String get undModern => 'modern';

  @override
  String undFromMoon(String planet, int house, String sign) {
    return '$planet in house $house from the Moon ($sign)';
  }

  @override
  String get undDhaiya => 'Dhaiya';

  @override
  String get undNoDosha => 'None of these doshas is in this chart';

  @override
  String get undNoYoga => 'None of the listed yogas is formed in this chart';

  @override
  String undAllYogas(int n) {
    return 'All yogas ($n)';
  }

  @override
  String get undDashaTable => 'Dasha table';

  @override
  String undLagnaLord(String planet, int house) {
    return 'Lagna lord $planet in house $house';
  }

  @override
  String undNakLord(String planet) {
    return 'Nakshatra lord $planet';
  }

  @override
  String undPlaced(String planet, String sign, String deg, int house) {
    return '$planet: $sign $deg, house $house';
  }

  @override
  String get undDisclaimer =>
      'This page sets out what the classical texts indicate for this chart, not a certain forecast. Do not base an important decision on it alone.';

  @override
  String get undHealthNote => 'For a health problem, consult a doctor.';

  @override
  String get rfRelieved => 'Relieved';

  @override
  String rfKpInPro(String mode) {
    return 'KP questions are in $mode mode';
  }

  @override
  String get exfUncertainTime =>
      'The birth time is uncertain; what depends on the lagna may change.';

  @override
  String exfKemaHouses(int h2, String p2, int h12, String p12) {
    return 'From the Moon: the 2nd (house $h2) holds $p2; the 12th (house $h12) holds $p12.';
  }

  @override
  String get exfKemaNone => 'none of Mars to Saturn';

  @override
  String exfDashaPlain(String maha, String antar) {
    return '$antar sub-period in the $maha major period';
  }

  @override
  String exfDashaMaha(String maha) {
    return '$maha major period';
  }

  @override
  String exfSadeSatiNext(String date) {
    return 'The next Sade Sati begins on $date';
  }

  @override
  String exfSadeSatiEnds(String date) {
    return 'This Sade Sati ends on $date';
  }

  @override
  String exfKemaEmpty(int h2, int h12) {
    return 'From the Moon, neither the 2nd (house $h2) nor the 12th (house $h12) holds any planet from Mars to Saturn.';
  }

  @override
  String bscUntil(String time) {
    return 'until $time';
  }

  @override
  String get bscMatchNotAlone =>
      'Don\'t decide a marriage on guna matching alone.';
}
