// Where kundli.db lives (decision 9): Documents/Kundli/kundli.db until the user moves it or opens another file.
// The chosen path is kept in a one-line file in the app-support folder (the database cannot record its own location).
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// The app-support folder (database pointer, safety copies, ephemeris, atlas, error log). On Windows path_provider
/// names it `%APPDATA%\<CompanyName>\<ProductName>` from the exe; ProductName was "app" before the product was
/// renamed to Phalit, so that folder is kept. macOS and Android key it on the bundle id / applicationId (unchanged).
Future<Directory> appSupportDir() async {
  final d = await getApplicationSupportDirectory();
  if (!Platform.isWindows) return d;
  return Directory('${d.parent.path}\\app').create(recursive: true);
}

Future<File> _pointer() async => File('${(await appSupportDir()).path}/database_path.txt');

/// The database file to open at start-up, and the chosen file when it has gone (unplugged drive, moved, deleted):
/// then the path is the default one and the start-up screen asks before using it (settings/missing_database.dart).
Future<(String, String?)> databasePath() async {
  final p = await _pointer();
  final chosen = p.existsSync() ? p.readAsStringSync().trim() : '';
  if (chosen.isNotEmpty && File(chosen).existsSync()) return (chosen, null);
  // the folder keeps its pre-rename name so existing data is found
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/Kundli');
  await dir.create(recursive: true);
  final def = '${dir.path}/kundli.db';
  return (def, chosen.isEmpty || chosen == def ? null : chosen);
}

Future<void> rememberDatabasePath(String path) async {
  final p = await _pointer();
  await p.parent.create(recursive: true);
  await p.writeAsString(path, flush: true);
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
