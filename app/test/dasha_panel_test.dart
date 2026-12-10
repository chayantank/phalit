// The running-dasha panel (phone Dasha tab): a row opens its sub-periods under a path, the date moves only through
// the labelled calendar button, pratyantars through a labelled button, and the days left name the cursor's date.
import 'package:app/data/engine.dart' show utcFromJd;
import 'package:app/l10n/app_localizations.dart';
import 'package:app/shell/panels.dart';
import 'package:app/src/rust/api/kundli.dart';
import 'package:app/ui/format.dart' show atChart, dmy;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

/// FakeEngine with the three running Vimshottari levels (Venus maha from birth), as the real engine gives them.
class _Engine extends FakeEngine {
  @override
  ChartView compute(double jdUt, double lat, double lon,
      {required String ayanamsa, required bool trueNode, required double nowJd, required String year}) {
    final v = super.compute(jdUt, lat, lon, ayanamsa: ayanamsa, trueNode: trueNode, nowJd: nowJd, year: year);
    Period at(Period p) => subPeriods(p).firstWhere((s) => s.start <= nowJd && nowJd < s.end);
    final md = (lord: 'venus', start: jdUt, end: jdUt + 7305.0);
    final ad = at(md), pd = at(ad);
    return ChartView(jdUt: v.jdUt, ayanamsa: v.ayanamsa, asc: v.asc, planets: v.planets, madhyas: v.madhyas,
        sandhis: v.sandhis, dasha: [for (final p in [md, ad, pd]) ChartDashaRow(lord: p.lord, startJd: p.start, endJd: p.end)]);
  }
}

void main() {
  testWidgets('a row opens its pratyantars; the date moves only by the calendar button; days left at the cursor',
      (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final rec = sampleChart();
    final picked = <DateTime>[];
    final f = Focused(OpenChart(rec), _Engine(), utcFromJd(rec.jdUt + 100), onCursor: picked.add);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Material(child: SizedBox(width: 400, height: 900, child: DashaPanel(f))),
    ));
    await t.pumpAndSettle();
    // the cursor is not today: the days left say from which date
    expect(find.textContaining(RegExp(r'days? left in Venus Pratyantardasha on \d\d-\d\d-\d{4}$')), findsOneWidget);
    expect(find.text('Venus Mahadasha'), findsOneWidget); // the path: All mahadashas › Venus Mahadasha
    expect(find.text('Pratyantardasha in Venus'), findsOneWidget); // the labelled way to the running pratyantars

    // a tap on the Sun antar opens its nine pratyantars, the cursor stays
    await t.tap(find.text('Sun').first);
    await t.pumpAndSettle();
    expect(picked, isEmpty);
    expect(find.text('›'), findsNWidgets(2)); // All mahadashas › Venus Mahadasha › Sun Antardasha
    expect(find.text('Sun Antardasha'), findsOneWidget);
    final sun = subPeriods(subPeriods((lord: 'venus', start: rec.jdUt, end: rec.jdUt + 7305.0))[1]);
    expect(sun.first.lord, 'sun');
    // the calendar button moves the cursor to the period's start (a minute in, so the period runs)
    await t.tap(find.byIcon(Icons.event_available_outlined).first);
    await t.pumpAndSettle();
    expect(picked.single, utcFromJd(sun.first.start + 1 / 1440));
    // the maha crumb goes back up
    await t.tap(find.text('Venus Mahadasha'));
    await t.pumpAndSettle();
    expect(find.text('›'), findsOneWidget);
    // the pratyantar button opens the running antar's
    await t.tap(find.text('Pratyantardasha in Venus'));
    await t.pumpAndSettle();
    expect(find.text('Venus Antardasha'), findsOneWidget);
  });

  testWidgets('maha dasha list: another maha\'s antars; Back goes up a level; a phone shows start and end', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    debugDefaultTargetPlatformOverride = TargetPlatform.android; // touch sizes, as on a phone
    final rec = sampleChart();
    final f = Focused(OpenChart(rec), _Engine(), utcFromJd(rec.jdUt + 100));
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Material(child: SizedBox(width: 360, height: 800, child: DashaPanel(f))),
    ));
    await t.pumpAndSettle();
    final md = (lord: 'venus', start: rec.jdUt, end: rec.jdUt + 7305.0);
    String date(double jd) => dmy(atChart(f.engine, rec, jd).local);
    // the antars show their start and end, no "+1 ›" for a hidden column
    expect(find.textContaining(RegExp(r'^\+\d+ ›$')), findsNothing);
    for (final p in subPeriods(md).take(3)) {
      expect(find.text(date(p.start)), findsWidgets);
      expect(find.text(date(p.end)), findsWidgets);
    }
    // the first crumb lists the maha dashas of the cycle; a tap on one lists its antars
    await t.tap(find.text('All mahadashas'));
    await t.pumpAndSettle();
    expect(find.text('Sun'), findsOneWidget); // the maha after Venus
    expect(find.text(date(mahaAfter(md, 1).start)), findsWidgets);
    await t.tap(find.text('Sun'));
    await t.pumpAndSettle();
    expect(find.text('Sun Mahadasha'), findsOneWidget);
    expect(find.text(date(subPeriods(mahaAfter(md, 1))[1].end)), findsWidgets);
    // its first antar's pratyantars, then Back: up one level at a time, false at the top
    await t.tap(find.text('Sun').first);
    await t.pumpAndSettle();
    expect(find.text('Sun Antardasha'), findsOneWidget);
    final s = t.state<DashaPanelState>(find.byType(DashaPanel));
    expect(s.up(), isTrue);
    await t.pumpAndSettle();
    expect(find.text('Sun Antardasha'), findsNothing);
    expect(find.text('Sun Mahadasha'), findsOneWidget);
    expect(s.up(), isTrue);
    await t.pumpAndSettle();
    expect(find.text('Sun Mahadasha'), findsNothing);
    expect(s.up(), isFalse);
    debugDefaultTargetPlatformOverride = null;
  });
}
