// Runs before every test file: loads the app's real fonts (every family in the asset bundle's FontManifest: Noto
// Sans, Noto Sans Devanagari, Math, Symbols and MaterialIcons) so goldens and screenshots show real glyphs, not boxes.
//
// PHALIT_GOLDENS=skip (CI): every golden comparison passes and every other check runs. The reference images are made
// on one machine, and fonts render slightly differently on others.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final a in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
  if (Platform.environment['PHALIT_GOLDENS'] == 'skip') goldenFileComparator = _SkipGoldens();
  await testMain();
}

class _SkipGoldens extends GoldenFileComparator {
  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async => true;

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {}
}
