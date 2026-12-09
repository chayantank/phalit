// Local error log: uncaught errors and the errors shown to the user, appended to a file in the app-support folder so
// a failure can be reported. Never sent anywhere. Capped: past [maxBytes] the file becomes `errors.1.log` (the one
// before is dropped), so at most twice that is kept.
import 'dart:io';

class ErrorLog {
  ErrorLog._();

  /// The current log; null until [init] (tests and early start-up log nothing).
  static File? file;
  static int maxBytes = 256 * 1024;

  static String? _last;

  static void init(String dir) => file = File('$dir/errors.log');

  /// Birth dates and times, and long decimals (coordinates, Julian days), as the error text may hold chart data.
  // shortcut: names cannot be told from other words, so they stay; our own exceptions never include them
  static String redact(String s) => s
      .replaceAll(RegExp(r'\d{4}-\d\d-\d\d([T ]\d\d:\d\d(:\d\d)?)?'), '<date>')
      .replaceAll(RegExp(r'-?\d+\.\d{3,}'), '<n>');

  /// Appends [error] (and [stack]) with the time. Never throws: logging must not cause a second failure.
  static void add(Object error, [StackTrace? stack]) {
    final f = file;
    final text = redact('$error${stack == null ? '' : '\n$stack'}');
    if (f == null || text == _last) return; // a rebuilt error view logs once
    _last = text;
    try {
      f.parent.createSync(recursive: true);
      if (f.existsSync() && f.lengthSync() > maxBytes) f.renameSync('${f.path.substring(0, f.path.length - 4)}.1.log');
      f.writeAsStringSync('--- ${DateTime.now().toUtc().toIso8601String()}\n$text\n', mode: FileMode.append, flush: true);
    } catch (_) {}
  }

  /// The older file then the current one; '' when nothing was logged.
  static String read() {
    final f = file;
    if (f == null) return '';
    final old = File('${f.path.substring(0, f.path.length - 4)}.1.log');
    return [for (final x in [old, f]) if (x.existsSync()) x.readAsStringSync()].join();
  }
}
