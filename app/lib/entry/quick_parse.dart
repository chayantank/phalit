/// Quick entry: birth details from one typed line or a pasted/shared message ("Ramesh Kumar 15/8/1985 6:30 am
/// Bhopal", "नाम: …\nजन्म तिथि: 15-08-85\nसमय: सुबह 6:30\nस्थान: भोपाल").
library;

import 'birth_entry_dialog.dart' show parseDate, parseTime;

const _hindiMonths = ['जनवरी', 'फरवरी', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर',
  'नवंबर', 'दिसंबर'];

/// Hindi day parts before or after a clock time: 'am' (morning), 'pm' (afternoon, evening), 'night'.
const _dayParts = {
  'सुबह': 'am', 'सुबहे': 'am', 'प्रातः': 'am', 'प्रात:': 'am', 'प्रात': 'am', 'सवेरे': 'am', 'भोर': 'am',
  'दोपहर': 'pm', 'शाम': 'pm', 'सायं': 'pm', 'संध्या': 'pm', 'रात': 'night', 'रात्रि': 'night',
  // romanised (WhatsApp Hinglish) and English, matched lower-case; not names (Shyam, Sandhya, Rath)
  'subah': 'am', 'subha': 'am', 'subeh': 'am', 'subhe': 'am', 'suba': 'am', 'savere': 'am', 'sawere': 'am',
  'savera': 'am', 'sawera': 'am', 'savre': 'am', 'prat': 'am', 'pratah': 'am', 'praatah': 'am', 'bhor': 'am',
  'morning': 'am',
  'dopahar': 'pm', 'dophar': 'pm', 'dupahar': 'pm', 'dopehar': 'pm', 'dopaher': 'pm', 'dupehar': 'pm',
  'duphar': 'pm', 'dopahr': 'pm', 'afternoon': 'pm',
  'sham': 'pm', 'shaam': 'pm', 'saam': 'pm', 'evening': 'pm',
  'raat': 'night', 'rat': 'night', 'raath': 'night', 'ratri': 'night', 'raatri': 'night',
  'night': 'night',
};

/// "baje" and its kin after a clock time ("7 बजे", "7 bje", "18:45 hrs").
const _baje = {'बजे', 'baje', 'bje', 'bajhe', 'hrs', 'hrs.', 'hours'};

/// Words between a day part and its time ("शाम को 5 बजे", "sham ke 5:10").
const _ko = {'को', 'के', 'ko', 'ke', 'ki'};

/// Labels at the start of a line or after a comma ("DOB:", "जन्म स्थान -") -> the field they name.
final _label = RegExp(
    r'(?:^|(?<=[\s,;]))(name|naam|नाम|d\.?o\.?b\.?|date of birth|birth ?date|date|जन्म ?तिथि|जन्मतिथि|तिथि|तारीख|'
    r'दिनांक|t\.?o\.?b\.?|time of birth|birth ?time|time|जन्म ?समय|समय|p\.?o\.?b\.?|place of birth|birth ?place|'
    r'place|city|जन्म ?स्थान|स्थान|शहर)\s*[:=\-–]\s*',
    caseSensitive: false);

/// Filler words dropped from the ends of the name and place ("born", "at", "भोपाल में").
const _filler = {
  'born', 'on', 'at', 'in', 'dob', 'tob', 'pob', 'am', 'pm', 'hrs', 'hrs.', 'hours', 'baje', 'जन्म', 'को', 'में',
  'का', 'की', 'के', 'बजे', 'पर', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday',
  'सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार', '-', '–', ':', '|', '/',
  // chatty Hinglish ("Pandit ji namaste, mere bete Arjun ka janam … Jabalpur me hua tha") and bare labels
  'bje', 'ko', 'ka', 'ki', 'ke', 'me', 'mein', 'men', 'hua', 'hui', 'tha', 'thi', 'hai', 'janam', 'janm', 'janma',
  'namaste', 'namaskar', 'pranam', 'pandit', 'panditji', 'pandit-ji', 'ji', 'guruji', 'sir', 'hello', 'mere', 'meri',
  'mera', 'bete', 'beta', 'beti', 'putra', 'putri', 'my', 'son', 'daughter', 'name', 'time', 'place', 'city', 'date',
  'नमस्ते', 'नमस्कार', 'प्रणाम', 'पंडित', 'पंडितजी', 'जी', 'मेरे', 'मेरी', 'मेरा', 'बेटे', 'बेटा', 'बेटी', 'हुआ', 'हुई',
  'था', 'थी', 'है',
};

/// A date in a message: what [parseDate] takes, plus two-digit years ("15/8/85", "15-08-26"), Hindi month names
/// ("15 अगस्त 1985") and ordinals ("15th Aug 1985").
DateTime? _date(String s) {
  var t = s.trim().replaceAllMapped(RegExp(r'(\d)(st|nd|rd|th)\b', caseSensitive: false), (m) => m[1]!);
  for (final (i, m) in _hindiMonths.indexed) {
    t = t.replaceAll(m, ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'][i]);
  }
  t = t.replaceAll('फ़रवरी', 'feb').replaceAll('सितम्बर', 'sep').replaceAll('अक्तूबर', 'oct').replaceAll('नवम्बर', 'nov')
      .replaceAll('दिसम्बर', 'dec');
  final d = parseDate(t);
  if (d != null) return d;
  final m = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{2})$').firstMatch(t);
  if (m == null) return null;
  // two digits: this century up to this year, else the last (a birth date, or a question asked now)
  final yy = int.parse(m[3]!), now = DateTime.now().year;
  return parseDate('${m[1]}/${m[2]}/${yy <= now % 100 ? now - now % 100 + yy : now - now % 100 - 100 + yy}');
}

/// A clock time with an optional Hindi day part (Devanagari or romanised) before or after it and "बजे"/"hrs"
/// ("सुबह 6:30", "शाम 7 बजे", "sham 5:10", "5 baje raat", "6:30 am", "18:45 hrs") -> (tokens used, (h, m, s), whether
/// am/pm is certain: a day part, am/pm, or a 24-hour time).
(int, (int, int, int), bool)? _time(List<String> w, int j) {
  var i = j;
  final before = _dayParts[w[i].toLowerCase()];
  if (before != null) {
    i++;
    if (i < w.length && _ko.contains(w[i].toLowerCase())) i++;
  }
  for (final k in [2, 1]) {
    if (i + k > w.length) continue;
    final s = w.sublist(i, i + k).join(' ');
    var end = i + k;
    // "बजे" and a day part after the time, in either order ("5 baje sham", "शाम 7 बजे", "5:10 sham ko")
    String? part = before;
    var baje = false;
    for (var n = 0; n < 2 && end < w.length; n++) {
      final x = w[end].toLowerCase();
      if (!baje && _baje.contains(x)) {
        baje = true;
      } else if (part == null && _dayParts[x] != null) {
        part = _dayParts[x];
      } else {
        break;
      }
      end++;
    }
    if (before == null && part != null && end < w.length && _ko.contains(w[end].toLowerCase())) end++;
    var t = parseTime(s);
    // a bare hour is a time only with a day part or "बजे" ("शाम 7 बजे")
    if (t == null && (part != null || baje) && RegExp(r'^\d{1,2}$').hasMatch(s)) t = parseTime('$s:00');
    if (t == null) continue;
    final ampm = RegExp('[ap]', caseSensitive: false).hasMatch(s);
    if (part != null && !ampm) {
      var (h, m, sec) = t;
      if (h > 12) {
        // 24-hour clock already: the day part says nothing more
      } else if (part == 'am') {
        h %= 12;
      } else if (part == 'pm') {
        h = h == 12 ? 12 : h + 12;
      } else {
        // रात: 6-11 in the evening, 12-4 after midnight
        h = h == 12 ? 0 : (h >= 6 ? h + 12 : h);
      }
      t = (h % 24, m, sec);
    }
    return (end - j, t, part != null || ampm || t.$1 == 0 || t.$1 > 12);
  }
  return null;
}

String _clean(List<String> w) {
  var a = 0, b = w.length;
  while (a < b && _filler.contains(w[a].toLowerCase())) {
    a++;
  }
  while (b > a && _filler.contains(w[b - 1].toLowerCase())) {
    b--;
  }
  return w.sublist(a, b).join(' ').replaceAll(' ,', ',').replaceAll(RegExp(r'\s*\n\s*'), ' ').replaceAll(RegExp(r'^[\s,.;:]+|[\s,.;:]+$'), '');
}

/// Name, date, time and place from a line or a message ("Ramesh Kumar 12 Mar 1984 6:40 pm Pune"; WhatsApp forms
/// with labels, names on their own line, DD/MM/YY, "सुबह 6:30"). Name and place may be empty. Null unless both a date
/// and a time are found.
(String, DateTime, (int, int, int), String)? parseQuickLine(String s) => switch (_parse(s)) {
      (final r, _)? => r,
      null => null,
    };

/// True when [s] parses but its time says neither morning nor evening (no day part, no am/pm, hour 1-12): the form
/// asks to check it rather than guess.
bool quickTimeUnsure(String s) => _parse(s)?.$2 == false;

((String, DateTime, (int, int, int), String), bool)? _parse(String s) {
  // Devanagari digits, the danda and WhatsApp's *bold* as plain text
  var text = s.replaceAllMapped(RegExp('[०-९]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0966}').replaceAll('।', ',')
      .replaceAll('*', '');
  // labelled fields: the label goes, and a name or place label marks its line
  String? labelledName, labelledPlace;
  for (final line in text.split('\n')) {
    for (final m in _label.allMatches(line)) {
      final key = m[1]!.toLowerCase();
      final tail = line.substring(m.end);
      final next = _label.firstMatch(tail)?.start ?? tail.length;
      final rest = tail.substring(0, next).split(RegExp(r'[,;]')).first.trim();
      if (RegExp(r'^(name|naam|नाम)$').hasMatch(key)) labelledName ??= rest;
      if (RegExp(r'(place|city|स्थान|शहर|pob|p\.o\.b)').hasMatch(key)) labelledPlace ??= rest;
    }
  }
  text = text.replaceAll(_label, ' , ');
  // words; commas and line breaks kept as words of their own (they end a name or a place)
  final w = text
      .replaceAll(',', ' , ')
      .replaceAll('\n', ' \n ')
      .split(RegExp(r'[ \t]+'))
      .where((x) => x.isNotEmpty)
      .toList();
  (int, int, DateTime)? date;
  for (var j = 0; j < w.length && date == null; j++) {
    for (var i = j + 1; i <= w.length && i <= j + 5; i++) {
      if (w.sublist(j, i).contains('\n')) break;
      if (_date(w.sublist(j, i).join(' ')) case final d?) {
        date = (j, i, d);
        break;
      }
    }
  }
  if (date == null) return null;
  (int, int, (int, int, int), bool)? time;
  for (var j = 0; j < w.length && time == null; j++) {
    if (j >= date.$1 && j < date.$2) continue;
    if (_time(w.sublist(0, j < date.$1 ? date.$1 : w.length), j) case (final n, final t, final sure)?) {
      time = (j, j + n, t, sure);
    }
  }
  if (time == null) return null;
  final start = date.$1 < time.$1 ? date.$1 : time.$1, end = date.$2 > time.$2 ? date.$2 : time.$2;
  var name = _clean(w.sublist(0, start).where((x) => x != ',').toList());
  // the place: up to the next line; a name written after the details is on a line of its own
  final after = w.sublist(end);
  final cut = after.indexWhere((x) => x == '\n', after.indexWhere((x) => x != '\n' && x != ','));
  var place = _clean((cut < 0 ? after : after.sublist(0, cut)).map((x) => x == '\n' ? ',' : x).toList());
  final rest = cut < 0 ? '' : _clean(after.sublist(cut).where((x) => x != ',').toList());
  if (name.isEmpty) name = rest;
  name = labelledName ?? name;
  place = labelledPlace ?? place;
  return ((_clean(name.split(' ')), date.$3, time.$3, _clean(place.split(' '))), time.$4);
}
