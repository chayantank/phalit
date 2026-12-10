// Test host for the KP and rules views: the app's theme and both UI languages; SHOTS=1 saves screenshots (build/).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app/l10n/app_localizations.dart';
import 'package:app/ui/ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final shots = Platform.environment['SHOTS'] == '1';

Widget host(Widget child, {Brightness b = Brightness.light, bool hindi = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(b, hindi: hindi),
      locale: Locale(hindi ? 'hi' : 'en'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: child),
    );

/// The four variants: light/dark x English/Hindi.
const variants = [(Brightness.light, false), (Brightness.light, true), (Brightness.dark, false), (Brightness.dark, true)];

String tag(Brightness b, bool hindi) => '${b.name}_${hindi ? 'hi' : 'en'}';

/// Writes the window to a PNG (build output, not committed).
Future<void> saveShot(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await t.runAsync(() async {
    final root = t.binding.renderViews.first;
    final img = await (root.debugLayer! as OffsetLayer).toImage(Offset.zero & root.size);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('build/screenshots/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Text cells of row [r] of the [i]th DenseTable on screen.
List<Object> cells(WidgetTester t, int i, int r) => t.widgetList<DenseTable>(find.byType(DenseTable)).elementAt(i).rows[r].cells;
