import 'package:app/entry/quick_parse.dart';
import 'package:flutter_test/flutter_test.dart';

/// Messages as clients send them (made-up names): name, date, time, place.
void main() {
  final cases = <String, (String, DateTime, (int, int, int), String)>{
    'Ramesh Kumar 15/8/1985 6:30 am Bhopal': ('Ramesh Kumar', DateTime.utc(1985, 8, 15), (6, 30, 0), 'Bhopal'),
    'Sunita Verma, 12/3/84, सुबह 6:40, भोपाल': ('Sunita Verma', DateTime.utc(1984, 3, 12), (6, 40, 0), 'भोपाल'),
    'अमित शर्मा\n03-11-92\nशाम 7:15\nइंदौर': ('अमित शर्मा', DateTime.utc(1992, 11, 3), (19, 15, 0), 'इंदौर'),
    'Name: Kavita Joshi\nDOB: 21/07/1990\nTime: 11:05 PM\nPlace: Jabalpur':
        ('Kavita Joshi', DateTime.utc(1990, 7, 21), (23, 5, 0), 'Jabalpur'),
    'नाम: राहुल तिवारी\nजन्म तिथि: १४-०२-१९९५\nजन्म समय: रात 2:20\nजन्म स्थान: सागर':
        ('राहुल तिवारी', DateTime.utc(1995, 2, 14), (2, 20, 0), 'सागर'),
    'Priya Singh DOB 5.6.2001 time 14:45 Gwalior': ('Priya Singh', DateTime.utc(2001, 6, 5), (14, 45, 0), 'Gwalior'),
    '*Mohit Gupta*\n*DOB* - 30/09/1988\n*TOB* - 05:50 am\n*POB* - Ujjain (MP)':
        ('Mohit Gupta', DateTime.utc(1988, 9, 30), (5, 50, 0), 'Ujjain (MP)'),
    'Deepa 15th August 1985, 6:30 pm, Raipur': ('Deepa', DateTime.utc(1985, 8, 15), (18, 30, 0), 'Raipur'),
    'नेहा पटेल 8 अगस्त 1979 दोपहर 1:10 बजे रीवा': ('नेहा पटेल', DateTime.utc(1979, 8, 8), (13, 10, 0), 'रीवा'),
    'Vikas Yadav born on 02-01-1975 at 4:30 AM in Satna': ('Vikas Yadav', DateTime.utc(1975, 1, 2), (4, 30, 0), 'Satna'),
    '15/08/1985 06:30 Bhopal\nRamesh Kumar': ('Ramesh Kumar', DateTime.utc(1985, 8, 15), (6, 30, 0), 'Bhopal'),
    'Anil 6:45 am 19/2/88 Vidisha': ('Anil', DateTime.utc(1988, 2, 19), (6, 45, 0), 'Vidisha'),
    'Seema Rao, March 12, 1984, 6 pm, Pune, India': ('Seema Rao', DateTime.utc(1984, 3, 12), (18, 0, 0), 'Pune, India'),
    'गीता देवी 12/12/1960 सुबह 5 बजे होशंगाबाद': ('गीता देवी', DateTime.utc(1960, 12, 12), (5, 0, 0), 'होशंगाबाद'),
    'Rohan Mehta 1999-04-23 18.20 Mumbai': ('Rohan Mehta', DateTime.utc(1999, 4, 23), (18, 20, 0), 'Mumbai'),
    'Name - Pooja Saxena, DOB - 11/11/11, Time - 9:09 am, Place - Bhopal':
        ('Pooja Saxena', DateTime.utc(2011, 11, 11), (9, 9, 0), 'Bhopal'),
    'सुरेश 7/7/77 रात 11:30 भोपाल में': ('सुरेश', DateTime.utc(1977, 7, 7), (23, 30, 0), 'भोपाल'),
    '15 Aug 1947 00:00 Delhi': ('', DateTime.utc(1947, 8, 15), (0, 0, 0), 'Delhi'),
    // romanised Hindi day parts (v1.1.0 test: "sham 5:10" became 05:10)
    'Priya Saxena 21.6.1993 sham 5:10 Sagar': ('Priya Saxena', DateTime.utc(1993, 6, 21), (17, 10, 0), 'Sagar'),
    'Pandit ji namaste, mere bete Arjun ka janam 2 March 2001 ko subah 4:45 baje Jabalpur me hua tha':
        ('Arjun', DateTime.utc(2001, 3, 2), (4, 45, 0), 'Jabalpur'),
    'Ravi 3/4/1990 time 11.30pm place Gwalior': ('Ravi', DateTime.utc(1990, 4, 3), (23, 30, 0), 'Gwalior'),
    'Meena 1/1/2000 5 बजे शाम Bhopal': ('Meena', DateTime.utc(2000, 1, 1), (17, 0, 0), 'Bhopal'),
  };
  for (final MapEntry(:key, :value) in cases.entries) {
    test(key.replaceAll('\n', ' / '), () => expect(parseQuickLine(key), value));
  }

  // every romanised day part, any case, with or without "baje"/"bje"
  final parts = {
    for (final w in ['sham', 'shaam', 'saam', 'dopahar', 'dophar', 'dupahar', 'dopehar', 'dopaher', 'dupehar', 'duphar',
      'dopahr', 'evening', 'afternoon']) w: 17,
    for (final w in ['subah', 'subha', 'subeh', 'subhe', 'suba', 'savere', 'sawere', 'savera', 'sawera', 'savre', 'prat',
      'pratah', 'praatah', 'bhor', 'morning']) w: 5,
    for (final w in ['raat', 'rat', 'raath', 'ratri', 'raatri', 'night']) w: 5, // 5 at night: after midnight
  };
  for (final MapEntry(key: w, value: h) in parts.entries) {
    for (final form in ['$w 5:10', '${w.toUpperCase()} 5:10', '${w[0].toUpperCase()}${w.substring(1)} 5 baje',
      '$w ko 5:10 bje', '5:10 $w', '5 baje $w']) {
      final m = form.contains(':') ? 10 : 0;
      test('day part: $form', () {
        expect(parseQuickLine('Asha 21.6.1993 $form Sagar'), ('Asha', DateTime.utc(1993, 6, 21), (h, m, 0), 'Sagar'));
        expect(quickTimeUnsure('Asha 21.6.1993 $form Sagar'), isFalse);
      });
    }
  }

  test('romanised times from the brief', () {
    (int, int, int)? at(String t) => parseQuickLine('Asha 21.6.1993 $t Sagar')?.$3;
    expect(at('raat 11:30'), (23, 30, 0));
    expect(at('raat 1:15'), (1, 15, 0));
    expect(at('subah 6'), (6, 0, 0));
    expect(at('dopahar 2'), (14, 0, 0));
    expect(at('sham 5:10'), (17, 10, 0));
  });

  test('no day part: the time is kept as written but flagged to check', () {
    expect(parseQuickLine('Asha 21.6.1993 5:10 Sagar')?.$3, (5, 10, 0));
    expect(quickTimeUnsure('Asha 21.6.1993 5:10 Sagar'), isTrue);
    expect(quickTimeUnsure('Asha 21.6.1993 11:59 Sagar'), isTrue);
    expect(quickTimeUnsure('Asha 21.6.1993 5:10 pm Sagar'), isFalse);
    expect(quickTimeUnsure('Asha 21.6.1993 17:10 Sagar'), isFalse);
    expect(quickTimeUnsure('Asha 21.6.1993 00:10 Sagar'), isFalse);
    expect(quickTimeUnsure('Asha 21.6.1993 शाम 5:10 Sagar'), isFalse);
    expect(quickTimeUnsure('nothing here'), isFalse);
  });

  test('names that look like day parts stay names', () {
    expect(parseQuickLine('Shyam Rath 21.6.1993 5:10 pm Sagar')?.$1, 'Shyam Rath');
    expect(parseQuickLine('Sandhya 21.6.1993 5:10 Sagar')?.$3, (5, 10, 0));
  });

  test('not birth details', () {
    expect(parseQuickLine('Pune 1984'), isNull);
    expect(parseQuickLine('Call me at 6:30 tomorrow'), isNull); // no date
    expect(parseQuickLine('Meeting on 15/8/2026, Bhopal'), isNull); // no time
    expect(parseQuickLine('Phone 9876543210'), isNull);
  });
}
