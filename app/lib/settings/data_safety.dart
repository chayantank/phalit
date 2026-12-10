// "Your data" (settings, chart database ⋮, command palette): back up, restore, export CSV, the automatic copies and
// the error log. The file work is in data/backup.dart and data/error_log.dart.
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup.dart';
import '../data/db.dart';
import '../data/error_log.dart';
import '../entry/form_row.dart';
import '../l10n/app_localizations.dart';
import '../platform/share.dart';
import '../reports/report_builder.dart' show safeFileName;
import '../ui/ui.dart';

/// The backup to the share sheet (Android) or a save dialog; [toFolder]: a save dialog on Android too. A backup that
/// left the app is remembered ([lastBackupOut]).
Future<void> backupDatabase(BuildContext context, ChartDb db, {bool toFolder = false}) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.of(context);
  try {
    if (await saveOrShare(backupBytes(db), backupFileName(), 'application/octet-stream', toFolder: toFolder)) {
      db.setSetting(_lastOutKey, DateTime.now().toUtc().toIso8601String());
      m.showSnackBar(SnackBar(content: Text(l.dataBackupSaved)));
    }
  } catch (e) {
    m.showSnackBar(errorSnack(m, l.dataBackupFailed, e));
  }
}

const _lastOutKey = 'last_backup_out';

/// When a backup was last saved or shared out of the app (the daily copies stay on the device); null if never.
DateTime? lastBackupOut(ChartDb db) => DateTime.tryParse(db.setting(_lastOutKey) ?? '')?.toLocal();

/// Charts to CSV in the layout the CSV import reads; [toFolder] as for [backupDatabase].
Future<void> exportCsvFile(BuildContext context, List<ChartRecord> charts, {bool toFolder = false}) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.of(context);
  try {
    final name = charts.length == 1 ? '${safeFileName(charts.first.name)}.csv' : csvFileName();
    // the place in the UI language; lat, lon and tz carry the birth, so the file imports back either way
    final csv = exportCsv(charts, hindi: Terms.of(context).hindi);
    if (await saveOrShare(utf8.encode(csv), name, 'text/csv', toFolder: toFolder)) {
      m.showSnackBar(SnackBar(content: Text(l.exported(charts.length))));
    }
  } catch (e) {
    m.showSnackBar(errorSnack(m, l.exportFailed, e));
  }
}

/// Pick a backup (a file, or one of the automatic copies), show what it holds, then Replace or Merge.
/// True when the database changed.
Future<bool> restoreDatabase(BuildContext context, ChartDb db) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.of(context);
  try {
    final dir = await safetyDir();
    final copies = safetyCopies(dir);
    if (!context.mounted) return false;
    // the automatic copies live in app storage, which a file picker cannot reach on Android: offered here
    final choice = copies.isEmpty
        ? ''
        : await showDialog<String>(
            context: context,
            builder: (c) => SimpleDialog(title: Text(l.dataRestore), children: [
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, ''), // '': ask the file picker
                child: Text(l.dataChooseFile),
              ),
              for (final f in copies)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, f.path),
                  child: Text((f.uri.pathSegments.last.startsWith('daily-') ? l.dataCopyDaily : l.dataCopyBefore)(
                      dateTime(f.lastModifiedSync()))),
                ),
            ]),
          );
    final path = choice == '' ? await _pickFile() : choice;
    if (path == null || !context.mounted) return false;
    final BackupInfo info;
    try {
      info = inspectBackup(path);
    } on BackupError catch (e) {
      m.showSnackBar(errorSnack(m, e.newer ? l.dataBackupTooNew : l.dataNotBackup, e));
      return false;
    }
    final merge = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.dataRestoreTitle),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.dataRestoreSummary(info.charts, info.newest == null ? '–' : dateTime(DateTime.parse(info.newest!).toLocal()))),
          const SizedBox(height: Space.m),
          Text(l.dataRestoreHelp, style: Theme.of(c).textTheme.bodySmall),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
          OutlinedButton(onPressed: () => Navigator.pop(c, true), child: Text(l.dataMerge)),
          FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(l.dataReplace)),
        ],
      ),
    );
    if (merge == null) return false;
    final (n, _) = restoreBackup(db, path, dir, merge: merge);
    m.showSnackBar(SnackBar(content: Text(merge ? l.dataMerged(n) : l.dataRestored(n))));
    return true;
  } catch (e) {
    m.showSnackBar(errorSnack(m, l.dataRestoreFailed, e));
    return false;
  }
}

Future<String?> _pickFile() async {
  // Android does not know the .kundlidb type, so any file there
  final f = await FilePicker.pickFile(
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : ['kundlidb', 'db', 'sqlite']);
  return f?.path;
}

Future<void> showErrorLog(BuildContext context) {
  final l = L.of(context);
  final text = ErrorLog.read();
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.dataErrorLog),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: SelectableText(text.isEmpty ? l.dataErrorLogEmpty : text, style: Theme.of(c).textTheme.labelSmall),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close))],
    ),
  );
}

/// The rows of the settings "Your data" section.
class YourDataRows extends StatefulWidget {
  const YourDataRows({super.key, required this.db, required this.onRestored});
  final ChartDb db;
  final VoidCallback onRestored;

  @override
  State<YourDataRows> createState() => _YourDataRowsState();
}

class _YourDataRowsState extends State<YourDataRows> {
  ChartDb get db => widget.db;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final m = ScaffoldMessenger.of(context);
    Widget row(String label, String help, List<Widget> buttons, {Widget? note}) => FormRow(
          label,
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(help, style: tt.labelSmall),
            if (note != null) ...[const SizedBox(height: Space.s), note],
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: Space.s),
              Wrap(spacing: Space.m, runSpacing: Space.s, children: buttons),
            ],
          ]),
        );
    // Android shares by default; "Save to a folder" is the system's save dialog (desktop's one button already is)
    final last = lastBackupOut(db);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      row(
        l.dataBackup,
        l.dataBackupHelp,
        note: last == null
            ? Notice(l.backupNeverOut)
            : Text(l.backupLastOut(dateTime(last)), style: tt.bodySmall),
        [
          OutlinedButton.icon(
            icon: Icon(shareInsteadOfSave ? Icons.share_outlined : Icons.backup_outlined),
            label: Text(l.dataBackup),
            onPressed: () async {
              await backupDatabase(context, db);
              if (mounted) setState(() {});
            },
          ),
          if (shareInsteadOfSave)
            OutlinedButton.icon(
              icon: const Icon(Icons.folder_outlined),
              label: Text(l.backupSaveToFolder),
              onPressed: () async {
                await backupDatabase(context, db, toFolder: true);
                if (mounted) setState(() {});
              },
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.restore),
            label: Text(l.dataRestore),
            onPressed: () async {
              if (await restoreDatabase(context, db)) widget.onRestored();
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.table_view_outlined),
            label: Text(l.dataExportCsv),
            onPressed: () => exportCsvFile(context, db.list()),
          ),
          if (shareInsteadOfSave)
            OutlinedButton.icon(
              icon: const Icon(Icons.folder_outlined),
              label: Text('CSV: ${l.backupSaveToFolder}'),
              onPressed: () => exportCsvFile(context, db.list(), toFolder: true),
            ),
        ],
      ),
      row(l.dataAutoCopies, l.dataAutoCopiesHelp, const []),
      row(l.dataErrorLog, l.dataErrorLogHelp, [
        OutlinedButton(onPressed: () => showErrorLog(context), child: Text(l.dataView)),
        OutlinedButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: ErrorLog.read()));
            m.showSnackBar(SnackBar(content: Text(l.dataCopied)));
          },
          child: Text(l.dataCopy),
        ),
        OutlinedButton(
          onPressed: () async {
            try {
              await saveOrShare(utf8.encode(ErrorLog.read()), 'phalit-errors.log', 'text/plain');
            } catch (e) {
              m.showSnackBar(errorSnack(m, l.exportFailed, e));
            }
          },
          child: Text(l.dataSaveShare),
        ),
      ]),
    ]);
  }
}
