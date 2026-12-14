// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class LHi extends L {
  LHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'फलित';

  @override
  String get about => 'परिचय';

  @override
  String get aboutText =>
      'फलित। कॉपीराइट © 2026 Chayan Tank। AGPL-3.0-or-later के अंतर्गत लाइसेंस। स्थान डेटा © GeoNames (geonames.org), CC BY 4.0; Swiss Ephemeris © Astrodienst AG, AGPL-3.0, डेटा फ़ाइलें DE441; tzdata 2026.6 (सार्वजनिक डोमेन); फ़ॉन्ट: Noto (SIL OFL 1.1)।';

  @override
  String get accuracy => 'जन्म-समय विश्वसनीयता';

  @override
  String get allCharts => 'सभी कुंडलियाँ';

  @override
  String get maha => 'महादशा';

  @override
  String get antar => 'अंतर्दशा';

  @override
  String get pratyantar => 'प्रत्यंतर्दशा';

  @override
  String get ashtakavarga => 'अष्टकवर्ग';

  @override
  String get at => 'समय';

  @override
  String get ayanamsa => 'अयनांश';

  @override
  String get badDateTime =>
      'दिनांक: दिन-माह-वर्ष (12-03-1984); समय: घंटा:मिनट (18:40 या 6:40 pm)।';

  @override
  String get bigStepBack => 'बड़ा अंतराल पीछे';

  @override
  String get bigStepForward => 'बड़ा अंतराल आगे';

  @override
  String get birthFacts => 'जन्म विवरण';

  @override
  String get body => 'ग्रह';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get changeProfile => 'इस कुंडली की प्रोफ़ाइल बदलें';

  @override
  String get chart => 'कुंडली';

  @override
  String get chartDatabase => 'कुंडली संग्रह';

  @override
  String get chooseReading => 'यह घड़ी समय यहाँ अस्पष्ट है: एक विकल्प चुनें।';

  @override
  String get close => 'बंद करें';

  @override
  String get closeChart => 'कुंडली बंद करें';

  @override
  String get commandPalette => 'आदेश खोजें';

  @override
  String get cursorNow => 'समय अभी पर';

  @override
  String get dasha => 'दशा';

  @override
  String get dashaYear => 'दशा वर्ष';

  @override
  String get data => 'डेटा';

  @override
  String get databaseFile => 'डेटाबेस फ़ाइल';

  @override
  String get date => 'दिनांक';

  @override
  String get dateTime => 'दिनांक और समय';

  @override
  String get defaultLabel => 'मानक';

  @override
  String get defaultProfile => 'मानक गणना-पद्धति';

  @override
  String get degree => 'अंश';

  @override
  String get derivedChart => 'व्युत्पन्न कुंडली';

  @override
  String get display => 'प्रदर्शन';

  @override
  String get edit => 'संपादित करें';

  @override
  String get editChart => 'जन्म विवरण संपादित करें';

  @override
  String get export => 'निर्यात';

  @override
  String get exportAll => 'सभी कुंडलियाँ निर्यात करें (.kundli.json)';

  @override
  String get exportShown => 'दिखाई गई कुंडलियाँ निर्यात करें';

  @override
  String exported(int n) {
    return '$n कुंडलियाँ निर्यात हुईं';
  }

  @override
  String get exportFailed => 'निर्यात विफल';

  @override
  String get female => 'स्त्री';

  @override
  String get folder => 'फ़ोल्डर';

  @override
  String get followsCursor => 'चुने गए समय पर';

  @override
  String get houses => 'भाव';

  @override
  String get houseWholeSign => 'भाव (राशि-भाव)';

  @override
  String get import => '.kundli.json आयात करें';

  @override
  String imported(int n) {
    return '$n कुंडलियाँ आयात हुईं';
  }

  @override
  String get importFailed => 'आयात विफल';

  @override
  String get jaimini => 'जैमिनी';

  @override
  String get karana => 'करण';

  @override
  String get keyboard => 'कीबोर्ड शॉर्टकट';

  @override
  String get kp => 'के.पी.';

  @override
  String get lagna => 'लग्न';

  @override
  String get language => 'भाषा';

  @override
  String get latitude => 'अक्षांश';

  @override
  String get layout => 'लेआउट';

  @override
  String get localTime => 'स्थानीय समय';

  @override
  String get longitude => 'देशांतर';

  @override
  String get male => 'पुरुष';

  @override
  String get matchmaking => 'कुंडली मिलान';

  @override
  String missingFields(String fields) {
    return 'अधूरा: $fields';
  }

  @override
  String get more => 'अधिक';

  @override
  String get moveToTrash => 'कूड़ेदान में डालें';

  @override
  String get nakshatra => 'नक्षत्र';

  @override
  String get name => 'नाम';

  @override
  String get newChart => 'नई कुंडली';

  @override
  String get nextChart => 'अगली कुंडली';

  @override
  String get prevChart => 'पिछली कुंडली';

  @override
  String get noChartOpen => 'कोई कुंडली नहीं खुली है';

  @override
  String get noCharts => 'कोई कुंडली नहीं';

  @override
  String get node => 'राहु-केतु';

  @override
  String get noMatches => 'कुछ नहीं मिला';

  @override
  String get notComputable => 'गणना संभव नहीं';

  @override
  String get notes => 'टिप्पणी';

  @override
  String get notGiven => 'नहीं बताया';

  @override
  String get now => 'अभी';

  @override
  String get noWarnings => 'कोई चेतावनी नहीं';

  @override
  String get nowChart => 'प्रश्न कुंडली (अभी)';

  @override
  String get open => 'खोलें';

  @override
  String get openCharts => 'खुली कुंडलियाँ';

  @override
  String get openTransitChart => 'गोचर कुंडली खोलें';

  @override
  String get outsideCycle => '120 वर्ष के चक्र से बाहर';

  @override
  String get pada => 'पद';

  @override
  String get paletteHint => 'कमांड, दृश्य, विकल्प या कुंडली का नाम लिखें';

  @override
  String paletteTip(String key) {
    return '$key से आदेश खोज खुलती है';
  }

  @override
  String get panchang => 'पंचांग';

  @override
  String pendingBridge(String module) {
    return 'आगामी संस्करण में।';
  }

  @override
  String get place => 'स्थान';

  @override
  String get placeHint => 'शहर का नाम लिखें (ऑफ़लाइन एटलस)';

  @override
  String get placeName => 'स्थान का नाम';

  @override
  String get placeNotInList => 'स्थान नहीं मिला? अक्षांश-देशांतर लिखें';

  @override
  String get planetAbbr => 'ल,सू,चं,मं,बु,गु,शु,श,रा,के';

  @override
  String get population => 'जनसंख्या';

  @override
  String get positions => 'ग्रह स्थिति';

  @override
  String get presetClassic => 'क्लासिक';

  @override
  String get presetNatal => 'जन्म';

  @override
  String get profile => 'प्रोफ़ाइल';

  @override
  String get profiles => 'प्रोफ़ाइलें';

  @override
  String get recommended => 'अनुशंसित';

  @override
  String get rectification => 'जन्म समय शोधन';

  @override
  String get rectificationPending =>
      'समय गोल लगता है (पूरा, आधा या पाव घंटा); हो सके तो जातक से पुष्टि करें।';

  @override
  String get save => 'सहेजें';

  @override
  String get searchAtlas => 'एटलस में खोजें';

  @override
  String get searchCharts => 'नाम, स्थान, दिनांक या टैग खोजें';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get settingsLine => 'सक्रिय गणना सेटिंग्स';

  @override
  String get sex => 'लिंग';

  @override
  String get sign => 'राशि';

  @override
  String get signAbbr =>
      'मेष,वृषभ,मिथुन,कर्क,सिंह,कन्या,तुला,वृश्चिक,धनु,मकर,कुंभ,मीन';

  @override
  String get source => 'स्रोत';

  @override
  String get starLord => 'नक्षत्र स्वामी';

  @override
  String get subLord => 'उप स्वामी';

  @override
  String get step => 'अंतराल';

  @override
  String get step1min => '1 मिनट';

  @override
  String get step1h => '1 घंटा';

  @override
  String get step1d => '1 दिन';

  @override
  String get step1mo => '1 माह';

  @override
  String get step1y => '1 वर्ष';

  @override
  String get stepBack => 'एक अंतराल पीछे';

  @override
  String get stepForward => 'एक अंतराल आगे';

  @override
  String get strength => 'बल (षड्बल)';

  @override
  String get sunrise => 'सूर्योदय';

  @override
  String get sunset => 'सूर्यास्त';

  @override
  String get switchChart => 'कुंडली बदलें';

  @override
  String get tags => 'टैग';

  @override
  String get tagsHint => 'अल्पविराम से अलग';

  @override
  String get theme => 'थीम';

  @override
  String get themeLight => 'हल्की';

  @override
  String get themeDark => 'गहरी';

  @override
  String get themeContrast => 'उच्च विरोधाभास';

  @override
  String get themeSystem => 'सिस्टम जैसा';

  @override
  String get timeCursor => 'समय';

  @override
  String get timeZone => 'समय क्षेत्र';

  @override
  String get transit => 'गोचर';

  @override
  String get transitNote => 'चुने गए समय पर ग्रह; भाव जन्म लग्न से (राशि-भाव)।';

  @override
  String get tzWaiting => 'समय क्षेत्र के लिए दिनांक, समय और स्थान लिखें।';

  @override
  String get uncertaintyMin => '± मिनट';

  @override
  String get utcOffset => 'UTC अंतर';

  @override
  String get varga => 'वर्ग';

  @override
  String get vargas => 'वर्ग कुंडलियाँ';

  @override
  String get view => 'दृश्य';

  @override
  String get warning => 'चेतावनी';

  @override
  String get yoga => 'योग';

  @override
  String get yogas => 'योग';

  @override
  String get zoom => 'ज़ूम';

  @override
  String get zoomIn => 'ज़ूम बढ़ाएँ';

  @override
  String get zoomOut => 'ज़ूम घटाएँ';

  @override
  String get zoomReset => 'ज़ूम सामान्य करें';

  @override
  String get chartStyle => 'कुंडली शैली';

  @override
  String get styleNorth => 'उत्तर भारतीय';

  @override
  String get styleSouth => 'दक्षिण भारतीय';

  @override
  String get styleEast => 'पूर्व भारतीय';

  @override
  String get flowAccA => 'A · स्मृति से (माता-पिता)';

  @override
  String get flowAccAA => 'AA · जन्म प्रमाणपत्र';

  @override
  String get flowAccB => 'B · पूर्णांकित समय';

  @override
  String get flowAccC => 'C · अनुमानित';

  @override
  String get flowAccDD => 'DD · परस्पर विरोधी स्रोत';

  @override
  String get flowAction => 'कार्य';

  @override
  String get flowAddTag => 'टैग जोड़ें…';

  @override
  String get flowAlreadyInDb =>
      'डेटाबेस में पहले से है (वही नाम और जन्म समय); अचयनित';

  @override
  String get flowBack => 'पीछे';

  @override
  String get flowBadDate => 'मान्य दिनांक नहीं';

  @override
  String get flowBadTime => 'मान्य समय नहीं';

  @override
  String get flowBirthPlace => 'जन्म स्थान';

  @override
  String get flowBirthTime => 'जन्म समय';

  @override
  String get flowBorn => 'जन्म (स्थानीय समय)';

  @override
  String flowChartCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n कुंडलियाँ',
      one: '1 कुंडली',
    );
    return '$_temp0';
  }

  @override
  String get flowChooseLogo => 'लोगो चुनें…';

  @override
  String get flowClearSelection => 'चयन हटाएँ';

  @override
  String get flowClient => 'जातक';

  @override
  String get flowClientName => 'रिपोर्ट पर जातक का नाम';

  @override
  String get flowContent => 'सामग्री';

  @override
  String get flowCoordinates => 'निर्देशांक';

  @override
  String flowCopyName(String name) {
    return '$name (प्रति)';
  }

  @override
  String flowCsvLine(String file, int line) {
    return '$file, पंक्ति $line';
  }

  @override
  String get flowDatabaseError => 'डेटाबेस फ़ाइल नहीं बदली';

  @override
  String get flowDatabaseHelp =>
      'सभी कुंडलियाँ इस कंप्यूटर पर एक फ़ाइल में रहती हैं। उसे ऐसे फ़ोल्डर में रखें जिसका बैकअप होता है; बाद में सेटिंग्स से इसे दूसरी जगह ले जा सकते हैं।';

  @override
  String get flowDatabaseLocation => 'डेटाबेस का स्थान';

  @override
  String flowDatabaseMoved(String to, String old) {
    return 'अब $to उपयोग में है। पुरानी फ़ाइल अब भी $old पर है।';
  }

  @override
  String flowDatabaseOpened(String path) {
    return 'अब $path उपयोग में है';
  }

  @override
  String get flowDateHint => 'दिन-माह-वर्ष (12-03-1984)';

  @override
  String flowDbMissing(String path) {
    return 'कुंडली डेटाबेस $path पर नहीं मिला। ड्राइव निकाली गई हो सकती है, या फ़ाइल हटाई या उसका नाम बदला गया हो।';
  }

  @override
  String flowDbMissingHelp(String path) {
    return 'अपनी कुंडलियों के साथ काम जारी रखने के लिए फ़ाइल खोजें, या $path पर डिफ़ॉल्ट डेटाबेस से शुरू करें (यदि पहले उपयोग नहीं किया तो वह खाली है)। किसी भी स्थिति में कुछ हटाया नहीं जाता।';
  }

  @override
  String get flowDbMissingTitle => 'डेटाबेस फ़ाइल नहीं मिली';

  @override
  String get flowDuplicate => 'प्रतिलिपि बनाएँ';

  @override
  String get flowEmptyDb =>
      'अभी कोई कुंडली नहीं। नई कुंडली बनाएँ, या अपने क्लाइंट .jhd, CSV या .kundli.json फ़ाइलों से आयात करें।';

  @override
  String get flowError => 'त्रुटि';

  @override
  String get flowFiling => 'संग्रह विवरण (फ़ोल्डर, टैग)';

  @override
  String get flowFilters => 'फ़िल्टर';

  @override
  String get flowFolders => 'फ़ोल्डर';

  @override
  String get flowImport => 'आयात';

  @override
  String get flowImportCharts =>
      'कुंडलियाँ आयात करें (.jhd, CSV, .kundli.json)';

  @override
  String get flowImportExport => 'आयात और निर्यात';

  @override
  String flowImportN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n कुंडलियाँ आयात करें',
      one: '1 कुंडली आयात करें',
    );
    return '$_temp0';
  }

  @override
  String flowImportSummary(int take, int total, int errors) {
    return '$total में से $take चयनित · $errors पढ़ी नहीं जा सकीं';
  }

  @override
  String get flowImportTitle => 'आयात पूर्वावलोकन';

  @override
  String get flowInDatabase => 'डेटाबेस में है';

  @override
  String get flowIncludeBroad => 'व्यापक नियम शामिल करें';

  @override
  String get flowIncludeSensitive => 'संवेदनशील नियम शामिल करें';

  @override
  String get flowKarakas => 'कारक';

  @override
  String get flowLocateFile => 'फ़ाइल खोजें…';

  @override
  String get flowLogo => 'लोगो चिह्न (वर्गाकार)';

  @override
  String flowLogoSet(int kb) {
    return 'लोगो लगा है ($kb KB)';
  }

  @override
  String get flowLogoTooBig => 'लोगो बहुत बड़ा है (अधिकतम 2 MB)';

  @override
  String get flowMoveDatabase => 'डेटाबेस फ़ाइल स्थानांतरित करें…';

  @override
  String get flowMoveToFolder => 'फ़ोल्डर में ले जाएँ…';

  @override
  String get flowNext => 'आगे';

  @override
  String get flowNoLogo => 'कोई लोगो नहीं';

  @override
  String get flowNoProblems => 'इन फ़ाइलों में कोई चेतावनी या त्रुटि नहीं';

  @override
  String get flowNote => 'टिप्पणी';

  @override
  String get flowOpenDatabase => 'दूसरी डेटाबेस फ़ाइल खोलें…';

  @override
  String flowPdfInfo(int pages, int kb) {
    return '$pages पृष्ठ · $kb KB';
  }

  @override
  String get flowPdfSaved => 'PDF सहेजा गया';

  @override
  String flowPdfSize(int kb) {
    return '$kb KB';
  }

  @override
  String get flowPdfTitle => 'PDF';

  @override
  String get flowPerson => 'व्यक्ति';

  @override
  String get flowPin => 'पिन करें';

  @override
  String get flowPinned => 'पिन किए गए';

  @override
  String get flowPreset => 'रिपोर्ट प्रकार';

  @override
  String get flowPresetBrief => 'संक्षिप्त (जातक के लिए)';

  @override
  String get flowPresetTechnical => 'पूर्ण तकनीकी';

  @override
  String get flowPreview => 'पूर्वावलोकन';

  @override
  String get flowPreviewHint =>
      'रिपोर्ट बनाकर उसके पृष्ठ और आकार देखने के लिए पूर्वावलोकन दबाएँ।';

  @override
  String get flowProblems => 'चेतावनियाँ और त्रुटियाँ';

  @override
  String get flowProfilesHelp =>
      'किसी गणना-पद्धति पर क्लिक करके उसे नई कुंडलियों के लिए मानक बनाएँ। हर कुंडली अपनी पद्धति रखती है; उसे कुंडली से बदलें।';

  @override
  String get flowQuickBad => 'इस पंक्ति में दिनांक के बाद समय नहीं मिला';

  @override
  String get flowQuickEntry => 'एक पंक्ति में लिखें';

  @override
  String get flowQuickHelp =>
      'पंक्ति लिखें या चिपकाएँ और Enter दबाएँ: नाम, दिनांक, समय, स्थान';

  @override
  String get flowQuickHint => 'रमेश कुमार 12-03-1984 6:40 am पुणे';

  @override
  String get flowReading => 'फ़ाइलें पढ़ी जा रही हैं…';

  @override
  String get flowReady => 'तैयार';

  @override
  String get flowRecent => 'हाल की कुंडलियाँ';

  @override
  String get flowRemoveLogo => 'लोगो हटाएँ';

  @override
  String get flowRendering => 'बनाई जा रही है…';

  @override
  String get flowReport => 'रिपोर्ट';

  @override
  String get flowReportLanguage => 'रिपोर्ट की भाषा';

  @override
  String get flowReportOptions => 'रिपोर्ट विकल्प';

  @override
  String get flowRequired => 'आवश्यक';

  @override
  String get flowSavePdf => 'PDF सहेजें';

  @override
  String get flowSearchHint =>
      'नाम, स्थान, दिनांक, टैग, फ़ोल्डर या टिप्पणी खोजें';

  @override
  String get flowSelectAll => 'सभी चुनें';

  @override
  String flowSelectChart(String name) {
    return '$name चुनें';
  }

  @override
  String get flowSelectNone => 'कोई नहीं';

  @override
  String flowSelected(int n) {
    return '$n चयनित';
  }

  @override
  String get flowSensitiveHint =>
      'मानक रूप से बंद: जातक रिपोर्ट में संवेदनशील और व्यापक नियम तभी आते हैं जब यहाँ चुने जाएँ।';

  @override
  String get flowSerif => 'सेरिफ़ फ़ॉन्ट';

  @override
  String get flowShortcut => 'शॉर्टकट';

  @override
  String get flowSkip => 'छोड़ें';

  @override
  String get flowSortAdded => 'हाल में जोड़ी गईं';

  @override
  String get flowSortBorn => 'जन्म दिनांक';

  @override
  String get flowSortBy => 'क्रम';

  @override
  String get flowSortName => 'नाम';

  @override
  String get flowSortOpened => 'अंतिम बार खोली गई';

  @override
  String get flowSourceFile => 'फ़ाइल';

  @override
  String get flowStart => 'शुरू करें';

  @override
  String get flowStatus => 'स्थिति';

  @override
  String get flowTimeHint => 'घंटा:मिनट (18:40 या 6:40 pm)';

  @override
  String flowTrashed(int n) {
    return '$n कुंडलियाँ कचरे में भेजी गईं';
  }

  @override
  String get flowTzAlternatives => 'इस घड़ी-समय के अन्य संभावित अर्थ भी हैं।';

  @override
  String get flowTzChoiceHelp =>
      'नीचे का हर अर्थ अलग UT क्षण देता है, इसलिए कुंडली भी अलग बनती है। वह चुनें जिसका पालन जन्म-अभिलेख की घड़ी ने किया; संदेह हो तो क्लाइंट से पूछें और कुंडली में नोट करें।';

  @override
  String get flowUncertaintyInvalid => 'पूर्ण मिनट, 0 से 1440';

  @override
  String get flowUndo => 'पूर्ववत करें';

  @override
  String get flowUnpin => 'पिन हटाएँ';

  @override
  String get flowUnsupportedFile => '.jhd, .csv या .kundli.json फ़ाइल नहीं है';

  @override
  String get flowUseDefault => 'डिफ़ॉल्ट डेटाबेस उपयोग करें';

  @override
  String flowWarnings(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n चेतावनियाँ',
      one: '1 चेतावनी',
    );
    return '$_temp0';
  }

  @override
  String get flowWelcome => 'फलित में आपका स्वागत है';

  @override
  String get flowWelcomeText =>
      'शुरुआत के लिए कुछ विकल्प। हर विकल्प बाद में सेटिंग्स में बदला जा सकता है।';

  @override
  String get names => 'नाम';

  @override
  String get toggleLanguage => 'भाषा: अंग्रेज़ी / हिन्दी';

  @override
  String get toggleNames => 'नाम: अंग्रेज़ी / संस्कृत';

  @override
  String get uiComputing => 'गणना हो रही है';

  @override
  String kpActsFor(String node) {
    return '$node इनके लिए कार्य करता है';
  }

  @override
  String get kpAspectOrb => 'कक्षा 8°';

  @override
  String get kpAspectSign => 'राशि से';

  @override
  String get kpAspects => 'दृष्टि';

  @override
  String get kpAuthor => 'लेखक';

  @override
  String get kpChartTitle => 'के.पी. कुंडली (प्लेसिडस भाव)';

  @override
  String get kpComponent => 'घटक';

  @override
  String get kpCusp => 'भाव';

  @override
  String kpCuspN(int n) {
    return 'भाव $n';
  }

  @override
  String get kpCuspSubLord => 'भाव उप-स्वामी';

  @override
  String kpCuspSubLordValue(int cusp, String sub, String star) {
    return 'भाव $cusp: $sub, $star के नक्षत्र में';
  }

  @override
  String get kpCuspsPlacidus => 'भाव आरंभ (प्लेसिडस)';

  @override
  String kpDayLord(String sunrise) {
    return 'वार स्वामी (सूर्योदय: $sunrise)';
  }

  @override
  String get kpEvent => 'घटना';

  @override
  String kpEventName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'marriage': 'विवाह',
      'service': 'नौकरी',
      'promotion': 'पदोन्नति',
      'business': 'व्यापार',
      'retirement': 'सेवानिवृत्ति',
      'transfer': 'स्थानांतरण',
      'children': 'संतान',
      'education': 'शिक्षा',
      'higher_studies_abroad': 'विदेश में उच्च शिक्षा',
      'property_purchase': 'संपत्ति क्रय',
      'vehicle': 'वाहन',
      'foreign_travel': 'विदेश यात्रा',
      'litigation_competition': 'मुकदमा, प्रतियोगिता',
      'money_gain': 'धन लाभ',
      'borrowing': 'ऋण लेना',
      'debt_repayment': 'ऋण चुकाना',
      'disease': 'रोग',
      'recovery': 'स्वास्थ्य लाभ',
      'imprisonment': 'कारावास',
      'politics': 'राजनीति',
      'pension': 'पेंशन',
      'danger_to_life': 'प्राण संकट',
      'accident': 'दुर्घटना',
      'suicide': 'आत्महत्या',
      'foreign_settlement': 'विदेश में बसना',
      'second_marriage': 'दूसरा विवाह',
      'journey': 'यात्रा',
      'love': 'प्रेम',
      'children_count': 'संतान की संख्या',
      'abortion': 'गर्भपात',
      'lottery_speculation': 'लॉटरी, सट्टा',
      'divorce_separation': 'तलाक, अलगाव',
      'multiple_marriage': 'अनेक विवाह',
      'widow_marriage': 'विधवा विवाह',
      'inheritance': 'विरासत',
      'cheating': 'धोखा',
      'raid': 'छापा',
      'timing': 'समय निर्धारण',
      'horary': 'प्रश्न',
      'reunion': 'पुनर्मिलन',
      'tenant': 'किरायेदार',
      'lost_property': 'खोई संपत्ति',
      'missing_person': 'लापता व्यक्ति',
      'residence_change': 'निवास परिवर्तन',
      'marital_happiness': 'वैवाहिक सुख',
      'surgery': 'शल्य चिकित्सा',
      'pilgrimage': 'तीर्थयात्रा',
      'vehicle_sale': 'वाहन विक्रय',
      'adoption': 'गोद लेना',
      'hospitalisation': 'अस्पताल में भर्ती',
      'child_health': 'संतान का स्वास्थ्य',
      'delivery': 'प्रसव',
      'assault': 'हमला',
      'meetings': 'भेंट',
      'lost_document': 'खोया दस्तावेज़',
      'travel': 'यात्रा (सामान्य)',
      'sports': 'खेल',
      'spiritual': 'आध्यात्मिक',
      'status': 'प्रतिष्ठा',
      'illicit_relation': 'अवैध संबंध',
      'enemies': 'शत्रु',
      'residence': 'निवास',
      'theft': 'चोरी',
      'misc': 'विविध',
      'general_promise': 'सामान्य वचन',
      'significators': 'कारक',
      'horary_general': 'प्रश्न (सामान्य)',
      'retrograde': 'वक्री ग्रह',
      'marital_harmony': 'वैवाहिक सामंजस्य',
      'extramarital': 'विवाहेतर संबंध',
      'gain_through_spouse': 'जीवनसाथी से लाभ',
      'popularity': 'लोकप्रियता',
      'lost_article': 'खोई वस्तु',
      'delay': 'विलंब',
      'suspension': 'निलंबन',
      'return_home': 'घर वापसी',
      'property_sale': 'संपत्ति विक्रय',
      'eyesight': 'दृष्टि (नेत्र)',
      'publication': 'प्रकाशन',
      'spirituality': 'आध्यात्मिकता',
      'news': 'समाचार',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get kpEventSignificators => 'घटना के कारक ग्रह';

  @override
  String get kpExperimental => 'प्रायोगिक';

  @override
  String get kpExperimentalTip =>
      'प्रायोगिक: ये नियम मार्गदर्शन हैं और इनसे मिला समय अनुमानित है। भरोसा करने से पहले कुंडली से जाँच लें।';

  @override
  String get kpFrom => 'से';

  @override
  String get kpHorary => 'प्रश्न';

  @override
  String kpHoraryChart(int n) {
    return 'प्रश्न कुंडली, संख्या $n';
  }

  @override
  String get kpHoraryError => '1 से 249 तक की पूर्ण संख्या लिखें';

  @override
  String kpHoraryMoment(String moment) {
    return 'क्षण और स्थान: $moment, कुंडली का स्थान';
  }

  @override
  String get kpHoraryNumber => 'प्रश्न संख्या (1-249)';

  @override
  String get kpHouse => 'भाव';

  @override
  String get kpHouseSignificators => 'भाव कारक, सबसे बलवान पहले';

  @override
  String kpInStarOfRetro(String planet, String retro) {
    return '$planet ($retro) के नक्षत्र में';
  }

  @override
  String get kpLevel1 => '1 · स्थित ग्रहों के नक्षत्र में';

  @override
  String get kpLevel2 => '2 · स्थित ग्रह';

  @override
  String get kpLevel3 => '3 · भावेश के नक्षत्र में';

  @override
  String get kpLevel4 => '4 · भावेश';

  @override
  String get kpLevel5 => '5 · युति / दृष्टि';

  @override
  String get kpLevel5Toggle => 'स्तर 5';

  @override
  String get kpNeedAll => 'सभी भाव';

  @override
  String get kpNeedAny => 'कोई भी भाव';

  @override
  String kpNeedIs(String need) {
    String _temp0 = intl.Intl.selectLogic(need, {
      'any': 'कोई एक आवश्यक',
      'all': 'सभी आवश्यक',
      'other': 'आवश्यक: $need',
    });
    return '$_temp0';
  }

  @override
  String get kpNeedLabel => 'आवश्यकता';

  @override
  String get kpNeedRule => 'नियम के अनुसार';

  @override
  String kpNeedsPlanet(String planet) {
    return 'केएसके $planet से संबंध भी माँगते हैं (यहाँ जाँचा नहीं गया)।';
  }

  @override
  String get kpNegatingHouses => 'निषेधक भाव';

  @override
  String get kpNoPeriods =>
      'इस अवधि में कोई ऐसी दशा नहीं जिसके सभी स्वामी कारक हों।';

  @override
  String get kpNoRule =>
      'इस लेखक ने इस घटना के लिए भाव और भाव समूह नहीं दिए हैं।';

  @override
  String get kpNodeAll => 'सभी';

  @override
  String get kpNodeRule => 'राहु-केतु नियम';

  @override
  String get kpNodeSign => 'राशि';

  @override
  String get kpNone => 'कोई नहीं';

  @override
  String get kpPlanetSignifies => 'प्रत्येक ग्रह द्वारा सूचित भाव';

  @override
  String get kpPlanets => 'ग्रह';

  @override
  String get kpPopular => 'प्रचलित';

  @override
  String kpPromiseOf(String event) {
    return 'वचन: $event';
  }

  @override
  String get kpRankByRp => 'शासक ग्रहों से क्रम';

  @override
  String get kpRejected => 'अस्वीकृत';

  @override
  String get kpRetroDeniesHorary => 'प्रश्न में निषेध करता है';

  @override
  String get kpRetroNatal => 'जन्म कुंडली में केवल उल्लेख';

  @override
  String get kpRpAtCursor => 'समय-सूचक पर शासक ग्रह';

  @override
  String get kpRpHits => 'शासक ग्रह मेल';

  @override
  String get kpRpOrder => 'शासक ग्रह क्रम';

  @override
  String get kpRule => 'नियम';

  @override
  String kpRulingAt(String moment) {
    return '$moment पर शासक ग्रह';
  }

  @override
  String get kpRulingStrongestFirst => 'शासक, सबसे बलवान पहले';

  @override
  String get kpSecondary => 'गौण';

  @override
  String get kpSignLord => 'राशि स्वामी';

  @override
  String kpSignLordOf(String point) {
    return '$point राशि स्वामी';
  }

  @override
  String get kpSignified => 'सूचित';

  @override
  String get kpSignifiesHouses => 'उप-स्वामी द्वारा सूचित भाव';

  @override
  String get kpSources => 'स्रोत';

  @override
  String get kpSpan => 'अवधि';

  @override
  String kpStarLordOf(String point) {
    return '$point नक्षत्र स्वामी';
  }

  @override
  String get kpStarRetroHorary => 'प्रश्न में \"हाँ\" सशर्त हो जाता है';

  @override
  String get kpSubSubLord => 'उप-उप स्वामी';

  @override
  String get kpSunriseAstronomical => 'खगोलीय';

  @override
  String get kpSunriseHindu => 'हिन्दू';

  @override
  String get kpSupportingHouses => 'सहायक भाव';

  @override
  String get kpTabCusps => 'भाव और ग्रह';

  @override
  String get kpTabPromise => 'वचन और समय';

  @override
  String get kpTabRuling => 'शासक ग्रह';

  @override
  String get kpTabSignificators => 'कारक';

  @override
  String kpTimingFrom(String date) {
    return '$date से समय निर्धारण';
  }

  @override
  String get kpTo => 'समाप्ति';

  @override
  String get kpToConfirm => 'पुष्टि शेष';

  @override
  String kpUsesProfile(String ayanamsa) {
    return 'के.पी. न्यू $ayanamsa · प्लेसिडस · मध्यम राहु';
  }

  @override
  String get kpVerdict => 'निर्णय';

  @override
  String get kpVerdictNo => 'नहीं';

  @override
  String get kpVerdictQualified => 'सशर्त';

  @override
  String get kpVerdictUnknown => 'अज्ञात';

  @override
  String get kpVerdictYes => 'हाँ';

  @override
  String kpYears(int n) {
    return '$n वर्ष';
  }

  @override
  String get rulesAgrees => 'अनुकूल';

  @override
  String get rulesAll => 'सभी';

  @override
  String get rulesAshtakoota => 'अष्टकूट';

  @override
  String get rulesAuspicious => 'शुभ (18 से अधिक)';

  @override
  String get rulesBride => 'कन्या';

  @override
  String get rulesBroad => 'व्यापक';

  @override
  String get rulesBroadNote => 'व्यापक: अधिकांश कुंडलियों में लागू होता है।';

  @override
  String get rulesCancelNote =>
      'निरसन दोष हटाता है, अंक नहीं: कुल अंक नहीं बदलते।';

  @override
  String get rulesCancelled => 'निरस्त';

  @override
  String get rulesCatalogue => 'सूची';

  @override
  String get rulesCategory => 'श्रेणी';

  @override
  String get rulesChooseChart => 'कुंडली चुनें';

  @override
  String get rulesClassical => 'शास्त्रीय';

  @override
  String get rulesCompleteNote =>
      'पूर्ण: वे नियम छिपाता है जिनकी शर्त शास्त्रीय नियम का केवल एक भाग है।';

  @override
  String get rulesCompleteOnly => 'केवल पूर्ण';

  @override
  String rulesDashaItem(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'dina': 'दिन',
      'gana': 'गण',
      'mahendra': 'माहेन्द्र',
      'stri_dirgha': 'स्त्री दीर्घ',
      'yoni': 'योनि',
      'rasi': 'राशि',
      'rasyadhipati': 'राश्याधिपति',
      'vasya': 'वश्य',
      'rajju': 'रज्जु',
      'vedha': 'वेध',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesDashakoota => 'दशकूट (कालप्रकाशिका अ. XIII)';

  @override
  String rulesDashakootaResult(int n) {
    return '10 में से $n अनुकूल (5 आवश्यक)।';
  }

  @override
  String get rulesDosha => 'दोष';

  @override
  String get rulesDoshaCancelled => 'दोष, निरस्त';

  @override
  String get rulesDoshaCol => 'दोष';

  @override
  String rulesDoshaOf(String koota) {
    return '$koota दोष';
  }

  @override
  String get rulesDoshas => 'दोष और निरसन';

  @override
  String get rulesEnglishOnly => 'अनुवाद समीक्षाधीन';

  @override
  String get rulesFail => 'असफल';

  @override
  String get rulesFault => 'दोष';

  @override
  String get rulesFaultIgnored =>
      'दोष (उपेक्षित: राशि स्वामी मित्र या राशियाँ परस्पर सप्तम)';

  @override
  String get rulesGroom => 'वर';

  @override
  String rulesGroup(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'arishta': 'अरिष्ट',
      'arishta_bhanga': 'अरिष्ट भंग',
      'auspicious': 'शुभ',
      'chandra': 'चंद्र',
      'chaturgraha': 'चतुर्ग्रह',
      'daridra': 'दरिद्र',
      'dhana': 'धन',
      'dvigraha': 'द्विग्रह',
      'inauspicious': 'अशुभ',
      'intellect': 'बुद्धि',
      'mahapurusha': 'महापुरुष',
      'nabhasa': 'नाभस',
      'panchagraha': 'पंचग्रह',
      'parivartana': 'परिवर्तन',
      'pravrajya': 'प्रव्रज्या',
      'raja': 'राज',
      'royal_association': 'राज संपर्क',
      'shadgraha': 'षड्ग्रह',
      'surya': 'सूर्य',
      'trigraha': 'त्रिग्रह',
      'viparita_raja': 'विपरीत राज',
      'appearance': 'रूप',
      'birth': 'जन्म',
      'career': 'व्यवसाय',
      'children': 'संतान',
      'courage': 'पराक्रम',
      'dharma': 'धर्म',
      'education': 'शिक्षा',
      'expenditure': 'व्यय',
      'family': 'परिवार',
      'father': 'पिता',
      'fortune': 'भाग्य',
      'gains': 'लाभ',
      'health': 'स्वास्थ्य',
      'home': 'गृह',
      'legal': 'कानूनी',
      'longevity': 'आयु',
      'marriage': 'विवाह',
      'personality': 'व्यक्तित्व',
      'property': 'संपत्ति',
      'relations': 'संबंध',
      'siblings': 'भाई-बहन',
      'status': 'प्रतिष्ठा',
      'timing': 'समय',
      'travel': 'यात्रा',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String rulesHouseN(int n) {
    return 'भाव $n';
  }

  @override
  String rulesHouses(String list) {
    return 'भाव $list';
  }

  @override
  String get rulesInvolves => 'संबद्ध';

  @override
  String rulesInvolving(String what) {
    return '$what से संबद्ध नियम';
  }

  @override
  String rulesKoota(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'varna': 'वर्ण',
      'vashya': 'वश्य',
      'tara': 'तारा',
      'yoni': 'योनि',
      'graha_maitri': 'ग्रह मैत्री',
      'gana': 'गण',
      'bhakoot': 'भकूट',
      'nadi': 'नाड़ी',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesKootaCol => 'कूट';

  @override
  String rulesKootaValue(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'shudra': 'शूद्र',
      'vaishya': 'वैश्य',
      'kshatriya': 'क्षत्रिय',
      'brahmin': 'ब्राह्मण',
      'horse': 'अश्व',
      'buffalo': 'महिष',
      'lion': 'सिंह',
      'elephant': 'गज',
      'sheep': 'मेष',
      'monkey': 'वानर',
      'mongoose': 'नकुल',
      'serpent': 'सर्प',
      'deer': 'मृग',
      'dog': 'श्वान',
      'cat': 'मार्जार',
      'rat': 'मूषक',
      'tiger': 'व्याघ्र',
      'cow': 'गौ',
      'deva': 'देव',
      'manushya': 'मनुष्य',
      'rakshasa': 'राक्षस',
      'adi': 'आदि',
      'madhya': 'मध्य',
      'antya': 'अन्त्य',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get rulesManglik => 'मांगलिक (बृहत् पाराशर होरा शास्त्र 80.47)';

  @override
  String get rulesManglikBoth =>
      'दोनों में है: निरस्त (बृहत् पाराशर होरा शास्त्र 80.49)';

  @override
  String get rulesManglikNeither => 'किसी में नहीं';

  @override
  String rulesManglikNo(int house) {
    return 'नहीं (मंगल भाव $house में)';
  }

  @override
  String get rulesManglikNoMars => 'कुंडली में मंगल नहीं';

  @override
  String get rulesManglikOne => 'केवल एक में है: मांगलिक दोष';

  @override
  String rulesManglikRelieved(int house, String planets) {
    return 'शमित (मंगल भाव $house में; $planets की दृष्टि या युति)';
  }

  @override
  String get rulesManglikVariant => 'विकल्प (मंगल केवल 4, 7, 8, 12 में)';

  @override
  String rulesManglikYes(int house) {
    return 'हाँ (मंगल भाव $house में, शुभ ग्रह से शमन नहीं)';
  }

  @override
  String get rulesMatchWith => 'मिलान करें';

  @override
  String get rulesMax => 'अधिकतम';

  @override
  String rulesNeeds(String what) {
    return '$what आवश्यक (अभी उपलब्ध नहीं)';
  }

  @override
  String get rulesNo => 'नहीं';

  @override
  String get rulesNoMatch => 'इन फ़िल्टरों से कोई नियम नहीं मिला।';

  @override
  String get rulesNoRuling => 'कोई निर्णय नहीं';

  @override
  String get rulesNonClassical => 'अशास्त्रीय';

  @override
  String get rulesNone => 'कोई नहीं।';

  @override
  String get rulesNoneInvolve =>
      'इस कुंडली में उपस्थित कोई नियम इससे संबद्ध नहीं।';

  @override
  String get rulesNotAuspicious => 'अनुकूल नहीं (18 या कम)';

  @override
  String get rulesNotCancelled => 'निरस्त नहीं';

  @override
  String get rulesNotPresent => 'अनुपस्थित';

  @override
  String get rulesNoteAuspiciousPada =>
      'एक ही नक्षत्र और राशि, भिन्न पाद: शुभ (मुहूर्त चिंतामणि 6.36)';

  @override
  String get rulesNoteBhakootNadi =>
      'भकूट दोष निरस्त नहीं हो सकता: एक ही नाड़ी (मुहूर्त चिंतामणि 6.32)';

  @override
  String get rulesNoteCondemnedPada =>
      'एक ही नक्षत्र, राशि और पाद: वर्जित (मुहूर्त मार्तण्ड, विवाह 6)';

  @override
  String get rulesNoteTara1019 =>
      'अशुभ भकूट के साथ 10वाँ/19वाँ नक्षत्र वर्जित (मुहूर्त चिंतामणि 6.24 पर पीयूषधारा टीका)';

  @override
  String get rulesPartial => 'आंशिक जाँच';

  @override
  String get rulesPass => 'सफल';

  @override
  String get rulesPoints => 'अंक';

  @override
  String get rulesPresent => 'उपस्थित';

  @override
  String rulesPresentCounts(int yogas, int readings) {
    return '$yogas योग, $readings फल उपस्थित';
  }

  @override
  String get rulesPrimary => 'प्राथमिक';

  @override
  String get rulesReadings => 'फल';

  @override
  String get rulesResult => 'परिणाम';

  @override
  String get rulesSearch => 'नाम, पाठ या स्रोत खोजें';

  @override
  String get rulesSecondary => 'गौण';

  @override
  String get rulesSensitive => 'संवेदनशील';

  @override
  String get rulesSensitiveNote =>
      'संवेदनशील: मृत्यु, आयु, वैधव्य, नैतिकता, पारिवारिक हानि; चुने बिना ग्राहक रिपोर्ट में नहीं।';

  @override
  String rulesShown(int shown, int total) {
    return '$total में से $shown दिखाए गए';
  }

  @override
  String get rulesSourceBook => 'स्रोत';

  @override
  String get rulesSources => 'स्रोत';

  @override
  String get rulesSwap => 'अदला-बदली';

  @override
  String get rulesToConfirm => 'पुष्टि शेष';

  @override
  String get rulesTopic => 'विषय';

  @override
  String get rulesTotal => 'कुल';

  @override
  String get rulesTotalMc => 'कुल गुण';

  @override
  String get rulesUnverified => 'अपुष्ट';

  @override
  String get rulesVashyaNote =>
      'स्रोत: मुहूर्त चिंतामणि 6.21-34 (वश्य 6.23, जहाँ वह प्रचलन पर छोड़ता है वहाँ कालप्रकाशिका पृ. 75; योनि 6.25-26)। लोकप्रिय ऐप्स आधुनिक वश्य और योनि तालिकाएँ लेते हैं, अतः उनके कुल अंक भिन्न हो सकते हैं।';

  @override
  String get rulesVerdict => 'निर्णय';

  @override
  String get rulesVerifiedNote => 'सत्यापित: शर्त मूल श्लोक से जाँची गई।';

  @override
  String get rulesVerifiedOnly => 'केवल सत्यापित';

  @override
  String get rulesWhyGoodBhakoot => 'शुभ भकूट';

  @override
  String get rulesWhyNavamsaLords => 'नवांश स्वामी मित्र';

  @override
  String get rulesWhyNavamsaLordsUnchecked =>
      'नवांश स्वामी मित्र (उनका बल जाँचा नहीं गया)';

  @override
  String get rulesWhyOneLord => 'एक ही स्वामी';

  @override
  String get rulesWhySameSign => 'एक राशि, भिन्न नक्षत्र';

  @override
  String get rulesWhySameStar => 'एक नक्षत्र, भिन्न राशि';

  @override
  String get rulesWhySignLords => 'राशि स्वामी मित्र';

  @override
  String get rulesWhyTara => 'तारा दोनों ओर शुभ';

  @override
  String get rulesWhyVashya => 'कन्या की राशि वर की राशि के वश्य';

  @override
  String get rulesYes => 'हाँ';

  @override
  String get rulesDraftTranslation => 'अनुवाद समीक्षाधीन';

  @override
  String get strengthAfterReduction => 'शोधन के बाद';

  @override
  String strengthArudha(String n) {
    return 'भाव $n का आरूढ़';
  }

  @override
  String get strengthArudhaLagna => 'आरूढ़ लग्न';

  @override
  String get strengthAspects => 'दृष्टि';

  @override
  String get strengthAyana => 'अयन';

  @override
  String strengthBavChart(String planet) {
    return '$planet का भिन्नाष्टक';
  }

  @override
  String get strengthBeforeReduction => 'शोधन से पहले';

  @override
  String get strengthBhavaBala => 'भाव बल';

  @override
  String get strengthBhavaLagna => 'भाव लग्न';

  @override
  String get strengthBindus => 'बिंदु (भिन्नाष्टक और सर्वाष्टक)';

  @override
  String strengthBindusIn(int n, String sign) {
    return '$sign में $n बिंदु';
  }

  @override
  String strengthBirthPeriod(String period) {
    return 'जन्म काल: $period';
  }

  @override
  String get strengthCharaCount => 'चर गणना';

  @override
  String get strengthCharaCycles => 'चर चक्र';

  @override
  String get strengthCharaDasha => 'चर दशा (365.2422 दिन का वर्ष)';

  @override
  String get strengthCharaKarakas => 'चर कारक';

  @override
  String get strengthCheshta => 'चेष्टा';

  @override
  String get strengthCheshtaRasmi => 'चेष्टा रश्मि';

  @override
  String get strengthCoLords => 'प्रयुक्त सह-स्वामी';

  @override
  String get strengthContributor => 'दाता';

  @override
  String get strengthDasavarga => 'दशवर्ग';

  @override
  String get strengthDay => 'दिन';

  @override
  String get strengthDeclination => 'क्रांति';

  @override
  String get strengthDig => 'दिग्';

  @override
  String get strengthDignity => 'ग्रह का बल / स्थिति';

  @override
  String get strengthDoubleSunAyana => 'सूर्य का अयन बल दुगुना';

  @override
  String get strengthDrekkana => 'द्रेष्काण';

  @override
  String get strengthDrik => 'दृक्';

  @override
  String get strengthFromAries => 'मेष से';

  @override
  String get strengthGhatikaLagna => 'घटिका लग्न';

  @override
  String get strengthGrade => 'श्रेणी';

  @override
  String get strengthGradeAdv => 'प्रतिकूल';

  @override
  String get strengthGradeFav => 'अनुकूल';

  @override
  String get strengthGradeMed => 'मध्यम';

  @override
  String get strengthGrahaPinda => 'ग्रह पिंड';

  @override
  String get strengthHoraLagna => 'होरा लग्न';

  @override
  String get strengthHouse => 'भाव';

  @override
  String get strengthInclusive => 'सम्मिलित';

  @override
  String get strengthIshta => 'इष्ट';

  @override
  String get strengthIshtaKashta => 'इष्ट / कष्ट';

  @override
  String get strengthKala => 'काल';

  @override
  String get strengthKalaParts => 'काल बल के अंग';

  @override
  String get strengthKaraka => 'कारक';

  @override
  String get strengthKarakamsa => 'कारकांश (आत्मकारक की नवांश राशि)';

  @override
  String get strengthKarakas => 'कारक';

  @override
  String get strengthKashta => 'कष्ट';

  @override
  String get strengthKendradi => 'केंद्रादि';

  @override
  String get strengthLongitude => 'भोगांश';

  @override
  String get strengthLord => 'स्वामी';

  @override
  String get strengthLordNotSign => 'यह पद्धति राशि नहीं, स्वामी देती है:';

  @override
  String get strengthMadhya => 'मध्य';

  @override
  String get strengthMinusOne => 'एक घटाकर';

  @override
  String get strengthModeGrid => 'ग्रिड';

  @override
  String get strengthModeSingle => 'एक';

  @override
  String get strengthModeTable => 'सारणी';

  @override
  String get strengthModern => 'आधुनिक';

  @override
  String get strengthNaisargika => 'नैसर्गिक';

  @override
  String get strengthNathonnata => 'नतोन्नत';

  @override
  String get strengthNextVarga => 'अगला वर्ग (दायाँ तीर)';

  @override
  String get strengthNight => 'रात';

  @override
  String strengthNoEffect(String options) {
    return 'इस कुंडली पर कोई प्रभाव नहीं: $options।';
  }

  @override
  String get strengthOjayugma => 'ओजयुग्म';

  @override
  String get strengthPadaSigns => 'आरूढ़ पद';

  @override
  String get strengthPadas => 'आरूढ़ पद और उपपद';

  @override
  String get strengthPaksha => 'पक्ष';

  @override
  String get strengthParivritti => 'परिवृत्ति';

  @override
  String get strengthPart => 'भाग';

  @override
  String get strengthPindas => 'पिंड (शोधन के बाद)';

  @override
  String get strengthPlanet => 'ग्रह';

  @override
  String get strengthPrevVarga => 'पिछला वर्ग (बायाँ तीर)';

  @override
  String get strengthPurposeD1 => 'शरीर';

  @override
  String get strengthPurposeD10 => 'करियर';

  @override
  String get strengthPurposeD12 => 'माता-पिता';

  @override
  String get strengthPurposeD16 => 'वाहन';

  @override
  String get strengthPurposeD2 => 'धन';

  @override
  String get strengthPurposeD20 => 'उपासना';

  @override
  String get strengthPurposeD24 => 'विद्या';

  @override
  String get strengthPurposeD27 => 'बल';

  @override
  String get strengthPurposeD3 => 'भाई-बहन';

  @override
  String get strengthPurposeD30 => 'अरिष्ट';

  @override
  String get strengthPurposeD4 => 'संपत्ति';

  @override
  String get strengthPurposeD40 => 'मातृ कुल';

  @override
  String get strengthPurposeD45 => 'पितृ कुल';

  @override
  String get strengthPurposeD60 => 'पूर्व कर्म';

  @override
  String get strengthPurposeD7 => 'संतान';

  @override
  String get strengthPurposeD9 => 'जीवनसाथी';

  @override
  String get strengthRamanRule12 => 'रमन नियम 12';

  @override
  String get strengthRank => 'क्रम';

  @override
  String get strengthRasiDrishti => 'राशि दृष्टि';

  @override
  String get strengthRasiPinda => 'राशि पिंड';

  @override
  String get strengthRatio => 'अनुपात';

  @override
  String get strengthRequired => 'आवश्यक';

  @override
  String get strengthRupas => 'रूप';

  @override
  String get strengthSaptavargaja => 'सप्तवर्गज';

  @override
  String get strengthSavChart => 'सर्वाष्टक कुंडली (प्रति राशि बिंदु)';

  @override
  String get strengthSavNote =>
      'श्रेणी: अनुकूल > 30, मध्यम 25-30, प्रतिकूल < 25 (सर्वाष्टक, बृहत् पाराशर होरा शास्त्र 72.3-5)। सर्वाष्टक में लग्न की पंक्ति नहीं जुड़ती।';

  @override
  String get strengthSevenRahuOnTie => '7, बराबरी पर राहु';

  @override
  String get strengthShadbala => 'षड्बल';

  @override
  String get strengthShadbalaNote =>
      'विरूप; 60 विरूप = 1 रूप। आवश्यक न्यूनतम बृहत् पाराशर होरा शास्त्र 27.32-33 से।';

  @override
  String get strengthShadvarga => 'षड्वर्ग';

  @override
  String get strengthShodasavarga => 'षोडशवर्ग';

  @override
  String get strengthShow => 'दिखाएँ';

  @override
  String get strengthSpecialLagnas => 'विशेष लग्न';

  @override
  String get strengthSthana => 'स्थान';

  @override
  String get strengthSthanaParts => 'स्थान बल के अंग';

  @override
  String get strengthStrong => 'बली';

  @override
  String get strengthSuryaSiddhanta => 'सूर्य सिद्धांत';

  @override
  String get strengthTable => 'सारणी';

  @override
  String get strengthTotal => 'कुल';

  @override
  String get strengthTotalVirupas => 'कुल (विरूप)';

  @override
  String get strengthTribhaga => 'त्रिभाग';

  @override
  String get strengthUchcha => 'उच्च';

  @override
  String get strengthUchchaRasmi => 'उच्च रश्मि';

  @override
  String get strengthUnfilled => 'रिक्त (ऊपर बराबरी)';

  @override
  String get strengthUnknown => '?';

  @override
  String get strengthUpagraha => 'उपग्रह';

  @override
  String get strengthUpagrahas => 'उपग्रह';

  @override
  String get strengthUpapada => 'उपपद';

  @override
  String get strengthUpapadaA12 => '12वाँ पद';

  @override
  String get strengthUpapadaOddEven => 'विषम/सम लग्न';

  @override
  String get strengthVargaKeys =>
      'बदलने के लिए वर्ग संख्या लिखें या बायाँ/दायाँ तीर दबाएँ।';

  @override
  String get strengthVerdict => 'निर्णय';

  @override
  String get strengthVerse => 'श्लोक';

  @override
  String get strengthVimshopaka => 'विंशोपक';

  @override
  String get strengthVimshopakaNote => 'विंशोपक बल 20 में से।';

  @override
  String get strengthVmdh => 'वर्ष-मास-दिन-होरा';

  @override
  String get strengthWarNotApplied => 'ग्रह युद्ध: लागू नहीं।';

  @override
  String get strengthWeak => 'निर्बल';

  @override
  String get strengthYears => 'वर्ष';

  @override
  String get strengthYogaPinda => 'योग पिंड';

  @override
  String get timeAbhijit => 'अभिजित';

  @override
  String get timeAdhika => 'अधिक';

  @override
  String get timeAmanta => 'अमांत';

  @override
  String get timeAshtamaShani => 'अष्टम शनि (8वाँ)';

  @override
  String get timeAt => 'दिनांक और समय';

  @override
  String get timeAvTable => 'सारणी';

  @override
  String get timeBalance => 'शेष';

  @override
  String get timeBalanceAtBirth => 'जन्म समय दशा शेष';

  @override
  String timeBalanceValue(String lord, String years, String method) {
    return '$lord $years ($method)';
  }

  @override
  String get timeBav => 'भिन्नाष्टक';

  @override
  String get timeBrihatJataka => 'बृहज्जातक';

  @override
  String get timeByLongitude => 'भोगांश से';

  @override
  String get timeByTime => 'समय से';

  @override
  String timeChakraDetail(String segment) {
    return 'जन्म $segment भाग में';
  }

  @override
  String get timeCharaDetail => 'जन्म से दो चक्र; गणना नियम: एक घटाकर';

  @override
  String get timeCollapsed => 'बंद';

  @override
  String timeDashaTitle(String system) {
    return '$system दशा';
  }

  @override
  String get timeDay => 'दिन';

  @override
  String get timeDayNote => 'हिंदू दिन सूर्योदय से अगले सूर्योदय तक चलता है।';

  @override
  String timeDaysShort(String n) {
    return '$n दिन';
  }

  @override
  String get timeEighths => 'दिन और रात के आठवें भाग';

  @override
  String get timeEnd => 'अंत';

  @override
  String get timeEnds => 'समाप्ति';

  @override
  String get timeEnters => 'प्रवेश राशि';

  @override
  String timeEntersAt(String body, String sign, String at) {
    return '$body का $sign में प्रवेश $at';
  }

  @override
  String get timeExpanded => 'खुला';

  @override
  String get timeFavourable => 'शुभ';

  @override
  String get timeFromLagna => 'लग्न से';

  @override
  String get timeFromMoon => 'चंद्र से';

  @override
  String timeFromTo(String start, String end) {
    return '$start से $end';
  }

  @override
  String get timeGochara => 'गोचर फल';

  @override
  String get timeGulikaKalam => 'गुलिक काल';

  @override
  String timeKalaDetail(String segment, String ghatis, String unit) {
    return 'जन्म $segment भाग में, $ghatis घटी बाद; इकाई $unit वर्ष';
  }

  @override
  String timeKalachakraDetail(String group, String pada, String years) {
    return '$group समूह, पद $pada, पूर्ण आयु $years वर्ष';
  }

  @override
  String get timeKalas => 'अशुभ काल';

  @override
  String get timeKantakaShani => 'कंटक शनि (4, 7, 10वाँ)';

  @override
  String get timeLength => 'अवधि';

  @override
  String get timeLimb => 'अंग';

  @override
  String get timeLimbs => 'पंचांग के अंग';

  @override
  String get timeLord => 'स्वामी';

  @override
  String get timeMonth => 'मास';

  @override
  String get timeNatalTransit => 'जन्म + गोचर';

  @override
  String get timeNextBegins => 'अगला आरंभ';

  @override
  String get timeNextSignChanges => 'अगले राशि परिवर्तन';

  @override
  String get timeNextSunrise => 'अगला सूर्योदय';

  @override
  String get timeNight => 'रात';

  @override
  String get timeNo => 'नहीं';

  @override
  String get timeNowMark => '▲ अभी';

  @override
  String get timeObstructed => 'शुभ, वेध से बाधित';

  @override
  String get timeOutsideCycle => 'इस चक्र से बाहर';

  @override
  String get timePeriod => 'अवधि';

  @override
  String get timePhaladeepika => 'फलदीपिका';

  @override
  String get timePurnimanta => 'पूर्णिमांत';

  @override
  String get timeRahuKalam => 'राहु काल';

  @override
  String get timeRelieved => 'अशुभ, वेध से शमित';

  @override
  String get timeRunning => 'वर्तमान';

  @override
  String get timeRunningNow => 'अभी चल रही';

  @override
  String get timeSadeSati => 'साढ़े साती';

  @override
  String get timeSadeSati1 => 'हाँ, पहला चरण (चंद्र से 12वाँ)';

  @override
  String get timeSadeSati2 => 'हाँ, दूसरा चरण (चंद्र पर)';

  @override
  String get timeSadeSati3 => 'हाँ, तीसरा चरण (चंद्र से दूसरा)';

  @override
  String get timeSadeSatiNo => 'नहीं';

  @override
  String get timeSamvatsara => 'संवत्सर';

  @override
  String timeSamvatsaraValue(String name, String saka) {
    return '$name, शक $saka गत';
  }

  @override
  String get timeSaturnConvention =>
      'नाम और समूह प्रचलित हैं; भावों के फल शास्त्रीय हैं (फलदीपिका 26)।';

  @override
  String get timeSaturnFromMoon => 'चंद्र से शनि';

  @override
  String get timeSav => 'सर्वाष्टक';

  @override
  String get timeSegKhanda => 'खंड';

  @override
  String get timeSegMugdha => 'मुग्ध';

  @override
  String get timeSegPurna => 'पूर्ण';

  @override
  String get timeSegSudha => 'सुधा';

  @override
  String get timeSetToEnd => 'समय अंत पर करें';

  @override
  String get timeSetToStart => 'समय आरंभ पर करें';

  @override
  String get timeStart => 'आरंभ';

  @override
  String get timeStartRule => 'आरंभ नियम';

  @override
  String get timeSunriseAstronomical => 'खगोलीय (ऊपरी किनारा)';

  @override
  String get timeSunriseCrc => 'बिंब मध्य, अपवर्तन सहित';

  @override
  String get timeSunriseHindu => 'हिंदू (बिंब मध्य)';

  @override
  String get timeSystem => 'पद्धति';

  @override
  String get timeTithi => 'तिथि';

  @override
  String get timeUnfavourable => 'अशुभ';

  @override
  String get timeUntil => 'समाप्ति';

  @override
  String get timeVara => 'वार';

  @override
  String timeVaraValue(String vara, String lord) {
    return '$vara (स्वामी $lord)';
  }

  @override
  String get timeVedha => 'वेध';

  @override
  String timeVedhaBy(int house, String by) {
    return 'भाव $house, $by द्वारा';
  }

  @override
  String timeVedhaClear(int house) {
    return 'भाव $house, रिक्त';
  }

  @override
  String get timeVerdict => 'फल';

  @override
  String get timeYamagandam => 'यमगंड';

  @override
  String timeYearDays(String days) {
    return '$days दिन';
  }

  @override
  String get timeYearSaura => 'सौर वर्ष (365.2422 दिन)';

  @override
  String get timeYearSavana => 'सावन वर्ष (360 दिन)';

  @override
  String get timeYearSidereal => 'नाक्षत्र वर्ष (365.25636 दिन)';

  @override
  String get timeYearSolarReturn => 'सूर्य पुनरागमन';

  @override
  String get timeYearTithi => 'तिथि वर्ष';

  @override
  String get timeYes => 'हाँ';

  @override
  String get shellAction => 'क्रिया';

  @override
  String get shellAddBelow => 'नीचे पैनल जोड़ें';

  @override
  String get shellAddPane => 'पैनल जोड़ें';

  @override
  String get shellBalance => 'जन्म समय दशा शेष';

  @override
  String get shellChooseChart => 'कुंडली चुनें';

  @override
  String get shellCompare => 'तुलना';

  @override
  String get shellCoordinates => 'निर्देशांक';

  @override
  String get shellCycleStyle => 'चार्ट शैली: अगली (उत्तर, दक्षिण, पूर्व)';

  @override
  String get shellDelta => 'B − A';

  @override
  String get shellDerivation => 'व्युत्पत्ति';

  @override
  String get shellDifferences => 'स्थितियाँ और दशा';

  @override
  String get shellDifferencesOnly => 'केवल अंतर';

  @override
  String get shellDone => 'हो गया';

  @override
  String get shellEditLayout => 'पैनल व्यवस्था बदलें';

  @override
  String get shellEnd => 'अंत';

  @override
  String get shellExitMode =>
      'प्रस्तुति मोड, पैनल व्यवस्था बदलना या विवरण से बाहर';

  @override
  String get shellExitPresent => 'बाहर निकलें';

  @override
  String get shellFixedLahiri => 'लाहिड़ी · मध्यम राहु · राशि-भाव';

  @override
  String get shellGradeHint =>
      'जन्म-समय शुद्धि श्रेणी (AA, A, B, C, DD) और उसकी अनिश्चितता';

  @override
  String get shellHouse => 'भाव';

  @override
  String get shellHousesWholeSign => 'राशि-भाव (पूर्ण राशि)';

  @override
  String get shellInspector => 'विवरण';

  @override
  String get shellInspectorEmpty =>
      'विवरण और स्रोत देखने के लिए कोई ग्रह, भाव या दशा अवधि चुनें।';

  @override
  String get shellKey => 'कुंजी';

  @override
  String get shellKeyFacts => 'मुख्य तथ्य';

  @override
  String get shellLevel => 'स्तर';

  @override
  String get shellLongitude => 'भोगांश';

  @override
  String get shellLord => 'स्वामी';

  @override
  String get shellMatchWith => 'इससे मिलान';

  @override
  String get shellMinutes => 'मिनट';

  @override
  String get shellMoveLeft => 'बाएँ ले जाएँ';

  @override
  String get shellMoveRight => 'दाएँ ले जाएँ';

  @override
  String get shellNarrower => 'संकरा करें';

  @override
  String get shellNextValue => 'अगला मान';

  @override
  String get shellNoRules => 'इस कुंडली में मौजूद कोई नियम इससे जुड़ा नहीं है।';

  @override
  String get shellNodeMean => 'मध्यम';

  @override
  String get shellNodeTrue => 'स्पष्ट';

  @override
  String get shellOccupants => 'स्थित ग्रह';

  @override
  String get shellOptionsUsed => 'प्रयुक्त विकल्प';

  @override
  String get shellOverlay => 'ऊपर रखें (द्वि-चक्र)';

  @override
  String get shellPeriods => 'अवधियाँ';

  @override
  String get shellPresent => 'प्रस्तुति मोड';

  @override
  String get shellRemovePane => 'पैनल हटाएँ';

  @override
  String get shellReopenSession => 'पिछला सत्र फिर खोलें';

  @override
  String get shellResetLayout => 'मूल व्यवस्था';

  @override
  String get shellRulesPresent => 'मौजूद नियम';

  @override
  String get shellRunningDasha => 'वर्तमान दशा';

  @override
  String get shellSource => 'स्रोत';

  @override
  String get shellSourceEphemeris =>
      'Swiss Ephemeris (निरयण, प्रोफ़ाइल का अयनांश); नक्षत्र और उप स्वामी: के.पी. तालिका';

  @override
  String get shellStart => 'आरंभ';

  @override
  String get shellStepLarger => 'बड़ा समय-चरण';

  @override
  String get shellStepSmaller => 'छोटा समय-चरण';

  @override
  String get shellTithi => 'तिथि';

  @override
  String get shellTransitPositions => 'गोचर स्थितियाँ';

  @override
  String shellUntil(String date) {
    return '$date तक';
  }

  @override
  String get shellWeekday => 'वार';

  @override
  String get shellWider => 'चौड़ा करें';

  @override
  String get shellYearSaura => 'सौर वर्ष (365.2422 दिन)';

  @override
  String get shellYearSavana => 'सावन वर्ष (360 दिन)';

  @override
  String get shellYearSidereal => 'नाक्षत्र वर्ष (365.25636 दिन)';

  @override
  String get shellAyanamsaKpNew => 'के.पी. न्यू';

  @override
  String get shellAyanamsaKpOld => 'के.पी. पुरातन';

  @override
  String get shellAyanamsaLahiri => 'लाहिड़ी';

  @override
  String get shellAyanamsaRaman => 'रमन';

  @override
  String get shellHousesPlacidus => 'प्लेसिडस';

  @override
  String get shellHousesSripati => 'श्रीपति';

  @override
  String shellKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'horary': 'प्रश्न कुंडली (अभी)',
      'transit': 'गोचर',
      'other': '$kind',
    });
    return '$_temp0';
  }

  @override
  String get shellProfileKp => 'के.पी.';

  @override
  String get shellProfileParashari => 'पाराशरी (लाहिड़ी)';

  @override
  String get shellSunriseAstronomical => 'खगोलीय';

  @override
  String get shellSunriseCrc => 'बिंब मध्य, अपवर्तन सहित';

  @override
  String get shellSunriseHindu => 'हिंदू (बिंब मध्य)';

  @override
  String shellZoneRule(String rule) {
    String _temp0 = intl.Intl.selectLogic(rule, {
      'iana': 'समय क्षेत्र डेटाबेस',
      'lmt': 'स्थान का स्थानीय माध्य समय',
      'manual': 'स्वयं लिखा',
      'other': 'ऐतिहासिक स्थानीय नियम',
    });
    return '$_temp0';
  }

  @override
  String get uiDetails => 'विवरण';

  @override
  String get uiErrorCompute => 'इस कुंडली के लिए यह गणना नहीं हो सकी।';

  @override
  String uiSpan(int y, int m, int d) {
    return '$y वर्ष $m मास $d दिन';
  }

  @override
  String shellTzFold(String when) {
    return '$when यहाँ घड़ी पर दो बार आया (घड़ियाँ पीछे की गईं): नीचे एक विकल्प चुनें।';
  }

  @override
  String shellTzGap(String when) {
    return '$when यहाँ घड़ी पर कभी नहीं आया (घड़ियाँ आगे की गईं): नीचे एक विकल्प चुनें।';
  }

  @override
  String get shellTzLmt =>
      'यहाँ मानक समय से पहले का समय: स्थान का स्थानीय माध्य समय लिया गया; दूसरा विकल्प क्षेत्र-नगर का माध्य समय है।';

  @override
  String get shellTzNearChange =>
      'घड़ी बदलने के 3 घंटे के भीतर, जिसका सही समय पक्का दर्ज नहीं है: दूसरे विकल्प भी देखें।';

  @override
  String get shellPlanetColours => 'ग्रहों के रंग';

  @override
  String get frameBirthData => 'जन्म विवरण';

  @override
  String get frameRecent => 'हाल की';

  @override
  String get frameSearch => 'खोज';

  @override
  String get frameNewLive => 'नई कुंडली · लाइव पूर्वावलोकन';

  @override
  String get frameEditLive => 'जन्म विवरण संपादन · लाइव';

  @override
  String get framePreview => 'पूर्वावलोकन · सहेजा नहीं';

  @override
  String get frameSaveOpen => 'सहेजें और खोलें';

  @override
  String get frameQuick => 'त्वरित';

  @override
  String get frameQuickHint => 'उदा. नाम, तारीख, समय, स्थान, फिर Enter';

  @override
  String frameEg(String value) {
    return 'उदा. $value';
  }

  @override
  String get frameMore => 'और: शुद्धता, प्रोफ़ाइल, फ़ोल्डर, टिप्पणी';

  @override
  String frameNowAt(String place) {
    return 'अभी · $place';
  }

  @override
  String get frameUntitled => 'बिना नाम';

  @override
  String frameChanges(String list) {
    return 'बदलाव: $list';
  }

  @override
  String get frameNoChanges => 'लग्न, चंद्र या दशा में कोई बदलाव नहीं';

  @override
  String get frameChangedHere => 'इस कुंडली के लिए बदला';

  @override
  String frameSetFor(String setting, String value) {
    return '$setting: $value, इस कुंडली के लिए';
  }

  @override
  String get frameUndo => 'पूर्ववत करें';

  @override
  String frameSameAsLast(String place) {
    return 'पिछला स्थान: $place';
  }

  @override
  String get frameHomePlace => 'घर का स्थान';

  @override
  String get frameHomeHelp =>
      'ऐप इस स्थान की अभी की कुंडली पर खुलता है। इसे कभी भी ⚙ से बदलें।';

  @override
  String get frameSetHome => 'घर का स्थान चुनें…';

  @override
  String get frameHomeNotSet => 'घर का स्थान नहीं चुना';

  @override
  String get frameDisplay => 'प्रदर्शन और भाषा';

  @override
  String get frameLayoutButton => 'लेआउट';

  @override
  String get frameStyle => 'शैली';

  @override
  String get frameTime => 'समय';

  @override
  String get frameYear => 'वर्ष';

  @override
  String get shellAvakhada => 'अवकहड़ा';

  @override
  String get shellBirth => 'जन्म';

  @override
  String get shellColC => 'अ';

  @override
  String get shellColH => 'भाव';

  @override
  String get shellColNl => 'न.स्वा.';

  @override
  String get shellColPa => 'पद';

  @override
  String get shellColPl => 'ग्रह';

  @override
  String get shellColR => 'व';

  @override
  String get shellColSl => 'उ.स्वा.';

  @override
  String shellDaysLeft(int n, String lord, String level) {
    return '$lord $level: $n दिन शेष';
  }

  @override
  String get shellFewerLevels => 'कम स्तर';

  @override
  String get shellGana => 'गण';

  @override
  String get shellJumpToNow => 'अभी पर जाएँ';

  @override
  String get shellMoreLevels => 'अधिक स्तर';

  @override
  String get shellNadi => 'नाड़ी';

  @override
  String get shellNakshatraLord => 'नक्षत्र स्वामी';

  @override
  String get shellNameSyllable => 'नामाक्षर';

  @override
  String get shellPaya => 'पाया';

  @override
  String shellPeriodsIn(String sub, String lord, String level) {
    return '$lord $level में $sub';
  }

  @override
  String get shellPlanets => 'ग्रह स्पष्ट';

  @override
  String get shellRasiLord => 'राशि स्वामी';

  @override
  String get shellTatva => 'तत्व';

  @override
  String get shellVarna => 'वर्ण';

  @override
  String get shellVashya => 'वश्य';

  @override
  String get shellYoni => 'योनि';

  @override
  String get shellYunja => 'युंजा';

  @override
  String get uiChangePanel => 'पैनल बदलें';

  @override
  String get uiFindPanel => 'पैनल खोजें: D9, नवांश, दशा…';

  @override
  String get uiNext => 'अगला';

  @override
  String get uiPanelMenu => 'पैनल मेनू';

  @override
  String get uiPrevious => 'पिछला';

  @override
  String get matchPickPartner =>
      'साथी की कुंडली चुनें या नई बनाएँ: 36 गुणों का अष्टकूट मिलान, दोष और मांगलिक यहाँ दिखेंगे।';

  @override
  String get shellToggleRail => 'साइडबार दिखाएँ या छिपाएँ';

  @override
  String get shellKpFixed =>
      'के.पी. प्लेसिडस भाव और अपना अयनांश लेता है: के.पी. न्यू, जब तक के.पी. दृश्य की सेटिंग्स में न बदला जाए';

  @override
  String get flowRepeated => 'दोहराव';

  @override
  String get flowRepeatedInImport =>
      'इस आयात में पहले भी है (वही नाम और जन्म समय); अचयनित';

  @override
  String get flowSharePdf => 'PDF शेयर करें';

  @override
  String reportModel(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'brief': 'ग्राहक सारांश',
      'technical': 'पूर्ण तकनीकी',
      'kp': 'के.पी.',
      'match': 'मिलान',
      'traditional': 'पारंपरिक कुंडली',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportModelLabel => 'मॉडल';

  @override
  String reportPage(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'cover': 'मुखपृष्ठ',
      'birth': 'जन्म विवरण',
      'charts': 'लग्न + नवांश',
      'chandra': 'चंद्र कुंडली',
      'bhava_chalit': 'भाव चलित',
      'positions': 'ग्रह स्पष्ट',
      'positions_lords': 'ग्रह स्पष्ट, स्वामी सहित',
      'avakhada': 'अवकहड़ा चक्र',
      'panchang': 'जन्म समय पंचांग',
      'vargas': 'षोडशवर्ग (16)',
      'shadbala': 'षड्बल',
      'ashtakavarga': 'अष्टकवर्ग',
      'dasha_current': 'वर्तमान दशा',
      'dasha_table': 'विंशोत्तरी (2 स्तर)',
      'kp': 'के.पी. भाव संधि और कारक',
      'transit': 'आज का गोचर',
      'yogas_key': 'प्रमुख योग',
      'yogas': 'सभी योग, स्रोत सहित',
      'phal': 'फलादेश',
      'explain': 'कुंडली समझें',
      'match': 'मिलान (अष्टकूट)',
      'notes': 'टिप्पणी',
      'provenance': 'गणना का विवरण',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportPages => 'पृष्ठ';

  @override
  String get reportPaper => 'कागज़';

  @override
  String reportPaperName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'a4': 'A4',
      'us_letter': 'लेटर',
      'a5': 'A5',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportTheme => 'रूप';

  @override
  String reportThemeName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'plain': 'सादा',
      'traditional': 'पारंपरिक',
      'saffron': 'केसरिया',
      'other': '$id',
    });
    return '$_temp0';
  }

  @override
  String get reportColour => 'रंगीन';

  @override
  String get reportBw => 'श्वेत-श्याम';

  @override
  String get reportFamily => 'परिवार विवरण';

  @override
  String get reportFather => 'पिता';

  @override
  String get reportMother => 'माता';

  @override
  String get reportGotra => 'गोत्र';

  @override
  String get reportPartner => 'मिलान पृष्ठ के लिए साथी';

  @override
  String get reportPartnerNeeded =>
      'मिलान पृष्ठ छापने के लिए साथी की कुंडली चुनें।';

  @override
  String get reportPrint => 'प्रिंट';

  @override
  String get reportShare => 'शेयर';

  @override
  String get reportPrintOpened =>
      'PDF सिस्टम व्यूअर में खुली है; वहीं से प्रिंट करें।';

  @override
  String get chartLabels => 'कुंडली और तालिका के नाम';

  @override
  String get chartLabelsUi => 'UI की भाषा में';

  @override
  String get chartLabelsEn => 'English';

  @override
  String get chartLabelsHi => 'देवनागरी';

  @override
  String get matchComputing => 'मिलान की गणना हो रही है…';

  @override
  String get shellAspectedBy => 'दृष्टि डालने वाले';

  @override
  String get shellAspectsGiven => 'दृष्टि भावों पर';

  @override
  String get shellHitAspect => 'दृष्टि';

  @override
  String get shellHitIn => 'राशि में';

  @override
  String shellHitsIntro(String sign) {
    return 'अगले 12 महीनों में $sign में या उस पर दृष्टि डालते मंगल, गुरु, शनि, राहु और केतु';
  }

  @override
  String get shellNoHits => 'अगले 12 महीनों में कोई नहीं।';

  @override
  String get shellTabFacts => 'तथ्य';

  @override
  String get shellTabHits => 'गोचर स्पर्श';

  @override
  String get shellTabStrength => 'बल';

  @override
  String get shellYearSauraShort => 'सौर';

  @override
  String get shellYearSavanaShort => 'सावन';

  @override
  String get shellYearSiderealShort => 'नाक्षत्र';

  @override
  String get mobileSwapCharts => 'जन्म कुंडली और उसके गोचर के बीच बदलें';

  @override
  String get kpRpNow => 'अभी के शासक ग्रह';

  @override
  String get kpTabOverview => 'कुंडली, कारक और शासक ग्रह';

  @override
  String get strengthLordCells =>
      'बृहत् पाराशर होरा शास्त्र में यह वर्ग राशि नहीं, स्वामी देता है: हर स्वामी का एक खाना, उसके भाग वाले ग्रह उसमें';

  @override
  String get timeDashaTimeline => 'दशा समयरेखा';

  @override
  String get timeSecondSystem => 'दूसरी पद्धति';

  @override
  String get timeTimelineHint =>
      'समय-सूचक वहाँ ले जाने के लिए किसी तिथि पर क्लिक करें; गोचर कुंडली उसके साथ चलती है।';

  @override
  String get step1s => '1 सेकंड';

  @override
  String get step10min => '10 मिनट';

  @override
  String get step1w => '1 सप्ताह';

  @override
  String get stepLagnaNavamsa => 'लग्न नवांश';

  @override
  String get stepLagnaRashi => 'लग्न राशि';

  @override
  String get stepMoonNakshatra => 'चंद्र नक्षत्र';

  @override
  String stepIngress(String planet) {
    return '$planet राशि प्रवेश';
  }

  @override
  String get stepDasha => 'दशा परिवर्तन';

  @override
  String get stepNone => '3 वर्ष में ऐसा कोई परिवर्तन नहीं';

  @override
  String get timePlay => 'चलाएँ';

  @override
  String get timePause => 'रोकें';

  @override
  String get timeLive => 'लाइव';

  @override
  String get timeGoToDate => 'दिनांक पर जाएँ';

  @override
  String get timeGoToDateHint => 'DD-MM-YYYY HH:MM';

  @override
  String get timeDateInvalid => 'दिनांक DD-MM-YYYY HH:MM के रूप में लिखें';

  @override
  String get timeGo => 'जाएँ';

  @override
  String get timeMoving => 'चलता है';

  @override
  String get timeMovingBirth => 'जन्म (शोधन)';

  @override
  String get timeRectify => 'जन्म समय शोधन करें';

  @override
  String rectifyBanner(String time, String delta) {
    return 'शोधन: $time ($delta), सहेजा नहीं';
  }

  @override
  String get rectifySave => 'समय सहेजें';

  @override
  String get rectifyDiscard => 'छोड़ें';

  @override
  String get rectifyHints => 'संकेत';

  @override
  String get rectifyHintsTitle => 'जन्म समय शोधन संकेत';

  @override
  String get rectifyHintsNote =>
      'जन्म समय के पास लग्न, नवांश लग्न, चंद्र पद और अंतर्दशा कब बदलते हैं। किसी पर जाकर कुंडली देखें; समय तभी सहेजा जाता है जब आप \"समय सहेजें\" दबाएँ।';

  @override
  String get rectifyWindow => 'अवधि';

  @override
  String rectifyWindowValue(String n) {
    return '±$n मिनट';
  }

  @override
  String rectifyNone(String n) {
    return '±$n मिनट में कोई परिवर्तन नहीं';
  }

  @override
  String get rectifyStepTo => 'वहाँ जाएँ';

  @override
  String rectifyKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'lagna_sign': 'लग्न',
      'd9_lagna': 'नवांश लग्न',
      'moon_pada': 'चंद्र पद',
      'antardasha': 'अंतर्दशा',
      'other': '$kind',
    });
    return '$_temp0';
  }

  @override
  String get rectifyFactor => 'घटक';

  @override
  String get rectifyChange => 'परिवर्तन';

  @override
  String get rectifyAt => 'समय';

  @override
  String get timeHoras => 'होरा';

  @override
  String get timeHoraLord => 'स्वामी';

  @override
  String get timeMoonrise => 'चंद्रोदय';

  @override
  String get timeMoonset => 'चंद्रास्त';

  @override
  String get timeNoneThatDay => 'इस दिन नहीं';

  @override
  String get timeTaraBala => 'तारा बल';

  @override
  String get timeChandraBala => 'चंद्र बल';

  @override
  String timeTaraName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'janma': 'जन्म',
      'sampat': 'सम्पत्',
      'vipat': 'विपत्',
      'kshema': 'क्षेम',
      'pratyari': 'प्रत्यरि',
      'sadhaka': 'साधक',
      'vadha': 'वध',
      'maitra': 'मैत्र',
      'atimaitra': 'अतिमैत्र',
      'other': '$name',
    });
    return '$_temp0';
  }

  @override
  String timeBalaVerdict(String v) {
    String _temp0 = intl.Intl.selectLogic(v, {
      'good': 'शुभ',
      'bad': 'अशुभ',
      'mixed': 'मिश्र',
      'other': '$v',
    });
    return '$_temp0';
  }

  @override
  String timeTaraValue(String name, String n, String round, String verdict) {
    return '$name (9 में $n, आवृत्ति $round): $verdict';
  }

  @override
  String timeChandraValue(String house, String verdict) {
    return 'जन्म चंद्र से भाव $house: $verdict';
  }

  @override
  String get timeBalaNote =>
      'समय पर तारा और चंद्र बल, जन्म चंद्र से लाहिड़ी पर गिने (मुहूर्त चिन्तामणि 4.1, 4.11-12; वेध नहीं लगाया)।';

  @override
  String get kpStrong => 'बलवान';

  @override
  String get kpStrongLegend =>
      'गाढ़ा और ● = बलवान: इसके नक्षत्र में कोई ग्रह नहीं। – = इस स्तर पर कोई नहीं।';

  @override
  String get kpByHouse => 'भाव अनुसार';

  @override
  String get kpByPlanet => 'ग्रह अनुसार';

  @override
  String get kpKsk => 'केएसके (कृष्णमूर्ति)';

  @override
  String get uxAColNl => 'नक्षत्रेश';

  @override
  String get uxAColSl => 'उप-स्वामी';

  @override
  String uxBAgoDays(int n) {
    return '$n दिन पहले';
  }

  @override
  String uxBAgoHours(int n) {
    return '$n घंटे पहले';
  }

  @override
  String uxBAgoMinutes(int n) {
    return '$n मिनट पहले';
  }

  @override
  String get uxBChartForNow => 'अभी की कुंडली';

  @override
  String get uxBWholeSignViews =>
      'वर्ग, बल, अष्टकवर्ग, जैमिनी और योग भाव राशि से गिनते हैं: इनकी विधियाँ राशियों पर हैं';

  @override
  String get uxBGroupCharts => 'कुंडलियाँ';

  @override
  String get uxBGroupTime => 'समय';

  @override
  String get uxBGroupViews => 'दृश्य';

  @override
  String get uxBJustNow => 'अभी';

  @override
  String get uxBLastUsed => 'अंतिम उपयोग';

  @override
  String get uxBMoreColumns => 'लग्न, चंद्र और दशा स्तम्भ';

  @override
  String get uxBStepMoves => 'चरण से बदले';

  @override
  String get uxBTransitTime => 'गोचर समय';

  @override
  String get uxCWholeSignHouses => 'भाव राशि से (ये विधियाँ राशियाँ गिनती हैं)';

  @override
  String get shellChalitCaption =>
      'ग्रह श्रीपति भाव में, संधियों के बीच (रमन, मैनुअल अध्याय 10)';

  @override
  String uxCMatchGood(String score) {
    return 'शुभ · 36 में से $score (18 से अधिक)';
  }

  @override
  String uxCMatchBad(String score) {
    return 'अशुभ · 36 में से $score, 18 से अधिक चाहिए';
  }

  @override
  String get uxCFaultStands => 'दोष बना है, निरस्त नहीं';

  @override
  String get uxCArudhas => 'आरूढ़';

  @override
  String get uxCKarakas => 'कारक';

  @override
  String get uxCYearSaura => 'सौर';

  @override
  String uxCDaysHours(int d, int h) {
    return '$d दिन $h घंटे';
  }

  @override
  String get uxCFilters => 'फ़िल्टर';

  @override
  String get uxCList => 'सूची';

  @override
  String get uxDAllPeriods => 'सभी अवधियाँ';

  @override
  String uxEPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'report': 'इस रिपोर्ट में',
      'basics': 'मूल विवरण',
      'charts': 'कुंडलियाँ',
      'timing': 'दशा और गोचर',
      'detailed': 'विस्तृत',
      'other': '$group',
    });
    return '$_temp0';
  }

  @override
  String get uxEFitWidth => 'पूरी चौड़ाई';

  @override
  String get uxEFitPage => 'पूरा पृष्ठ';

  @override
  String get dataAutoCopies => 'स्वचालित प्रतियाँ';

  @override
  String get dataAutoCopiesHelp =>
      'जिस दिन ऐप खुलता है, उस दिन कुंडली डेटाबेस की एक प्रति बनती है; अंतिम 5 इसी उपकरण पर रखी जाती हैं।';

  @override
  String get dataBackup => 'कुंडली डेटाबेस का बैकअप लें';

  @override
  String get dataBackupFailed => 'बैकअप नहीं लिखा जा सका';

  @override
  String get dataBackupHelp =>
      'हर कुंडली, टैग और सेटिंग वाली एक फ़ाइल। इसे इस उपकरण के अलावा कहीं और रखें।';

  @override
  String get dataBackupSaved => 'बैकअप सहेजा गया';

  @override
  String get dataBackupTooNew =>
      'यह बैकअप ऐप के नए संस्करण से बना है; इसे पुनर्स्थापित करने के लिए ऐप अपडेट करें।';

  @override
  String get dataChooseFile => 'फ़ाइल चुनें…';

  @override
  String get dataCopied => 'कॉपी किया गया';

  @override
  String get dataCopy => 'कॉपी करें';

  @override
  String dataCopyBefore(String date) {
    return 'पुनर्स्थापना से पहले, $date';
  }

  @override
  String dataCopyDaily(String date) {
    return 'दैनिक प्रति, $date';
  }

  @override
  String get dataCopyDetails => 'विवरण कॉपी करें';

  @override
  String get dataErrorLog => 'त्रुटि लॉग';

  @override
  String get dataErrorLogEmpty => 'कोई त्रुटि दर्ज नहीं।';

  @override
  String get dataErrorLogHelp =>
      'त्रुटियाँ केवल इसी उपकरण की एक फ़ाइल में लिखी जाती हैं; कुछ भी भेजा नहीं जाता। समस्या बताते समय इसे साझा करें।';

  @override
  String get dataExportCsv => 'CSV में निर्यात करें';

  @override
  String get dataMerge => 'मिलाएँ';

  @override
  String dataMerged(int n) {
    return 'मिलाया गया: $n कुंडलियाँ जोड़ी या अपडेट की गईं';
  }

  @override
  String get dataNotBackup =>
      'यह फ़ाइल पढ़ने योग्य कुंडली डेटाबेस बैकअप नहीं है।';

  @override
  String get dataReplace => 'बदलें';

  @override
  String get dataRestore => 'बैकअप से पुनर्स्थापित करें…';

  @override
  String get dataRestoreFailed => 'पुनर्स्थापित नहीं हो सका';

  @override
  String get dataRestoreHelp =>
      'बदलें: कुंडली डेटाबेस बैकअप जैसा हो जाता है। मिलाएँ: जो कुंडलियाँ यहाँ नहीं हैं वे जुड़ती हैं; जहाँ दोनों में कुंडली है, नई प्रति रखी जाती है। दोनों में पहले वर्तमान डेटाबेस की एक प्रति सहेजी जाती है।';

  @override
  String dataRestoreSummary(int n, String date) {
    return '$n कुंडलियाँ, अंतिम बदलाव $date';
  }

  @override
  String get dataRestoreTitle => 'यह बैकअप पुनर्स्थापित करें?';

  @override
  String dataRestored(int n) {
    return 'पुनर्स्थापित: $n कुंडलियाँ';
  }

  @override
  String get dataSaveShare => 'सहेजें या साझा करें';

  @override
  String get dataView => 'देखें';

  @override
  String get dataYourData => 'आपका डेटा';

  @override
  String get licences => 'लाइसेंस';

  @override
  String get sourceCode => 'स्रोत कोड';

  @override
  String get timeYearSiderealYear => 'नाक्षत्र वर्ष (365.256364 दिन)';

  @override
  String get timeYearTropicalYear => 'सायन 365.24219';

  @override
  String get shellYearSiderealYear => 'नाक्षत्र वर्ष (365.256364 दिन)';

  @override
  String get shellProfileSidereal => 'लाहिड़ी, नाक्षत्र वर्ष';

  @override
  String get shellYearSiderealYearShort => 'नाक्षत्र (J2000)';

  @override
  String get brandAddress => 'पता या शहर';

  @override
  String get brandChooseSignature => 'हस्ताक्षर चुनें…';

  @override
  String get brandEmail => 'ई-मेल';

  @override
  String get brandHindiHelp =>
      'हिन्दी रिपोर्ट और हिन्दी स्क्रीन पर ये छपते हैं; ख़ाली हों तो अंग्रेज़ी वाले।';

  @override
  String get brandLaterInSettings =>
      'यह आपकी रिपोर्ट पर छपता है और ऐप में दिखता है। इसे बाद में सेटिंग्स में बदल सकते हैं।';

  @override
  String brandMadeFor(String name) {
    return '$name के लिए बनाया गया';
  }

  @override
  String get brandMonogram => 'मोनोग्राम';

  @override
  String get brandMonogramDisc => 'C · चक्र';

  @override
  String get brandMonogramHelp =>
      'आपके नाम के आद्याक्षरों से बना; जब कोई लोगो न चुना हो तब।';

  @override
  String get brandMonogramRing => 'A · वलय';

  @override
  String get brandMonogramSeal => 'B · मुहर';

  @override
  String get brandName => 'नाम';

  @override
  String get brandNameHi => 'हिन्दी में नाम';

  @override
  String get brandNameNeeded => 'लेटरहेड छापने के लिए नाम लिखें।';

  @override
  String get brandNoSignature =>
      'नहीं: रिपोर्ट में हस्ताक्षर के लिए रेखा रहती है';

  @override
  String get brandPhone => 'फ़ोन / व्हाट्सऐप';

  @override
  String get brandPreparedBy =>
      'रिपोर्ट के अंत में “तैयारकर्ता”, तिथि और हस्ताक्षर';

  @override
  String get brandPreview => 'लेटरहेड का पूर्वावलोकन';

  @override
  String get brandRemoveSignature => 'हस्ताक्षर हटाएँ';

  @override
  String get brandSignature => 'हस्ताक्षर';

  @override
  String get brandSignatureSet => 'हस्ताक्षर लगा है';

  @override
  String get brandTitle => 'उपाधि या योग्यता';

  @override
  String get brandTitleHi => 'हिन्दी में उपाधि';

  @override
  String get brandTitleHint => 'जैसे ज्योतिषाचार्य';

  @override
  String get brandLogoHelp =>
      'चिह्न छोटी जगहों पर (साइड बार, ऊपर की पट्टी, रिपोर्ट के बाद के पृष्ठ); नाम सहित लोगो रिपोर्ट के पहले पृष्ठ के ऊपर, छपे नाम की जगह।';

  @override
  String get brandWordmark => 'नाम सहित लोगो (चौड़ा)';

  @override
  String get brandNoWordmark => 'नहीं: चिह्न और नाम साथ-साथ छपते हैं';

  @override
  String brandWordmarkSet(int kb) {
    return 'नाम सहित लोगो लगा है ($kb KB)';
  }

  @override
  String get brandChooseWordmark => 'नाम सहित लोगो चुनें…';

  @override
  String get brandRemoveWordmark => 'नाम सहित लोगो हटाएँ';

  @override
  String get brandWebsite => 'वेबसाइट';

  @override
  String brandWelcome(String name) {
    return 'स्वागत है, $name';
  }

  @override
  String brandWindowTitle(String name) {
    return 'फलित — $name';
  }

  @override
  String get brandYourPractice => 'आपकी प्रैक्टिस';

  @override
  String get kpTabCuspSubLords => 'भाव संधि उप स्वामी';

  @override
  String get kpTabEphemeris => 'के.पी. परिवर्तन सारणी';

  @override
  String get kpCuspSubLordsTitle => 'भाव संधि के उप स्वामी और उनके कारक भाव';

  @override
  String get kpSubLordSignifies => 'उप स्वामी के कारक भाव';

  @override
  String get kpCuspTapHint =>
      'किसी भाव संधि को चुनें: उसकी शृंखला और स्रोत दिखेंगे।';

  @override
  String kpOccupiesOwns(int house, String owns) {
    return 'भाव $house में; स्वामी: $owns';
  }

  @override
  String kpCuspChain(int n) {
    return 'भाव संधि $n: उप स्वामी की शृंखला';
  }

  @override
  String kpSubInStarOf(String planet) {
    return '$planet इसके नक्षत्र में';
  }

  @override
  String kpThroughStarLord(String planet) {
    return 'नक्षत्र स्वामी $planet द्वारा';
  }

  @override
  String kpItself(String planet) {
    return 'स्वयं $planet';
  }

  @override
  String get kpByLevel => 'भाव कारक सारणी में';

  @override
  String get kpCuspSubSources =>
      'केएसके, रीडर III: भाव संधि का उप स्वामी तय करता है कि उस भाव का फल मिलेगा या नहीं (पृ. 136, 144-145); ग्रह उन भावों का कारक है जिनमें उसका नक्षत्र स्वामी और वह स्वयं स्थित हैं या जिनके वे स्वामी हैं (पृ. 144-146); कारक स्तर (पृ. 182)।';

  @override
  String get kpPreviousDay => 'पहले';

  @override
  String get kpNextDay => 'बाद में';

  @override
  String get kpDays => 'दिन';

  @override
  String get kpOtherPlanets => 'अन्य ग्रह';

  @override
  String get kpWithSubSub => 'उप-उप (लग्न, चंद्र)';

  @override
  String get kpStar => 'नक्षत्र';

  @override
  String get kpSub => 'उप';

  @override
  String get kpSubSub => 'उप-उप';

  @override
  String get kpTime => 'समय';

  @override
  String get kpEnters => 'प्रवेश';

  @override
  String kpEphemerisTitle(int n) {
    return 'राशि, नक्षत्र और उप परिवर्तन ($n)';
  }

  @override
  String kpEphemerisNote(String zone) {
    return 'समय $zone में, जब ग्रह नए भाग में प्रवेश करता है; स्वामी उसी नए भाग के हैं। लग्न कुंडली के स्थान के लिए। (व) = वक्री गति से प्रवेश।';
  }

  @override
  String get kpNodeFromProfile => 'राहु-केतु कुंडली की प्रोफ़ाइल के अनुसार';

  @override
  String get kpHoraryQuestion => 'प्रश्न';

  @override
  String kpHoraryMomentAt(String moment, String place) {
    return 'क्षण और स्थान: $moment, $place';
  }

  @override
  String get kpHorarySave => 'प्रश्न सहेजें';

  @override
  String kpHorarySavedOn(String moment) {
    return '$moment का सहेजा प्रश्न';
  }

  @override
  String get kpHoraryNew => 'नया प्रश्न';

  @override
  String get kpHoraryLog => 'इस कुंडली के प्रश्न';

  @override
  String get kpHoraryLogEmpty =>
      'इस कुंडली के लिए अभी कोई प्रश्न नहीं सहेजा गया।';

  @override
  String get kpHoraryNo => 'सं.';

  @override
  String get kpHoraryOpen => 'खोलने के लिए चुनें';

  @override
  String get rulesPhal => 'फलादेश';

  @override
  String rulesPhalAntar(String planet, String maha, String from, String to) {
    return '$maha महादशा में $planet अंतर्दशा · $from – $to';
  }

  @override
  String get rulesPhalDasha => 'वर्तमान दशा फल';

  @override
  String get rulesPhalDraft =>
      'फलादेश का हिन्दी अनुवाद अंग्रेज़ी पाठ का प्रारूप है; ज्योतिषी द्वारा समीक्षा शेष है।';

  @override
  String rulesPhalHouse(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '1': 'प्रथम भाव',
      '2': 'द्वितीय भाव',
      '3': 'तृतीय भाव',
      '4': 'चतुर्थ भाव',
      '5': 'पंचम भाव',
      '6': 'षष्ठ भाव',
      '7': 'सप्तम भाव',
      '8': 'अष्टम भाव',
      '9': 'नवम भाव',
      '10': 'दशम भाव',
      '11': 'एकादश भाव',
      '12': 'द्वादश भाव',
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
    return '$house ($sign): भावेश $planet $lordHouse में';
  }

  @override
  String get rulesPhalHouses => 'भाव और भावेश';

  @override
  String get rulesPhalIntro =>
      'इस कुंडली की PDF रिपोर्ट वाले फल: भाव राशि अनुसार, दशा समय-सूचक के अनुसार। हर फल के साथ उसका स्रोत है।';

  @override
  String rulesPhalLagna(String sign) {
    return '$sign लग्न';
  }

  @override
  String rulesPhalMaha(String planet, String from, String to) {
    return '$planet महादशा · $from – $to';
  }

  @override
  String get rulesPhalNext => 'आगामी अंतर्दशाएँ';

  @override
  String get rulesPhalNone =>
      'यहाँ प्रयुक्त शास्त्रीय ग्रंथों का कोई फल यहाँ लागू नहीं होता।';

  @override
  String rulesPhalPlanetIn(String planet, String house, String sign) {
    return '$planet: $house में, $sign राशि में';
  }

  @override
  String get rulesPhalPlanets => 'ग्रह फल';

  @override
  String get reportPhalDetail => 'फलादेश का विस्तार';

  @override
  String get reportPhalSummary => 'सार';

  @override
  String get reportPhalFull => 'पूर्ण';

  @override
  String get rulesPhalWhy => 'इस कुंडली में:';

  @override
  String get rulesPhalSupports => 'अनुकूल पक्ष';

  @override
  String get rulesPhalWatch => 'सावधानी के पक्ष';

  @override
  String get rulesPhalTiming => 'समय';

  @override
  String get rulesPhalBoth =>
      'यहाँ ग्रंथ दोनों पक्ष बताते हैं। कौन-सा पक्ष प्रबल होगा, यह पूरी कुंडली और ज्योतिषी के विवेक पर निर्भर है।';

  @override
  String get rulesPhalNakshatraSec => 'जन्म नक्षत्र';

  @override
  String rulesPhalNakshatra(String nakshatra, String pada) {
    return 'चंद्र $nakshatra नक्षत्र में, चरण $pada';
  }

  @override
  String rulesPhalGocharSec(String date) {
    return '$date को वर्तमान गोचर';
  }

  @override
  String rulesPhalGochar(String planet, String date) {
    return '$planet · $date तक';
  }

  @override
  String get brandDraftNotice => 'रिपोर्ट में प्रारूप-अनुवाद की सूचना छापें';

  @override
  String get brandDraftNoticeHelp =>
      'हिन्दी फलादेश और योग पाठ प्रारूप अनुवाद हैं। ऐप में यह हमेशा दिखता है; रिपोर्ट में तभी छपता है जब यह चालू हो।';

  @override
  String get timeHoraMethod => 'होरा';

  @override
  String get timeHoraEqual => 'समान';

  @override
  String get timeHoraKala => 'काल होरा (उदित क्रांतिवृत्त से)';

  @override
  String get timeHoraEqualNote =>
      'समान होरा: सूर्योदय से सूर्यास्त और सूर्यास्त से अगले सूर्योदय तक, प्रत्येक के 12 भाग; पहली होरा वार स्वामी की। यह पंचांगों की प्रचलित परंपरा है; इसका कोई शास्त्रीय श्लोक नहीं मिला।';

  @override
  String get timeHoraKalaNote =>
      'उदित क्रांतिवृत्त से काल होरा: लग्न के सूर्य से हर 15° और आगे जाने पर नई होरा (मुहूर्त मार्तण्ड, विवाह 32; मुहूर्त चिंतामणि 1.55 की पीयूषधारा टीका में उद्धृत विवाह वृंदावन)।';

  @override
  String get bookMuhurtaChintamani => 'मुहूर्त चिंतामणि';

  @override
  String get navReadings => 'फलादेश';

  @override
  String get reportTapToRead => 'पूरी स्क्रीन पर पढ़ने के लिए पेज पर टैप करें';

  @override
  String get reportBookBphs => 'बृहत् पाराशर होरा शास्त्र';

  @override
  String get entryPickPlace => 'सूची से स्थान चुनें';

  @override
  String get entryDiscardTitle => 'बदलाव छोड़ें?';

  @override
  String get entryKeepEditing => 'भरना जारी रखें';

  @override
  String get entryDiscard => 'छोड़ें';

  @override
  String get entryDupTitle => 'पहले से मौजूद?';

  @override
  String get entryDupHelp =>
      'इन सहेजी गई कुंडलियों में जन्म तिथि वही है और समय पास है, साथ में मिलता-जुलता नाम या पास का स्थान।';

  @override
  String get entryOpenExisting => 'मौजूदा खोलें';

  @override
  String get entrySaveAnyway => 'फिर भी सहेजें';

  @override
  String get entryPickDate => 'दिनांक चुनें';

  @override
  String get entryPickTime => 'समय चुनें';

  @override
  String get entrySexForMatch => 'मिलान के लिए लिंग बताएँ';

  @override
  String get backupSaveToFolder => 'फ़ोल्डर में सहेजें';

  @override
  String get backupShare => 'शेयर करें';

  @override
  String backupLastOut(String date) {
    return 'पिछला बैकअप ऐप से बाहर सहेजा गया: $date';
  }

  @override
  String get backupNeverOut =>
      'अभी तक कोई बैकअप ऐप से बाहर नहीं सहेजा गया। फ़ोल्डर में सहेजें या शेयर करें (ड्राइव, ई-मेल), ताकि फ़ोन खोने पर भी कुंडलियाँ बची रहें।';

  @override
  String get dbAdvanced => 'उन्नत';

  @override
  String get dbAllColumns => 'सभी कॉलम';

  @override
  String get dbAlreadyInDb =>
      'शायद डेटाबेस में पहले से है (वही जन्म, मिलता-जुलता नाम या पास का स्थान); अचयनित';

  @override
  String get dbProfilesHelp =>
      'किसी गणना-पद्धति को चुनकर उसे नई कुंडलियों के लिए मानक बनाएँ। हर कुंडली अपनी पद्धति रखती है; उसे कुंडली से बदलें।';

  @override
  String chartvChartLabel(String style) {
    return '$style कुंडली';
  }

  @override
  String get horaryMomentNow => 'अभी का समय लें';

  @override
  String get horaryMomentChange => 'क्षण बदलें';

  @override
  String get horaryMomentNote =>
      'नए प्रश्न का क्षण पूछने का समय है: प्रश्न लिखते समय लिया जाता है, और सहेजते समय फिर से, जब तक आप स्वयं न बदलें।';

  @override
  String dashaGoToDate(String date) {
    return 'इस तिथि पर जाएँ ($date)';
  }

  @override
  String dashaTapToOpen(String sub) {
    return 'इसकी $sub देखने के लिए टैप करें';
  }

  @override
  String dashaShowSubs(String level, String lord) {
    return '$lord में $level';
  }

  @override
  String get dashaPath => 'दशा क्रम';

  @override
  String dashaDaysLeftOn(int n, String lord, String level, String date) {
    return '$date को $lord $level: $n दिन शेष';
  }

  @override
  String get v102dManglik => 'मांगलिक';

  @override
  String get v102dBookRaman => 'बी.वी. रमन';

  @override
  String get v102dBookBrihatSamhita => 'बृहत् संहिता';

  @override
  String get v102dBookSaravali => 'सारावली';

  @override
  String get v102dBookLaghuParashari => 'लघु पाराशरी';

  @override
  String get v102dBookJatakaParijata => 'जातक पारिजात';

  @override
  String get v102dBookAdawal => 'अदावल';

  @override
  String get v102dBookMonierWilliams => 'मोनियर-विलियम्स';

  @override
  String get v102dBookSewellDikshit => 'सीवेल और दीक्षित';

  @override
  String get v102dBookNarasimhaRao => 'पी.वी.आर. नरसिम्हा राव';

  @override
  String get v102dRefMishra => 'मिश्र क्रमांकन';

  @override
  String get v102dRefChapter => 'अ.';

  @override
  String get v102dRefPage => 'पृ.';

  @override
  String get v102dRefVerse => 'श्लो.';

  @override
  String get v102dRefItem => 'क्र.';

  @override
  String get v102vEventChoose => 'घटना चुनें';

  @override
  String get v102vEventSearch => 'घटना खोजें';

  @override
  String get v102vEventCommon => 'आम प्रश्न';

  @override
  String get v102vEventAll => 'सभी घटनाएं';

  @override
  String get v102vEventNeeded =>
      'निर्णय देखने के लिए चुनें कि प्रश्न किस घटना के बारे में है।';

  @override
  String v102vHoraryName(int n) {
    return 'प्रश्न $n';
  }

  @override
  String get v102vHoraryPlace => 'प्रश्न का स्थान';

  @override
  String get v102vHoraryPlaceChange => 'स्थान बदलें';

  @override
  String get v102vHoraryNumbered => 'के.पी. प्रश्न (1–249)';

  @override
  String get v102vFrozen => 'रोका गया';

  @override
  String get v102vAllMahas => 'सभी महादशाएं';

  @override
  String get v102dPlaceHindi => 'हिंदी नाम';

  @override
  String v102dPlaceHindiSuggest(String name) {
    return 'सुझाव: $name — उपयोग करें';
  }

  @override
  String get v102dPlaceHindiHelp => 'खाली: हिंदी में भी अंग्रेज़ी नाम दिखेगा।';

  @override
  String get sendPhone => 'मोबाइल';

  @override
  String get sendPhoneHint => '+91 98765 43210 (कोड न हो तो भारत)';

  @override
  String get sendPhoneBad => 'मोबाइल नंबर सही नहीं: 10 अंक, या + और देश का कोड';

  @override
  String get sendEmail => 'ई-मेल';

  @override
  String get sendEmailBad => 'ई-मेल पता सही नहीं';

  @override
  String get sendWhatsApp => 'WhatsApp पर भेजें';

  @override
  String get sendByEmail => 'ई-मेल पर भेजें';

  @override
  String get sendOtherApps => 'अन्य ऐप';

  @override
  String get sendOpenChat => 'चैट खोलें';

  @override
  String get sendCopyNumber => 'नंबर कॉपी करें';

  @override
  String get sendNumberCopied => 'नंबर कॉपी हुआ';

  @override
  String get sendTitle => 'रिपोर्ट भेजें';

  @override
  String get sendMore => 'भेजने के और तरीके';

  @override
  String get sendHow =>
      'WhatsApp PDF के साथ खुलेगा: वहाँ ग्राहक चुनें। Android अपने आप किसी एक चैट में फ़ाइल नहीं डाल सकता।';

  @override
  String get sendHowNumber =>
      'पहले नंबर कॉपी करें, फिर WhatsApp की खोज में चिपकाएँ।';

  @override
  String get sendNoWhatsApp => 'WhatsApp नहीं मिला: कोई ऐप चुनें।';

  @override
  String sendEmailBody(String file) {
    return 'आपकी रिपोर्ट संलग्न है ($file)।';
  }

  @override
  String sendAttachSaved(String path) {
    return 'ई-मेल खुला: सहेजी गई PDF $path जोड़ें';
  }

  @override
  String get sendNoMailApp => 'कोई मेल ऐप नहीं खुला';

  @override
  String get sendResend => 'पिछली रिपोर्ट फिर भेजें';

  @override
  String sendResendOn(String date) {
    return 'पिछली रिपोर्ट फिर भेजें ($date)';
  }

  @override
  String get sendSent => 'भेजी गई रिपोर्टें';

  @override
  String get sendNoneSent => 'अभी कोई रिपोर्ट नहीं भेजी';

  @override
  String sendVia(String via) {
    String _temp0 = intl.Intl.selectLogic(via, {
      'whatsapp': 'WhatsApp',
      'email': 'ई-मेल',
      'share': 'शेयर',
      'save': 'सहेजी',
      'other': '$via',
    });
    return '$_temp0';
  }

  @override
  String get sendClient => 'ग्राहक विवरण';

  @override
  String get sendPlaceHindiEdit => 'हिंदी नाम बदलें';

  @override
  String get chart11PinVargas => 'वर्ग जोड़ें या हटाएं';

  @override
  String chart11ThirdTab(String name) {
    return 'तीसरा टैब: $name';
  }

  @override
  String get chart11TextBigger => 'अक्षर बड़े करें';

  @override
  String get chart11TextSmaller => 'अक्षर छोटे करें';

  @override
  String get chart11DarkMode => 'गहरी थीम';

  @override
  String get chart11LightMode => 'हल्की थीम';

  @override
  String get chart11StepLook => 'अक्षर का आकार और थीम';

  @override
  String get chart11TextSize => 'अक्षर का आकार';

  @override
  String get chart11SizeNormal => 'सामान्य';

  @override
  String get chart11SizeLarge => 'बड़ा';

  @override
  String get chart11SizeHuge => 'बहुत बड़ा';

  @override
  String get chart11KpDaily => 'क्या आप रोज़ के.पी. देखते हैं?';

  @override
  String get chart11KpDailyHelp =>
      'फ़ोन पर नीचे की पट्टी में गोचर की जगह के.पी. आएगा। बाद में बदलने के लिए उस टैब को देर तक दबाएं।';

  @override
  String get chart11Ruling => 'शासक';

  @override
  String homeToday(String place) {
    return 'आज · $place';
  }

  @override
  String get homeSearchHint => 'नाम से ग्राहक खोजें (हिंदी या अंग्रेज़ी)';

  @override
  String get homeResults => 'खोज परिणाम';

  @override
  String get homeHorary => 'प्रश्न';

  @override
  String get homeMatch => 'मिलान';

  @override
  String get homeClipFill => 'क्लिपबोर्ड से भरें';

  @override
  String chart11HoraryTitle(String place) {
    return 'प्रश्न (अभी, $place)';
  }

  @override
  String get chart11HoraryLogStandalone => 'बिना कुंडली के प्रश्न';

  @override
  String get chart11HoraryLogStandaloneEmpty =>
      'अभी कोई प्रश्न नहीं सहेजा गया।';

  @override
  String get sendThirdTab => 'फ़ोन: तीसरा टैब';

  @override
  String get v111AmPmCheck =>
      'सुबह या शाम? संदेश में नहीं लिखा है: समय जाँचें।';

  @override
  String v111Tomorrow(String time) {
    return 'कल $time';
  }

  @override
  String get v111ReplaceForm =>
      'यह फ़ॉर्म नए साझा विवरण से बदलें? यहाँ के आपके बदलाव मिट जाएंगे।';

  @override
  String get v111Replace => 'बदलें';

  @override
  String v111SentVia(String via) {
    String _temp0 = intl.Intl.selectLogic(via, {
      'whatsapp': 'WhatsApp में खोली (पुष्टि नहीं)',
      'email': 'ई-मेल में खोली (पुष्टि नहीं)',
      'share': 'साझा किया (पुष्टि नहीं)',
      'save': 'सहेजी',
      'other': '$via',
    });
    return '$_temp0';
  }

  @override
  String get v111MatchPickFirst => 'मिलान: वर या वधू चुनें';

  @override
  String get v111Display => 'दिखावट (अक्षर, थीम, भाषा)';

  @override
  String get onb2Previous => 'पिछला';

  @override
  String get onb2NextChoice => 'अगला विकल्प';

  @override
  String get onb2PickPlace => 'स्थान चुनें';

  @override
  String get home2Now => 'अभी';

  @override
  String get home2Clients => 'ग्राहक';

  @override
  String get home2NowChart => 'अभी की कुंडली';

  @override
  String get home2Backup => 'बैकअप';

  @override
  String get home2Import => 'आयात';

  @override
  String get home2Tools => 'सुविधाएँ';

  @override
  String get home2Recent => 'हाल के ग्राहक';

  @override
  String get home2SeeAll => 'सभी देखें';

  @override
  String home2PickFor(String what) {
    return '$what: ग्राहक चुनें';
  }

  @override
  String get home2FirstTitle => 'पहली कुंडली बनाएँ';

  @override
  String get home2FirstBody =>
      'नाम, जन्म तिथि, समय और स्थान भरें। हर कुंडली यहीं सहेजी जाती है, अगली बार के लिए।';

  @override
  String get home2Restore => 'बैकअप से लाएँ';

  @override
  String get home2Remove => 'हाल की सूची से हटाएँ';

  @override
  String get home2Open => 'कुंडली खोलें';

  @override
  String get home2Search => 'ग्राहक खोजें';

  @override
  String get home2GroupAnalysis => 'विश्लेषण';

  @override
  String get home2GroupTools => 'उपकरण';

  @override
  String get home2Hora => 'होरा';

  @override
  String get home2TransitChart => 'गोचर कुंडली';

  @override
  String get uxcCall => 'कॉल करें';

  @override
  String get uxcWhatsApp => 'WhatsApp चैट';

  @override
  String get uxcEmail => 'ई-मेल लिखें';

  @override
  String get uxcNewReport => 'नई रिपोर्ट';

  @override
  String get uxcOpenChart => 'कुंडली खोलें';

  @override
  String get uxcAddPhone => 'मोबाइल नंबर जोड़ें';

  @override
  String get uxcRunningDasha => 'चल रही दशा';

  @override
  String get uxcCharts => 'कुंडलियाँ';

  @override
  String get uxcBirthChart => 'जन्म कुंडली';

  @override
  String get uxcContact => 'संपर्क';

  @override
  String uxcAge(int n) {
    return '$n वर्ष';
  }

  @override
  String uxcTrashed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n कुंडलियाँ कूड़ेदान में भेजी गईं',
      one: '1 कुंडली कूड़ेदान में भेजी गई',
    );
    return '$_temp0';
  }

  @override
  String get uxcOpenFailed => 'इसे खोलने वाला कोई ऐप नहीं मिला';

  @override
  String get uxcNoEmail => 'पता सहेजा नहीं है: ई-मेल ऐप में लिखें';

  @override
  String get uxcSendHowShort => 'WhatsApp में ग्राहक की चैट आपको चुननी होगी';

  @override
  String uxcStep(int n, int total, String name) {
    return 'चरण $n / $total · $name';
  }

  @override
  String get uxcSelectMode => 'चुनें';

  @override
  String get uxcMore => 'और विकल्प';

  @override
  String get uxcNoQuestions => 'अभी कोई प्रश्न नहीं';

  @override
  String get uxvTransitNow => 'अभी का गोचर';

  @override
  String uxvMatchDoshaStands(String score) {
    return '36 में से $score (18 से अधिक), पर दोष बना है';
  }

  @override
  String uxvHoraryReason(
    String cusp,
    String lord,
    String support,
    String negate,
  ) {
    return 'भाव $cusp का उप-स्वामी $lord: पक्ष में $support; विपक्ष में $negate';
  }

  @override
  String get uxvEventMore => 'और…';

  @override
  String get uxvKpTabChart => 'कुंडली';

  @override
  String get uxvKpTabCusps => 'संधि';

  @override
  String get uxvKpTabPromise => 'वचन';

  @override
  String get uxvKpTabTable => 'सारणी';

  @override
  String uxvDashaGoStart(String date) {
    return 'समय इस अवधि की शुरुआत पर करें ($date)';
  }

  @override
  String uxvTimeHeld(String date) {
    return 'समय $date पर रोका गया';
  }

  @override
  String get uxvUndo => 'पूर्ववत करें';

  @override
  String get uxvTransitShown => 'गोचर दृश्य';

  @override
  String get uxvKpStarShort => 'नक्षत्र';

  @override
  String get uxvKpSubShort => 'उप';

  @override
  String get uxvKpSubSubShort => 'उप-उप';

  @override
  String get pol1PickCityPrompt => 'आज का पंचांग देखने के लिए अपना शहर चुनें';

  @override
  String get pol1PickCity => 'शहर चुनें';

  @override
  String get pol1ChangeCity => 'शहर बदलें…';

  @override
  String get pol1HomeTitle => 'आपका शहर';

  @override
  String get pol1HomeHelp =>
      'आज का पंचांग, राहु काल, होरा और अभी की कुंडली इसी शहर के लिए बनते हैं। इसे कभी भी बदल सकते हैं।';

  @override
  String get pol1Now => 'अभी';

  @override
  String get pol1AllClients => 'सभी ग्राहक';

  @override
  String get pol1Display => 'दिखावट';

  @override
  String pol1ChartCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n कुंडलियाँ',
      one: '1 कुंडली',
      zero: 'कोई कुंडली नहीं',
    );
    return '$_temp0';
  }

  @override
  String get pol1EmptyDb =>
      'अभी कोई कुंडली नहीं। नई कुंडली बनाएँ, या अपने ग्राहकों की .jhd, CSV या .kundli.json फ़ाइलों से आयात करें।';

  @override
  String get pol3Appearance => 'दिखावट';

  @override
  String get pol3AppearanceSub => 'थीम, अक्षर का आकार, कुंडली शैली, भाषा';

  @override
  String get pol3Calculation => 'गणना';

  @override
  String pol3CalculationSub(String profile) {
    return 'नई कुंडलियाँ: $profile';
  }

  @override
  String get pol3Reports => 'रिपोर्ट';

  @override
  String get pol3ReportsSub => 'लोगो, हस्ताक्षर, लेटरहेड';

  @override
  String get pol3DataBackup => 'डेटा और बैकअप';

  @override
  String get pol3DataSub => 'बैकअप, पुनर्स्थापना, आयात, निर्यात';

  @override
  String get pol3AboutApp => 'ऐप के बारे में';

  @override
  String pol3AboutSub(String version) {
    return 'संस्करण $version · लाइसेंस · स्रोत कोड';
  }

  @override
  String get pol3PracticeSub => 'रिपोर्ट पर आपका नाम और संपर्क';

  @override
  String get pol3HomeHelp =>
      'होम पर आज का पंचांग इसी स्थान का दिखेगा। इसे कभी भी बदलें।';

  @override
  String get pol3Version => 'संस्करण';

  @override
  String get pol2Bride => 'वधू';

  @override
  String pol2MatchChoose(String slot) {
    return '$slot चुनें';
  }

  @override
  String get pol2ReportType => 'रिपोर्ट का प्रकार';

  @override
  String pol2ReportTypeInfo(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'brief': 'जन्म विवरण, लग्न व नवांश कुंडली, ग्रह स्पष्ट, चालू दशा, प्रमुख योग और संक्षिप्त फलादेश',
      'technical': 'सभी तालिकाएँ: षोडशवर्ग, षड्बल, अष्टकवर्ग, विंशोत्तरी (2 स्तर), के.पी., गोचर और स्रोत सहित सभी योग',
      'kp': 'जन्म विवरण, कुंडली, के.पी. भाव संधि और कारक, विंशोत्तरी दशा',
      'match':
          'वर-वधू का अष्टकूट गुण मिलान, दोष और मांगलिक, दोनों के जन्म विवरण',
      'traditional': 'मुखपृष्ठ, जन्म समय पंचांग, अवकहड़ा चक्र, लग्न व चंद्र कुंडली, ग्रह स्पष्ट, दशा और फलादेश',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get hsNewTitle => 'नई कुंडली बनाएँ';

  @override
  String get hsNewSub => 'जन्म तिथि, समय और स्थान से';

  @override
  String get hsMineTitle => 'मेरी कुंडलियाँ';

  @override
  String get hsMineSub => 'सहेजी गई कुंडलियाँ देखें';

  @override
  String get hsMatch => 'कुंडली मिलान';

  @override
  String get hsPanchang => 'आज का पंचांग';

  @override
  String get hsAsk => 'प्रश्न पूछें';

  @override
  String get hsToday => 'आज';

  @override
  String get hsRecent => 'हाल में देखी गई कुंडलियाँ';

  @override
  String get hsWelcomeTitle => 'फलित में आपका स्वागत है';

  @override
  String get hsWelcomeBody =>
      'जन्म तिथि, समय और स्थान से कुंडली बनाइए। ग्रह, दशा, मिलान और पंचांग, सब आपके फ़ोन पर, बिना इंटरनेट के भी।';

  @override
  String get hsFirst => 'अपनी पहली कुंडली बनाएँ';

  @override
  String get hsSearch => 'कुंडली खोजें';

  @override
  String get hsSearchHint => 'नाम या फ़ोन नंबर से खोजें';

  @override
  String get hsNowChart => 'अभी की कुंडली';

  @override
  String get hsImport => 'कुंडलियाँ आयात करें';

  @override
  String get hsBackup => 'अभी बैकअप लें';

  @override
  String get modeBasic => 'सामान्य';

  @override
  String get modePro => 'ज्योतिषी';

  @override
  String get modeTitle => 'मोड';

  @override
  String modeRow(String mode) {
    return 'मोड: $mode';
  }

  @override
  String get modeBasicHelp =>
      'अपनी कुंडली, चल रही दशा, पंचांग और मिलान, सरल शब्दों में';

  @override
  String get modeProHelp =>
      'हर पद्धति और गणना: के.पी., वर्ग, बल, सभी दशाएँ, ग्राहक के साधन';

  @override
  String get modeWho => 'आप कौन हैं?';

  @override
  String get modeWhoHelp => 'एक चुनें। इसे कभी भी सेटिंग्स में बदल सकते हैं।';

  @override
  String get modeBasicCard => 'सामान्य उपयोगकर्ता';

  @override
  String get modeBasicCardSub => 'अपनी और परिवार की कुंडली, सरल शब्दों में';

  @override
  String get modeProCard => 'ज्योतिषी';

  @override
  String get modeProCardSub =>
      'प्रैक्टिस के लिए: के.पी., वर्ग, बल, हर दशा और ग्राहक के साधन';

  @override
  String modeSwitched(String mode) {
    return '$mode मोड चालू';
  }

  @override
  String modeSwitchTo(String mode) {
    return '$mode मोड पर जाएँ';
  }

  @override
  String get modeGroupMine => 'रिपोर्ट और कुंडलियाँ';

  @override
  String get undTab => 'समझें';

  @override
  String get undTitle => 'कुंडली समझें';

  @override
  String get undWho => 'आप कौन हैं';

  @override
  String get undMoonSign => 'चंद्र राशि';

  @override
  String get undDasha => 'अभी की दशा';

  @override
  String get undDoshas => 'दोष';

  @override
  String get undYogas => 'प्रमुख योग';

  @override
  String get undNow => 'अभी क्या चल रहा है';

  @override
  String get undAreas => 'जीवन के क्षेत्र';

  @override
  String get undAreaNature => 'स्वभाव';

  @override
  String get undAreaCareer => 'करियर';

  @override
  String get undAreaWealth => 'धन';

  @override
  String get undAreaFamily => 'विवाह-परिवार';

  @override
  String get undAreaHealth => 'स्वास्थ्य';

  @override
  String get undAreaEducation => 'शिक्षा';

  @override
  String get undAreaFortune => 'भाग्य-धर्म';

  @override
  String undMore(int n) {
    return '+ $n और';
  }

  @override
  String get undDetails => 'विवरण';

  @override
  String get undShowClient => 'ग्राहक को दिखाएँ';

  @override
  String undNext(String date, String chain) {
    return 'अगला बदलाव: $date से $chain';
  }

  @override
  String get undPresent => 'है';

  @override
  String get undAbsent => 'नहीं';

  @override
  String get undCancelled => 'शमित';

  @override
  String get undCancellation => 'भंग';

  @override
  String get undModernBelief => 'आधुनिक मान्यता, शास्त्रीय ग्रंथों में नहीं';

  @override
  String get undModern => 'आधुनिक';

  @override
  String undFromMoon(String planet, int house, String sign) {
    return '$planet चंद्र राशि से भाव $house में ($sign)';
  }

  @override
  String get undDhaiya => 'ढैय्या';

  @override
  String get undNoDosha => 'इनमें से कोई दोष इस कुंडली में नहीं है';

  @override
  String get undNoYoga => 'सूची का कोई योग इस कुंडली में नहीं बनता';

  @override
  String undAllYogas(int n) {
    return 'सभी योग ($n)';
  }

  @override
  String get undDashaTable => 'दशा तालिका';

  @override
  String undLagnaLord(String planet, int house) {
    return 'लग्नेश $planet भाव $house में';
  }

  @override
  String undNakLord(String planet) {
    return 'नक्षत्र स्वामी $planet';
  }

  @override
  String undPlaced(String planet, String sign, String deg, int house) {
    return '$planet: $sign $deg, भाव $house';
  }

  @override
  String get undDisclaimer =>
      'यह पृष्ठ बताता है कि शास्त्रीय ग्रंथ इस कुंडली के लिए क्या संकेत देते हैं; यह निश्चित भविष्यवाणी नहीं है। कोई महत्त्वपूर्ण निर्णय केवल इसके आधार पर न लें।';

  @override
  String get undHealthNote => 'स्वास्थ्य समस्या में डॉक्टर से सलाह लें।';

  @override
  String get rfRelieved => 'शमित';

  @override
  String rfKpInPro(String mode) {
    return 'के.पी. प्रश्न $mode मोड में हैं';
  }

  @override
  String get exfUncertainTime =>
      'जन्म समय अनिश्चित है; लग्न पर आधारित बातें बदल सकती हैं।';

  @override
  String exfKemaHouses(int h2, String p2, int h12, String p12) {
    return 'चंद्र से दूसरे (भाव $h2) में $p2; बारहवें (भाव $h12) में $p12।';
  }

  @override
  String get exfKemaNone => 'मंगल से शनि तक कोई ग्रह नहीं';

  @override
  String exfDashaPlain(String maha, String antar) {
    return '$maha की महादशा में $antar की अंतर्दशा';
  }

  @override
  String exfDashaMaha(String maha) {
    return '$maha की महादशा';
  }

  @override
  String exfSadeSatiNext(String date) {
    return 'अगली साढ़े साती $date से आरंभ होगी';
  }

  @override
  String exfSadeSatiEnds(String date) {
    return 'यह साढ़े साती $date को समाप्त होगी';
  }

  @override
  String exfKemaEmpty(int h2, int h12) {
    return 'चंद्र से न दूसरे (भाव $h2) में और न बारहवें (भाव $h12) में मंगल से शनि तक कोई ग्रह है।';
  }

  @override
  String bscUntil(String time) {
    return '$time तक';
  }

  @override
  String get bscMatchNotAlone => 'विवाह का निर्णय केवल गुण-मिलान पर न करें।';
}
