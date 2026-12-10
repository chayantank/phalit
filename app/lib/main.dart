import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'data/backup.dart';
import 'data/db.dart';
import 'data/db_location.dart';
import 'data/engine.dart';
import 'data/error_log.dart';
import 'settings/app_settings.dart';
import 'settings/licences.dart';
import 'settings/missing_database.dart';
import 'shell/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerLicences();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // Android: draw under transparent system bars
  // no scrim on the 3-button bar, once: a page's own bar style leaves this field out, so it keeps this value
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false),
  );
  final support = (await getApplicationSupportDirectory()).path;
  ErrorLog.init(support);
  FlutterError.onError = (d) {
    ErrorLog.add(d.exception, d.stack);
    FlutterError.presentError(d);
  };
  PlatformDispatcher.instance.onError = (e, st) {
    ErrorLog.add(e, st);
    return true;
  };
  final engine = await Engine.start();
  // One user-visible database file, Documents/Phalit/phalit.db unless moved in Settings > Data.
  final (path, missing) = await databasePath();
  void start(String p) {
    final db = ChartDb.open(p);
    try {
      dailyBackup(db, safetyDirIn(support)); // the day's safety copy, the last few kept
    } catch (e, st) {
      ErrorLog.add(e, st);
    }
    runApp(KundliApp(settings: AppSettings(db, path: p)..preferHindiOnFirstRun(), engine: engine, dbPath: p, wizard: true));
  }
  if (missing == null) return start(path);
  // the chosen file has gone: ask, never open an empty default silently
  runApp(MissingDatabaseApp(
    missing: missing,
    defaultPath: path,
    onChoose: (p) async {
      await rememberDatabasePath(p);
      start(p);
    },
  ));
}
