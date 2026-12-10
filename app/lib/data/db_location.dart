// Where phalit.db lives: Documents/Phalit/phalit.db until the user moves it or opens another file.
// The chosen path is kept in a one-line file in the app-support folder (the database cannot record its own location).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

Future<File> _pointer() async => File('${(await getApplicationSupportDirectory()).path}/database_path.txt');

/// The macOS App Sandbox grants a file or folder the user picked for one run only. A security-scoped bookmark
/// (macos/Runner/MainFlutterWindow.swift) keeps that grant across restarts.
final _sandboxed = Platform.isMacOS && Platform.environment.containsKey('APP_SANDBOX_CONTAINER_ID');
const _bookmarks = MethodChannel('phalit/bookmarks');

Future<File> _bookmark() async => File('${(await getApplicationSupportDirectory()).path}/database_bookmark.txt');

/// Opens the sandbox grant for the chosen database again (its folder, or the file alone).
Future<void> _resolveBookmark() async {
  final b = await _bookmark();
  if (!_sandboxed || !b.existsSync()) return;
  try {
    final granted = await _bookmarks.invokeMethod<String>('resolve', b.readAsStringSync().trim());
    if (granted == null) return;
    final fresh = await _bookmarks.invokeMethod<String>('create', granted); // renews a stale bookmark
    if (fresh != null) b.writeAsStringSync(fresh, flush: true);
  } catch (_) {
    // no grant: the file reads as missing and the start-up screen lets the user locate it
  }
}

/// Bookmarks the database's folder when the user granted it (a move picks a folder), else the file itself. SQLite
/// writes its journal beside the file, so the folder grant is the one that keeps the database writable.
Future<void> _saveBookmark(String path) async {
  if (!_sandboxed) return;
  final b = await _bookmark();
  final home = Platform.environment['HOME'];
  if (home != null && path.startsWith('$home/')) {
    if (b.existsSync()) b.deleteSync(); // inside the app's container: always accessible
    return;
  }
  for (final target in [File(path).parent.path, path]) {
    try {
      final data = await _bookmarks.invokeMethod<String>('create', target);
      if (data != null) return b.writeAsStringSync(data, flush: true);
    } catch (_) {
      // no grant for the folder: try the file
    }
  }
}

/// The database file to open at start-up, and the chosen file when it has gone (unplugged drive, moved, deleted):
/// then the path is the default one and the start-up screen asks before using it (settings/missing_database.dart).
Future<(String, String?)> databasePath() async {
  final p = await _pointer();
  await _resolveBookmark();
  final chosen = p.existsSync() ? p.readAsStringSync().trim() : '';
  if (chosen.isNotEmpty && File(chosen).existsSync()) return (chosen, null);
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/Phalit');
  await dir.create(recursive: true);
  final def = '${dir.path}/phalit.db';
  return (def, chosen.isEmpty || chosen == def ? null : chosen);
}

Future<void> rememberDatabasePath(String path) async {
  final p = await _pointer();
  await p.parent.create(recursive: true);
  await p.writeAsString(path, flush: true);
  await _saveBookmark(path);
}

/// Null when [path] is a chart database; otherwise why not.
String? checkDatabaseFile(String path) {
  try {
    final d = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      return d.select("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'charts'").isEmpty
          ? 'no charts table'
          : null;
    } finally {
      d.close();
    }
  } catch (e) {
    return '$e';
  }
}
