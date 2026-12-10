import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../shell/command_palette.dart' show KeyCap;
import '../shell/shortcuts.dart';
import '../ui/ui.dart';

/// One chart read from an import file, or the reason a record could not be read.
class ImportRow {
  ImportRow(this.source, {this.record, this.warnings = const [], this.error}) : take = record != null;

  /// File name (and CSV line).
  final String source;

  /// `ChartRecord.fromJson` map; `.jhd` and CSV records have no `id`/`profile_id` yet.
  final Map<String, Object?>? record;
  final List<String> warnings;
  final String? error;
  bool take;
  bool duplicate = false;

  /// The same name and birth time as an earlier chart of this import.
  bool repeat = false;
}

/// A record's birth clock time as the app shows dates: 15-08-1947 00:00 (seconds only when given).
String _born(Map<String, Object?> c) {
  final d = DateTime.tryParse('${c['birth_local']}Z');
  return d == null ? '${c['birth_local']}' : dateTime(d, seconds: d.second != 0);
}

Map<String, Object?> _map(String json) => (jsonDecode(json) as Map).cast<String, Object?>();

/// Reads `.jhd` (one chart each), `.csv` (one chart per row) and `.kundli.json` files. Never throws: a file that
/// cannot be read becomes one row with its error. Returns the rows and file-level notes.
Future<(List<ImportRow>, List<String>)> readImports(Engine e, List<(String, List<int>)> files, L l) async {
  final rows = <ImportRow>[], notes = <String>[];
  for (final (name, bytes) in files) {
    final ext = name.toLowerCase();
    try {
      if (ext.endsWith('.jhd')) {
        final i = await e.importJhd(bytes, name);
        rows.add(ImportRow(name, record: _map(i.recordJson!), warnings: i.warnings));
      } else if (ext.endsWith('.csv')) {
        final r = await e.importCsv(bytes);
        notes.addAll(r.warnings.map((w) => '$name: $w'));
        for (final i in r.rows) {
          rows.add(ImportRow(l.flowCsvLine(name, i.row.toInt()),
              record: i.recordJson == null ? null : _map(i.recordJson!), warnings: i.warnings, error: i.error));
        }
      } else if (ext.endsWith('.json')) {
        rows.addAll(ChartDb.parseJson(utf8.decode(bytes)).map((c) => ImportRow(name, record: c.toJson())));
      } else {
        rows.add(ImportRow(name, error: l.flowUnsupportedFile));
      }
    } catch (err) {
      rows.add(ImportRow(name, error: '$err'));
    }
  }
  return (rows, notes);
}

/// Pick files and open the import preview; returns how many charts were saved.
Future<int> openImport(BuildContext context, ChartDb db, Engine engine, String profileId) async {
  final nav = Navigator.of(context);
  final m = ScaffoldMessenger.of(context);
  final l = L.of(context);
  try {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['jhd', 'csv', 'json']);
    if (picked.isEmpty) return 0;
    final files = [for (final f in picked) (f.name, await f.readAsBytes())];
    final n = await nav.push<int>(MaterialPageRoute(
      builder: (_) => ImportScreen(files: files, db: db, engine: engine, profileId: profileId),
    ));
    if (n != null && n > 0) m.showSnackBar(SnackBar(content: Text(l.imported(n))));
    return n ?? 0;
  } catch (e) {
    m.showSnackBar(errorSnack(m, l.importFailed, e));
    return 0;
  }
}

/// Import preview: every chart with its warnings, every bad record with its error; the user unticks what
/// should not be saved. Charts already in the database (same name and birth time) start unticked. Pops the count saved.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, required this.files, required this.db, required this.engine, required this.profileId});
  final List<(String, List<int>)> files;
  final ChartDb db;
  final Engine engine;
  final String profileId;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  List<ImportRow>? _rows;
  List<String> _notes = [];
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rows == null) _read();
  }

  Future<void> _read() async {
    final (rows, notes) = await readImports(widget.engine, widget.files, L.of(context));
    // one query each, not one per row (large imports froze the UI)
    final inDb = DuplicateFinder(widget.db.list()), ids = widget.db.ids();
    final seen = <String>{};
    for (final r in rows) {
      final c = r.record;
      if (c == null) continue;
      final key = ChartDb.dupKey('${c['name']}', '${c['birth_local']}');
      // the same id is the same chart, maybe edited since this file was written: never replaced unasked; a similar
      // name at the same birth, or the same birth moment and place, is probably the same person
      if (ids.contains(c['id']) ||
          inDb.find('${c['name']}', '${c['birth_local']}', (c['lat'] as num? ?? 0).toDouble(),
              (c['lon'] as num? ?? 0).toDouble()).isNotEmpty) {
        r.duplicate = true;
      }
      if (!seen.add(key)) r.repeat = true;
      if (r.duplicate || r.repeat) r.take = false;
    }
    if (mounted) {
      setState(() {
        _rows = rows;
        _notes = notes;
      });
    }
  }

  void _save() {
    final take = _rows?.where((r) => r.take).toList() ?? [];
    try {
      // all built (and so validated) before any is written; a ticked chart whose id is taken (in the database or
      // earlier in this import) is saved as a new chart, never over the existing one
      final ids = widget.db.ids();
      final charts = [
        for (final r in take)
          ChartRecord.fromJson({
            ...r.record!,
            'id': switch (r.record!['id']) { final String id when ids.add(id) => id, _ => newId() },
            'profile_id': r.record!['profile_id'] ?? widget.profileId,
          }),
      ];
      widget.db.saveAll(charts); // one transaction: a failure saves none

      Navigator.pop(context, charts.length);
    } catch (e) {
      setState(() => _error = '$e');
    }
  }


  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final rows = _rows;
    final n = rows?.where((r) => r.take).length ?? 0;
    String name(ImportRow r) => '${r.record?['name'] ?? r.source}';
    // where a problem is: the chart and its file (two files may hold charts of the same name)
    String where(ImportRow r) => r.record == null ? r.source : '${name(r)} · ${r.source}';
    final wide = MediaQuery.sizeOf(context).width >= 900;

    Widget body(List<ImportRow> rows) {
      final table = PanelFrame(
        title: l.flowImportSummary(n, rows.length, rows.where((r) => r.error != null).length),
        padding: EdgeInsets.zero,
        actions: [
          TextButton(
              onPressed: () => setState(() {
                    for (final r in rows) {
                      r.take = r.record != null;
                    }
                  }),
              child: Text(l.flowSelectAll)),
          TextButton(
              onPressed: () => setState(() {
                    for (final r in rows) {
                      r.take = false;
                    }
                  }),
              child: Text(l.flowSelectNone)),
        ],
        child: DenseTable(
          columns: [
            Col('', width: tok.touch ? 48 : 32),
            Col(l.name),
            Col(l.flowBorn),
            Col(l.place),
            Col(l.flowStatus, width: 150),
            Col(l.flowSourceFile),
          ],
          rows: [
            for (final r in rows)
              DenseRow(
                [
                  Checkbox(
                    value: r.take,
                    visualDensity: tok.touch ? null : const VisualDensity(horizontal: -4, vertical: -4),
                    semanticLabel: name(r),
                    onChanged: r.record == null ? null : (v) => setState(() => r.take = v!),
                  ),
                  name(r),
                  if (r.record case final c?) _born(c) else '',
                  '${r.record?['place_name'] ?? ''}',
                  r.error != null
                      ? StatusTag(l.flowError, tone: Tone.bad)
                      : r.duplicate || r.repeat
                          ? StatusTag(r.duplicate ? l.flowInDatabase : l.flowRepeated, tone: Tone.neutral)
                          : r.warnings.isNotEmpty
                              ? StatusTag(l.flowWarnings(r.warnings.length), tone: Tone.warn)
                              : StatusTag(l.flowReady, tone: Tone.good),
                  r.source,
                ],
                semanticLabel: [
                  name(r),
                  ?r.error,
                  if (r.duplicate) l.dbAlreadyInDb,
                  if (r.repeat) l.flowRepeatedInImport,
                  ...r.warnings,
                ].join(', '),
              ),
          ],
        ),
      );
      // every problem in words, next to the table: file notes, unreadable records, duplicates, engine warnings
      // built lazily: a large import can have thousands
      final items = <Widget Function()>[
        for (final note in _notes) () => _gap(Notice(note, tone: Tone.neutral)),
        for (final r in rows) ...[
          if (r.error != null) () => _gap(Notice('${where(r)}: ${r.error}', tone: Tone.bad)),
          if (r.duplicate) () => _gap(Notice('${where(r)}: ${l.dbAlreadyInDb}', tone: Tone.neutral)),
          if (r.repeat) () => _gap(Notice('${where(r)}: ${l.flowRepeatedInImport}', tone: Tone.neutral)),
          for (final w in r.warnings) () => _gap(Notice('${where(r)}: $w')),
        ],
      ];
      final problems = PanelFrame(
        title: l.flowProblems,
        child: items.isEmpty
            ? EmptyState(l.flowNoProblems)
            : ListView.builder(itemCount: items.length, itemBuilder: (_, i) => items[i]()),
      );
      return Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_error != null) _gap(Notice(_error!, tone: Tone.bad)),
          Expanded(
            child: wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: table),
                    const SizedBox(width: Space.m),
                    SizedBox(width: 380, child: problems),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(flex: 3, child: table),
                    const SizedBox(height: Space.m),
                    Expanded(flex: 2, child: problems),
                  ]),
          ),
        ]),
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context, 0),
        if (n > 0) cmd(LogicalKeyboardKey.keyS): _save,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: tok.canvas,
          appBar: AppBar(
            title: Text(l.flowImportTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                // the key in a cap beside the button, never inside its label
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  FilledButton(onPressed: n > 0 ? _save : null, child: Text(l.flowImportN(n))),
                  KeyCap(cmdLabel('S')),
                ]),
              ),
            ],
          ),
          body: rows == null
              ? Stack(children: [const LoadingState(), EmptyState(l.flowReading)])
              : body(rows),
        ),
      ),
    );
  }

  static Widget _gap(Widget w) => Padding(padding: const EdgeInsets.only(bottom: Space.s), child: w);
}
