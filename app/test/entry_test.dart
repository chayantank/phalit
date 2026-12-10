import 'package:app/data/db.dart';
import 'package:app/data/engine.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<Future<ChartRecord?> Function()> _host(WidgetTester t,
    {bool now = false, ChartDb? db, Size size = const Size(1200, 1400), bool requireSex = false, Engine? engine}) async {
  ChartRecord? result;
  var done = false;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async {
          result = await showBirthEntry(c, engine ?? FakeEngine(), profileId: 'parashari_lahiri', now: now, db: db,
              requireSex: requireSex);
          done = true;
        },
        child: const Text('go'),
      ),
    ),
  ));
  return () async {
    expect(done, isTrue);
    return result;
  };
}

/// The text field on the same form line as [label] (labels sit beside their fields).
Finder _field(String label) => find
    .descendant(of: find.ancestor(of: find.text(label).first, matching: find.byType(Row)).first, matching: find.byType(TextField))
    .first;

void main() {
  test('date and time parsing', () {
    expect(parseDate('1984-03-12'), DateTime.utc(1984, 3, 12));
    expect(parseDate('12-03-1984'), DateTime.utc(1984, 3, 12));
    expect(parseDate('31/02/1984'), isNull);
    expect(parseTime('06:40'), (6, 40, 0));
    expect(parseTime('6:40:15 pm'), (18, 40, 15));
    expect(parseTime('12:05am'), (0, 5, 0));
    expect(parseTime('13:00 pm'), isNull);
    expect(parseTime('24:00'), isNull);
    expect(parseDate('15 Aug 1947'), DateTime.utc(1947, 8, 15));
    expect(parseDate('15-aug-1947'), DateTime.utc(1947, 8, 15));
    expect(parseDate('August 15, 1947'), DateTime.utc(1947, 8, 15));
    expect(parseDate('1947/08/15'), DateTime.utc(1947, 8, 15));
    expect(parseDate('15 Foo 1947'), isNull);
    expect(parseTime('6 pm'), (18, 0, 0));
    expect(parseTime('18.40'), (18, 40, 0));
    expect(parseTime('6'), isNull); // a bare hour needs am/pm
    expect(parseQuickLine('15 Aug 1947 00:00 Delhi'), ('', DateTime.utc(1947, 8, 15), (0, 0, 0), 'Delhi'));
    expect(parseQuickLine('Ramesh Kumar 12-03-1984 6:40 am Pune, India'),
        ('Ramesh Kumar', DateTime.utc(1984, 3, 12), (6, 40, 0), 'Pune, India'));
    expect(parseQuickLine('Pune 1984'), isNull);
  });

  testWidgets('quick entry fills the fields, picks the place; the next chart offers that place, never fills it',
      (t) async {
    var result = await _host(t);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(_field('Quick entry'), 'nonsense');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(find.textContaining('Could not find a date'), findsOneWidget);
    await t.enterText(_field('Quick entry'), 'Ramesh Kumar 12 Mar 1984 6:40 am Pune');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.textContaining('UTC+05:30'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget); // the weekday beside the date
    await t.tap(find.textContaining('More:')); // accuracy, profile, folder, notes are folded
    await t.pumpAndSettle();
    await t.enterText(_field('± minutes'), 'ten');
    await t.pump();
    expect(find.text('Whole minutes, 0 to 1440'), findsOneWidget);
    await t.tap(find.textContaining('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Missing:'), findsOneWidget); // invalid uncertainty blocks saving
    await t.enterText(_field('± minutes'), '10');
    await t.tap(find.textContaining('Save'));
    await t.pumpAndSettle();
    final c = (await result())!;
    expect((c.name, c.birthLocal, c.placeId, c.uncertaintyMin), ('Ramesh Kumar', '1984-03-12T06:40:00', pune.id, 10));

    result = await _host(t);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('Pune, Maharashtra'), findsNothing); // not silently pre-filled
    await t.tap(find.text('Same as last: Pune, Maharashtra'));
    await t.pumpAndSettle();
    expect(find.text('Pune, Maharashtra'), findsOneWidget);
  });

  testWidgets('enter a chart: atlas pick, zone resolved, saved with UT', (t) async {
    final result = await _host(t);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(_field('Name'), 'Ramesh Kumar');
    await t.enterText(_field('Date'), '1984-03-12');
    await t.enterText(_field('Local time'), '06:40');
    await t.enterText(_field('Place'), 'pu');
    await t.pump();
    expect(find.textContaining('Pune, Maharashtra'), findsWidgets);
    await t.testTextInput.receiveAction(TextInputAction.done); // Enter picks the top hit
    await t.pumpAndSettle();
    expect(find.textContaining('UTC+05:30'), findsOneWidget);
    expect(find.text('No warnings'), findsOneWidget);
    expect(find.text('Ascendant'), findsOneWidget); // live preview
    await t.tap(find.textContaining('Save'));
    await t.pumpAndSettle();
    final c = (await result())!;
    expect(c.name, 'Ramesh Kumar');
    expect(c.birthLocal, '1984-03-12T06:40:00');
    expect(c.utcOffsetS, 19800);
    expect(c.tzChoice!['source_rule'], 'iana:Asia/Kolkata');
    expect(c.placeId, pune.id);
  });

  testWidgets('ambiguous clock time: saving needs an explicit choice', (t) async {
    final result = await _host(t);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(_field('Name'), 'Fold');
    await t.enterText(_field('Date'), '14-05-1942');
    await t.enterText(_field('Local time'), '11:30 pm');
    await t.enterText(_field('Place'), 'kol');
    await t.pump();
    await t.tap(find.textContaining('Kolkata, West Bengal'));
    await t.pumpAndSettle();
    expect(find.textContaining('choose one reading'), findsOneWidget);
    await t.tap(find.textContaining('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Missing: Time zone'), findsOneWidget); // still open
    await t.tap(find.textContaining('UTC+06:30'));
    await t.pump();
    await t.tap(find.textContaining('Save'));
    await t.pumpAndSettle();
    final c = (await result())!;
    expect(c.utcOffsetS, 23400);
    expect(c.birthLocal, '1942-05-14T23:30:00');
  });

  testWidgets('now chart fills the current time and marks it horary', (t) async {
    final result = await _host(t, now: true);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.textContaining('Horary (chart for now)'), findsWidgets);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await result(), isNull);
  });

  testWidgets('phone: an incomplete save keeps every field, marks what is missing; Back asks before discarding',
      (t) async {
    final result = await _host(t, size: const Size(412, 915), engine: _TwoHits());
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(_phoneField('Name'), 'Ramesh Kumar');
    await t.enterText(_phoneField('Place'), 'bhopal'); // typed, not picked: two matches
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Ramesh Kumar'), findsOneWidget); // the form is still there, as typed
    expect(find.text('Pick the place from the list'), findsOneWidget);
    expect(find.text('Required'), findsNWidgets(2)); // date and time
    expect(find.textContaining('Pune, Maharashtra'), findsWidgets); // the matches stay open
    expect(t.takeException(), isNull);
    final banner = t.getRect(find.textContaining('Missing:'));
    expect(banner.top, greaterThan(500)); // in the footer, not over the status bar
    await t.binding.handlePopRoute(); // Back
    await t.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await t.pumpAndSettle();
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(await result(), isNull);
  });

  testWidgets('a place typed but not picked is taken when it is the one match; gender starts unset', (t) async {
    final result = await _host(t);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Male')).selected, isFalse);
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Female')).selected, isFalse);
    await t.enterText(_field('Name'), 'Ramesh Kumar');
    await t.enterText(_field('Date'), '12-03-1984');
    await t.enterText(_field('Local time'), '06:40');
    await t.enterText(_field('Place'), 'Pune');
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final c = (await result())!;
    expect((c.placeId, c.sex), (pune.id, null));
  });

  testWidgets('a matchmaking partner needs the gender', (t) async {
    final result = await _host(t, requireSex: true);
    await t.pump();
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(_field('Quick entry'), 'Sunita Verma 22-03-1988 14:15 Pune');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('Missing: Sex'), findsOneWidget);
    await t.tap(find.text('Female'));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect((await result())!.sex, 'f');
  });

  testWidgets('the same person again: open the saved chart or save anyway', (t) async {
    final db = ChartDb.memory();
    final a = sampleChart(); // Ramesh Kumar, Pune, 12-03-1984 06:40
    db.save(a);
    for (final (button, same) in [('Open existing', true), ('Save anyway', false)]) {
      final result = await _host(t, db: db);
      await t.pump();
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.enterText(_field('Quick entry'), 'रमेश कुमार 12-03-1984 06:45 Pune');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Already in your charts?'), findsOneWidget);
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      final c = (await result())!;
      expect(c.id == a.id, same);
    }
  });
}

/// An atlas where every search finds two places, neither of them the one typed.
class _TwoHits extends FakeEngine {
  @override
  List<Place> search(String q) => q.trim().length < 2 ? [] : [pune, kolkata];
}

/// The text field under [label] (a phone stacks labels above their fields).
Finder _phoneField(String label) => find
    .descendant(of: find.ancestor(of: find.text(label).first, matching: find.byType(Column)).first, matching: find.byType(TextField))
    .first;
