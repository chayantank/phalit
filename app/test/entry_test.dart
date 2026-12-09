import 'package:app/data/db.dart';
import 'package:app/entry/birth_entry_dialog.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

Future<Future<ChartRecord?> Function()> _host(WidgetTester t, {bool now = false}) async {
  ChartRecord? result;
  var done = false;
  t.view.physicalSize = const Size(1200, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
    supportedLocales: L.supportedLocales,
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async {
          result = await showBirthEntry(c, FakeEngine(), profileId: 'parashari_lahiri', now: now);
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
    expect(find.text('Pune, Maharashtra'), findsNothing); // desktop audit P1-8: not silently pre-filled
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
}
