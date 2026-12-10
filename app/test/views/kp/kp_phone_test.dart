// KP on a phone (v1.1): the ruling planets as one line (the card in a sheet), the cusps as cards, and the horary
// event picker leaving the keyboard closed. Real Rust core, test chart as kp_screens_test.
import 'package:app/data/db.dart';
import 'package:app/src/rust/frb_generated.dart';
import 'package:app/views/kp/kp_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../settle.dart';
import '../rules/host.dart';

ChartRecord _horary(double jd) => ChartRecord(name: '', kind: 'horary', birthLocal: '2026-12-07T11:30:00',
    placeName: 'Testpur, IN', lat: 13.0, lon: 77.58, tzZone: 'Asia/Kolkata', utcOffsetS: 19800, jdUt: jd, profileId: 'kp');

void main() {
  setUpAll(() => RustLib.init(externalLibrary: ExternalLibrary.open('rust/target/release/librust_lib_app.dylib')));

  Future<void> pump(WidgetTester t, int tab, {ChartDb? db, Size s = const Size(360, 800)}) async {
    size(t, s);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await t.pumpWidget(host(KpView(key: UniqueKey(), jdUt: 2451545.0, lat: 13.0, lon: 77.58, cursorJd: 2461381.75,
        initialTab: tab, db: db, clientId: db == null ? null : 'c', horaryRecord: db == null ? null : _horary,
        clock: () => DateTime.utc(2026, 12, 7, 6))));
    await settleAll(t);
  }

  testWidgets('phone: ruling planets in one line, the full card a tap away', (t) async {
    await pump(t, 0);
    final line = find.byKey(const ValueKey('rpLine'));
    expect(line, findsOneWidget);
    expect(t.getSize(line).height, lessThanOrEqualTo(56));
    expect(find.textContaining('Ruling planets at'), findsNothing);
    await t.tap(find.text('Ruling'));
    await settleAll(t);
    expect(find.textContaining('Ruling planets at'), findsOneWidget); // the card, in the sheet
    expect(t.takeException(), isNull);
  });

  testWidgets('desktop width keeps the ruling card', (t) async {
    await pump(t, 0, s: const Size(1280, 900));
    expect(find.byKey(const ValueKey('rpLine')), findsNothing);
    expect(find.textContaining('Ruling planets at'), findsOneWidget);
  });

  testWidgets('phone: cusps as cards, two to a row; a tap shows its chain', (t) async {
    await pump(t, 1);
    expect(find.byKey(const ValueKey('cuspCards')), findsOneWidget);
    final one = find.bySemanticsLabel(RegExp(r'^Cusp 1:')).first;
    final two = find.bySemanticsLabel(RegExp(r'^Cusp 2:')).first;
    expect(t.getRect(one).top, t.getRect(two).top); // side by side
    await t.tap(two);
    await settleAll(t);
    expect(find.text("Cusp 2: the sub lord's chain"), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('horary: picking the event leaves the keyboard closed (Save stays in sight)', (t) async {
    await pump(t, 3, db: ChartDb.memory());
    await t.enterText(find.widgetWithText(TextField, 'Horary number (1-249)'), '100');
    await t.enterText(find.widgetWithText(TextField, 'Question'), 'Job?');
    await settleAll(t);
    // a common event is one tap (a chip), the rest through the picker sheet
    await t.tap(find.byKey(const ValueKey('event service')));
    await settleAll(t);
    expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('event service'))).selected, isTrue);
    expect(find.byKey(const ValueKey('horaryAnswer')), findsOneWidget); // the answer, large, by the question
    expect(t.widgetList<EditableText>(find.byType(EditableText)).where((e) => e.focusNode.hasFocus), isEmpty);
  });
}
