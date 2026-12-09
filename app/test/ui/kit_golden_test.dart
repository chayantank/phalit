// Kit goldens (rendered on macOS): `flutter test --update-goldens test/ui` after an intended visual change.
import 'package:app/ui/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'kit_gallery.dart';

void main() {
  for (final (name, b, hindi) in [
    ('light', Brightness.light, false),
    ('dark', Brightness.dark, false),
    ('hindi', Brightness.light, true),
  ]) {
    testWidgets('kit $name', (t) async {
      t.view.physicalSize = const Size(1440, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(kitGallery(b, hindi: hindi));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/kit_$name.png'));
    });
  }

  testWidgets('DenseTable: numeric columns right-aligned, sticky header, rows tappable', (t) async {
    int? tapped;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          width: 300,
          height: 120,
          child: DenseTable(
            columns: const [Col('Body'), Col('Degree', numeric: true)],
            rows: [for (var i = 0; i < 20; i++) DenseRow(['Row $i', '${i * 11}°00′'], onTap: () => tapped = i)],
          ),
        ),
      ),
    ));
    // right-aligned: the short number ends where the long one ends
    expect(t.getTopRight(find.text('0°00′')).dx, t.getTopRight(find.text('22°00′')).dx);
    expect(t.getTopLeft(find.text('Row 0')).dx, t.getTopLeft(find.text('Row 1')).dx);
    await t.drag(find.text('Row 3'), const Offset(0, -200));
    await t.pumpAndSettle();
    expect(find.text('Degree'), findsOneWidget); // header stays
    expect(find.text('Row 0'), findsNothing);
    await t.tap(find.text('Row 9'));
    expect(tapped, 9);
  });
}
