// DenseTable too wide for its box: the first column stays put while the rest
// scrolls, a › cue shows while more is to the right, the scrollbar is thin and under the rows, not over them.
import 'package:app/ui/ui.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('wide table: frozen first column, › cue until the end, thin bar in its own lane', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          width: 300,
          height: 300,
          child: DenseTable(
            columns: [for (var i = 0; i < 8; i++) Col('Column $i')],
            rows: [for (var r = 0; r < 5; r++) DenseRow([for (var i = 0; i < 8; i++) 'r$r c$i'])],
          ),
        ),
      ),
    ));
    final first = t.getTopLeft(find.text('r0 c0'));
    final second = t.getTopLeft(find.text('r0 c1'));
    expect(find.text('r0 c0'), findsOneWidget); // drawn once, not twice
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    final bar = t.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(bar.thickness, lessThanOrEqualTo(3));
    // the bar's lane is below the last row
    expect(t.getRect(find.text('r4 c1')).bottom, lessThan(t.getRect(find.byType(RawScrollbar)).bottom - 3));

    await t.drag(find.text('r2 c3'), const Offset(-2000, 0));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('r0 c0')), first); // frozen
    expect(t.getTopLeft(find.text('r0 c1')).dx, lessThan(second.dx)); // the rest moved
    expect(find.byIcon(Icons.chevron_right), findsNothing); // at the end: no more cue
  });

  testWidgets('in a scrolling list at 200 % text the bar stays under the last row', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light, touch: true),
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Scaffold(
          body: SizedBox(
            width: 300,
            child: ListView(children: [
              DenseTable(
                columns: [for (var i = 0; i < 4; i++) Col('Column $i', priority: i)],
                rows: [for (var r = 0; r < 4; r++) DenseRow(['row $r with a long first cell', 'b', 'c', 'd'], onTap: () {})],
              ),
            ]),
          ),
        ),
      ),
    ));
    final last = t.getRect(find.text('row 3 with a long first cell'));
    expect(t.getRect(find.byType(RawScrollbar)).bottom, greaterThan(last.bottom + 3));
  });

  // the phone page's bottom inset (the time pill's band) moved the bar up across a row; a 48 dp touch row sat its
  // cells at the top while the frozen one was centred
  testWidgets('touch, under a page inset: the bar ignores the inset; the frozen cell on its row\'s line', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light, touch: true),
      home: MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 80)),
        child: Scaffold(
          body: SizedBox(
            width: 300,
            child: ListView(padding: EdgeInsets.zero, children: [
              DenseTable(
                columns: [for (var i = 0; i < 4; i++) const Col('Column')],
                rows: [for (var r = 0; r < 4; r++) DenseRow(['row $r with a long first cell', 'b$r', 'c', 'd'], onTap: () {})],
              ),
            ]),
          ),
        ),
      ),
    ));
    expect(MediaQuery.paddingOf(t.element(find.byType(RawScrollbar))), EdgeInsets.zero);
    for (var r = 0; r < 4; r++) {
      expect(t.getCenter(find.text('row $r with a long first cell')).dy, closeTo(t.getCenter(find.text('b$r')).dy, 0.5));
    }
  });

  testWidgets('a table that fits neither scrolls nor freezes', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: DenseTable(columns: const [Col('A'), Col('B')], rows: const [DenseRow(['a', 'b'])]),
      ),
    ));
    expect(find.byType(RawScrollbar), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('touch: a sideways drag comes to rest with a whole column at the frozen column', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light, touch: true),
      home: Scaffold(
        body: SizedBox(
          width: 300,
          height: 300,
          child: DenseTable(
            columns: [for (var i = 0; i < 8; i++) Col('Column $i')],
            rows: [for (var r = 0; r < 3; r++) DenseRow([for (var i = 0; i < 8; i++) 'r$r c$i'])],
          ),
        ),
      ),
    ));
    final edge = t.getRect(find.ancestor(of: find.text('r0 c0'), matching: find.byType(SizedBox)).first).right;
    for (final dx in [-70.0, -130.0, -260.0]) {
      await t.drag(find.text('r1 c0'), Offset(dx, 0));
      await t.pumpAndSettle();
      // some column starts exactly at the frozen column's right edge
      final starts = [
        for (var i = 1; i < 8; i++)
          t.getRect(find.ancestor(of: find.text('r0 c$i'), matching: find.byType(SizedBox)).first).left,
      ];
      expect(starts.any((x) => (x - edge).abs() < 0.5), isTrue, reason: 'drag $dx: $starts vs $edge');
      await t.drag(find.text('r1 c0'), const Offset(3000, 0)); // back to the start
      await t.pumpAndSettle();
    }
  });

  testWidgets('a row reports the pointer (onHover) and draws a shared hover (hovered)', (t) async {
    final seen = <bool>[];
    Widget table(bool hovered) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: DenseTable(
          columns: const [Col('A')],
          rows: [DenseRow(const ['x'], onHover: seen.add), DenseRow(const ['y'], hovered: hovered)],
        ),
      ),
    );
    await t.pumpWidget(table(false));
    final g = await t.createGesture(kind: PointerDeviceKind.mouse);
    await g.addPointer(location: t.getCenter(find.text('x')));
    await t.pump();
    await g.moveTo(const Offset(5, 500));
    await t.pump();
    expect(seen, [true, false]);
    Color? bgOf(String s) =>
        (t.widget<Container>(find.ancestor(of: find.text(s), matching: find.byType(Container)).last).decoration! as BoxDecoration)
            .color;
    expect(bgOf('y'), isNull);
    await t.pumpWidget(table(true));
    expect(bgOf('y'), isNotNull);
    await g.removePointer();
  });
}
