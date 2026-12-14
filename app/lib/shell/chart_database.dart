import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../clients/client_actions.dart';
import '../data/db.dart';
import '../data/engine.dart';
import '../entry/birth_entry_dialog.dart';
import '../import/import_screen.dart';
import '../l10n/app_localizations.dart';
import '../platform/share.dart'; // android hook
import '../reports/report_builder.dart';
import '../reports/sharing.dart';
import '../settings/app_settings.dart';
import '../settings/data_safety.dart';
import '../settings/profiles.dart';
import '../ui/ui.dart';
import 'chart_slot.dart';
import 'shortcuts.dart';
import 'workspace.dart' show chartName;

/// Full option set a chart was computed with, for `.kundli.json` (profile flattened with overrides).
Map<String, Object?> chartOptions(ChartRecord c) => {...profileById(c.profileId).options, ...c.overrides};

Future<void> exportCharts(BuildContext context, List<ChartRecord> charts, ChartDb db) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.of(context);
  try {
    final name = charts.length == 1 ? '${safeFileName(charts.first.name)}.kundli.json' : 'charts.kundli.json';
    final bytes = utf8.encode(db.exportJson(charts, chartOptions));
    if (shareInsteadOfSave) {
      await shareFile(bytes, name, 'application/json'); // android hook: share sheet
      return;
    }
    final uri = await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: 'application/json');
    if (uri != null) m.showSnackBar(SnackBar(content: Text(l.exported(charts.length))));
  } catch (e) {
    m.showSnackBar(errorSnack(m, l.exportFailed, e));
  }
}

/// "2 h ago": when the chart was last opened, else last changed, as "Last opened" sorts.
String lastUsed(L l, ChartRecord c, [DateTime? now]) {
  final at = DateTime.parse(c.opened ?? c.modified).toLocal();
  final d = (now ?? DateTime.now()).difference(at);
  return d.inMinutes < 1
      ? l.uxBJustNow
      : d.inHours < 1
      ? l.uxBAgoMinutes(d.inMinutes)
      : d.inDays < 1
      ? l.uxBAgoHours(d.inHours)
      : d.inDays < 30
      ? l.uxBAgoDays(d.inDays)
      : dmy(at);
}

/// Asks for one line of text (folder name, tag); null on cancel.
Future<String?> askText(BuildContext context, String title) {
  final c = TextEditingController();
  final l = L.of(context);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(l.save)),
      ],
    ),
  );
}

/// Filters of the database: ('all' | 'recent' | 'pinned', null) or ('folder' | 'tag', name).
typedef _Filter = (String, String?);

/// The chart database: a full-screen page over the workspace; returns the chart to open.
class ChartDatabase extends StatefulWidget {
  const ChartDatabase({super.key, required this.db, required this.engine, required this.profileId, this.title});
  final ChartDb db;

  /// What the list is opened for, in place of its name ("Pick the first chart for matching").
  final String? title;
  final Engine engine;
  final String profileId;

  @override
  State<ChartDatabase> createState() => _ChartDatabaseState();
}

class _ChartDatabaseState extends State<ChartDatabase> {
  String _q = '';
  _Filter _filter = ('all', null);
  ChartSort _sort = ChartSort.opened;
  ChartRecord? _sel; // the highlighted chart (preview, Enter, F2, Delete)
  final _picked = <String>{}; // multi-select
  List<ChartRecord> _shown = [];
  bool _facts = false; // the optional Lagna, Moon and dasha columns (⋮)
  final _factsOf = <String, List<String>>{};

  ChartDb get db => widget.db;

  List<ChartRecord> _list() => db.list(
    query: _q,
    sort: _sort,
    recent: _filter.$1 == 'recent',
    pinned: _filter.$1 == 'pinned',
    folder: _filter.$1 == 'folder' ? _filter.$2 : null,
    tag: _filter.$1 == 'tag' ? _filter.$2 : null,
  );

  void _open(ChartRecord c) => Navigator.pop(context, c);

  ChartView _compute(ChartRecord c) {
    final p = profileById(c.profileId);
    return widget.engine.compute(c.jdUt, c.lat, c.lon,
        ayanamsa: p.ayanamsa, trueNode: p.trueNode, nowJd: jdFromUtc(DateTime.now().toUtc()), year: p.year);
  }

  /// Lagna sign, Moon nakshatra and running dasha of [c], computed once per birth and profile; blank on an error.
  List<String> _factsFor(ChartRecord c, Terms t) => _factsOf['${c.id} ${c.jdUt} ${c.profileId} ${t.hindi}'] ??= () {
        try {
          final v = _compute(c);
          return [
            t.signAbbr(v.asc.lon ~/ 30),
            t.nakshatra(v.planets[1].nakshatra),
            dashaChain([for (final d in v.dasha) d.lord], t),
          ];
        } catch (_) {
          return ['', '', ''];
        }
      }();

  Future<void> _new() async {
    final c = await showBirthEntry(context, widget.engine, profileId: widget.profileId, db: db);
    if (c != null && mounted) {
      db.save(c);
      _open(c);
    }
  }

  Future<void> _edit(ChartRecord c) async {
    final e = await showBirthEntry(context, widget.engine, initial: c, profileId: widget.profileId,
        contacts: modeShows(modeIn(db), ProOnly.clients));
    if (e != null) setState(() => db.save(_sel = e));
  }

  Future<void> _import() async {
    await openImport(context, db, widget.engine, widget.profileId);
    setState(() {});
  }

  void _duplicate(ChartRecord c) {
    final d = db.duplicate(c, L.of(context).flowCopyName(c.name));
    setState(() => _sel = d);
  }

  /// Moves [ids] to the trash, with Undo.
  void _trash(Iterable<String> ids) {
    final gone = ids.toList();
    if (gone.isEmpty) return;
    final l = L.of(context);
    setState(() {
      gone.forEach(db.trash);
      _picked.removeAll(gone);
      if (gone.contains(_sel?.id)) _sel = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.uxcTrashed(gone.length)),
          action: SnackBarAction(label: l.flowUndo, onPressed: () => setState(() => gone.forEach(db.restore))),
        ),
      );
  }

  List<ChartRecord> get _pickedCharts => _shown.where((c) => _picked.contains(c.id)).toList();

  Future<void> _moveTo() async {
    final f = await askText(context, L.of(context).flowMoveToFolder);
    if (f == null) return;
    setState(() {
      for (final c in _pickedCharts) {
        db.save(c..folder = f.trim().isEmpty ? null : f.trim());
      }
    });
  }

  Future<void> _addTag() async {
    final t = (await askText(context, L.of(context).flowAddTag))?.trim();
    if (t == null || t.isEmpty) return;
    setState(() {
      for (final c in _pickedCharts) {
        db.save(c..tags = [...c.tags, t]);
      }
    });
  }

  void _move(int d) {
    if (_shown.isEmpty) return;
    final i = _shown.indexWhere((c) => c.id == _sel?.id);
    setState(() => _sel = _shown[(i + d).clamp(0, _shown.length - 1)]);
  }

  /// [resend]: the client's last report again, straight to the send sheet. The preview's report log refreshes after.
  Future<void> _report(ChartRecord c, {bool resend = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        // AppSettings is a view over this database's settings table: the same branding the settings screen edits
        builder: (_) => ReportBuilder(chart: c, engine: widget.engine, settings: AppSettings(db), resend: resend),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final charts = _shown = _list();
    final pins = db.pinnedIds();
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final phone = MediaQuery.sizeOf(context).width < 600;
    final sel = _sel;
    _picked.retainWhere((id) => charts.any((c) => c.id == id));
    final emptyDb = charts.isEmpty && _q.isEmpty && _filter.$1 == 'all';
    final grades = {'AA': l.flowAccAA, 'A': l.flowAccA, 'B': l.flowAccB, 'C': l.flowAccC, 'DD': l.flowAccDD};

    final newBtn = FilledButton.icon(onPressed: _new, icon: const Icon(Icons.add), label: Text(l.newChart));
    final canImport = modeShows(modeIn(db), ProOnly.clients); // .jhd/CSV import: not in सामान्य
    final importBtn = OutlinedButton.icon(
      onPressed: _import,
      icon: const Icon(Icons.file_open_outlined),
      label: Text(l.flowImport),
    );

    final filters = <_Filter>[
      ('all', null),
      ('recent', null),
      ('pinned', null),
      for (final f in db.folders()) ('folder', f),
      for (final t in db.tags()) ('tag', t),
    ];
    String filterName(_Filter f) => switch (f) {
      ('all', _) => l.allCharts,
      ('recent', _) => l.flowRecent,
      ('pinned', _) => l.flowPinned,
      ('folder', 'Horary') => l.kpHorary, // the folder the KP view files horary charts in (stored in English)
      (_, final name) => name!,
    };

    final search = TextField(
      autofocus: wide, // on a phone the keyboard would cover half the list
      decoration: InputDecoration(hintText: l.flowSearchHint, prefixIcon: const Icon(Icons.search)),
      onChanged: (q) => setState(() {
        _q = q;
        _sel = null;
      }),
      onSubmitted: (q) {
        _q = q;
        final hits = _list(); // not the build's list: Enter can beat the rebuild for the last keystroke
        final s = _sel;
        if (s != null && hits.any((c) => c.id == s.id)) {
          _open(s);
        } else if (hits.isNotEmpty) {
          _open(hits.first);
        }
      },
    );

    // the filter column; a chip row on narrow windows
    Widget filterItem(_Filter f) {
      final on = _filter == f;
      return Semantics(
        selected: on,
        button: true,
        excludeSemantics: true,
        label: filterName(f),
        child: InkWell(
          onTap: () => setState(() => _filter = f),
          child: Container(
            constraints: BoxConstraints(minHeight: tok.control),
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            color: on ? tok.selection : null,
            child: Row(
              children: [
                Icon(switch (f.$1) {
                  'folder' => Icons.folder_outlined,
                  'tag' => Icons.sell_outlined,
                  'recent' => Icons.history,
                  'pinned' => Icons.push_pin_outlined,
                  _ => Icons.list,
                }, size: 16),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(
                    filterName(f),
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(fontWeight: on ? FontWeight.w600 : null),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget group(String title, String kind) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          child: SectionHeader(title),
        ),
        for (final f in filters.where((f) => f.$1 == kind)) filterItem(f),
      ],
    );
    final filterColumn = PanelFrame(
      title: l.flowFilters,
      padding: EdgeInsets.zero,
      // InkWell hover paints on a Material, which the panel's background would hide
      child: Material(
        type: MaterialType.transparency,
        child: ListView(
          children: [
            for (final f in filters.take(3)) filterItem(f),
            if (db.folders().isNotEmpty) group(l.flowFolders, 'folder'),
            if (db.tags().isNotEmpty) group(l.tags, 'tag'),
          ],
        ),
      ),
    );

    // a phone: two-line rows (name / date · place) that never cut the date. A long press opens the client's actions
    // (as on home); a tap on the initials selects, and while some are selected a tap on a row does too
    void togglePick(ChartRecord c) => setState(() => _picked.contains(c.id) ? _picked.remove(c.id) : _picked.add(c.id));
    final phoneList = Material(type: MaterialType.transparency, child: ListView(
      padding: const EdgeInsets.only(bottom: 88), // clear of the New chart button
      children: [
        for (final c in charts)
          ListTile(
            leading: Semantics(
              button: true,
              checked: _picked.contains(c.id),
              label: l.flowSelectChart(c.name),
              child: InkResponse(
                key: ValueKey('pick ${c.id}'),
                onTap: () => togglePick(c),
                radius: 24,
                child: ClientAvatar(c.name, selected: _picked.contains(c.id)),
              ),
            ),
            title: Text(chartName(l, c), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${dateTime(naive(c.birthLocal))} · ${placeTextOf(Terms.of(context), c)}',
                maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: pins.contains(c.id) ? Icon(Icons.push_pin, size: 16, semanticLabel: l.flowPinned) : null,
            selected: _picked.contains(c.id),
            selectedTileColor: tok.selection,
            onTap: () => _picked.isEmpty ? _open(c) : togglePick(c),
            onLongPress: _picked.isNotEmpty ? () => togglePick(c) : () => _actions(c),
          ),
      ],
    ));

    final table = DenseTable(
      columns: [
        Col('', width: tok.touch ? 48 : 32),
        Col('', width: 20),
        Col(l.name),
        if (wide) Col(l.sex),
        Col(l.flowBorn),
        Col(l.place),
        if (wide) ...[
          if (_facts) ...[Col(Terms.of(context).planet('lagna')), Col(Terms.of(context).planet('moon')), Col(l.dasha)],
          Col(l.accuracy),
          Col(l.tags),
          Col(l.uxBLastUsed),
        ],
      ],
      rows: [
        for (final c in charts)
          DenseRow(
            [
              Checkbox(
                value: _picked.contains(c.id),
                visualDensity: tok.touch ? null : const VisualDensity(horizontal: -4, vertical: -4),
                semanticLabel: l.flowSelectChart(c.name),
                onChanged: (v) => setState(() => v! ? _picked.add(c.id) : _picked.remove(c.id)),
              ),
              pins.contains(c.id) ? Icon(Icons.push_pin, size: 14, semanticLabel: l.flowPinned) : '',
              chartName(l, c),
              if (wide)
                switch (c.sex) {
                  'm' => l.male,
                  'f' => l.female,
                  _ => '',
                },
              dateTime(naive(c.birthLocal)),
              placeTextOf(Terms.of(context), c),
              if (wide) ...[
                if (_facts) ..._factsFor(c, Terms.of(context)),
                // the grade says where the time comes from ("AA · birth certificate")
                Tooltip(message: grades[c.accuracy] ?? '', child: Text(c.accuracy ?? '')),
                c.tags.join(', '),
                lastUsed(l, c),
              ],
            ],
            selected: c.id == sel?.id,
            semanticLabel:
                '${c.name}, ${dateTime(naive(c.birthLocal))}, ${placeTextOf(Terms.of(context), c)}'
                '${pins.contains(c.id) ? ', ${l.flowPinned}' : ''}',
            // a click selects (preview), a click on the selected row opens it; a phone opens at once
            onTap: () => !wide || c.id == sel?.id ? _open(c) : setState(() => _sel = c),
          ),
      ],
    );

    final selectionBar = Container(
      color: tok.selection,
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.s,
        children: [
          Text(l.flowSelected(_picked.length), style: Theme.of(context).textTheme.labelLarge),
          TextButton(onPressed: () => exportCharts(context, _pickedCharts, db), child: Text(l.export)),
          TextButton(onPressed: _moveTo, child: Text(l.flowMoveToFolder)),
          TextButton(onPressed: _addTag, child: Text(l.flowAddTag)),
          TextButton(onPressed: () => _trash([..._picked]), child: Text(l.moveToTrash)),
          TextButton(
            onPressed: () => setState(() => _picked.addAll(charts.map((c) => c.id))),
            child: Text(l.flowSelectAll),
          ),
          TextButton(onPressed: () => setState(_picked.clear), child: Text(l.flowClearSelection)),
        ],
      ),
    );

    final listPanel = PanelFrame(
      // a phone shows the filter as the chosen chip above
      title: phone ? l.pol1ChartCount(charts.length) : '${filterName(_filter)} · ${l.pol1ChartCount(charts.length)}',
      padding: EdgeInsets.zero,
      actions: [
        OptionChip<ChartSort>(
          label: l.flowSortBy,
          value: _sort,
          items: {
            ChartSort.opened: l.flowSortOpened,
            ChartSort.name: l.flowSortName,
            ChartSort.born: l.flowSortBorn,
            ChartSort.created: l.flowSortAdded,
          },
          onChanged: (v) => setState(() => _sort = v),
        ),
        // a phone has no room for it beside the sort chip: in the menu there
        if (!phone)
          IconButton(
            tooltip: l.exportShown,
            onPressed: charts.isEmpty ? null : () => exportCharts(context, charts, db),
            icon: const Icon(Icons.save_alt),
          ),
        PopupMenuButton<void>(
          tooltip: l.more,
          icon: const Icon(Icons.more_vert),
          itemBuilder: (_) => [
            if (phone && charts.isNotEmpty)
              PopupMenuItem(onTap: () => exportCharts(context, charts, db), child: Text(l.exportShown)),
            if (wide)
              CheckedPopupMenuItem(
                checked: _facts,
                onTap: () => setState(() => _facts = !_facts),
                child: Text(l.uxBMoreColumns),
              ),
            PopupMenuItem(onTap: () => backupDatabase(context, db), child: Text(l.dataBackup)),
            PopupMenuItem(
              onTap: () async {
                if (await restoreDatabase(context, db)) setState(() => _sel = null);
              },
              child: Text(l.dataRestore),
            ),
            // the ticked charts, else all of them
            PopupMenuItem(
              onTap: () => exportCsvFile(context, _picked.isNotEmpty ? _pickedCharts : db.list()),
              child: Text(l.dataExportCsv),
            ),
          ],
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_picked.isNotEmpty && !phone) selectionBar,
          Expanded(
            child: emptyDb
                ? EmptyState(
                    l.pol1EmptyDb,
                    action: Wrap(spacing: Space.m, children: [newBtn, if (canImport) importBtn]),
                  )
                : charts.isEmpty
                ? EmptyState(l.noCharts)
                : phone
                ? phoneList
                : table,
          ),
        ],
      ),
    );

    // Back with charts selected clears the selection first (Android's list convention)
    return PopScope(
      canPop: _picked.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_picked.clear);
      },
      child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        cmd(LogicalKeyboardKey.keyN): _new,
        if (canImport) cmd(LogicalKeyboardKey.keyI): _import,
        if (sel != null) const SingleActivator(LogicalKeyboardKey.f2): () => _edit(sel),
        if (sel != null) cmd(LogicalKeyboardKey.keyD): () => _duplicate(sel),
      },
      // Delete trashes the highlighted charts, but never while typing: in the search field it deletes a character
      //
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, e) {
          final typing =
              FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() != null;
          if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.delete || typing) return KeyEventResult.ignored;
          if (sel == null && _picked.isEmpty) return KeyEventResult.ignored;
          _trash(_picked.isNotEmpty ? [..._picked] : [sel!.id]);
          return KeyEventResult.handled;
        },
        child: Scaffold(
          backgroundColor: tok.canvas,
          // a phone: New chart as the thumb's button, import an icon (the title keeps its room); with a selection,
          // the selection's own bar (count, its actions as icons)
          // none yet: the empty state's own New chart, not a second one
          floatingActionButton: phone && _picked.isEmpty && !emptyDb && MediaQuery.viewInsetsOf(context).bottom == 0
              ? FloatingActionButton.extended(
                  elevation: 0,
                  highlightElevation: 0,
                  onPressed: _new,
                  icon: const Icon(Icons.add),
                  label: Text(l.newChart),
                )
              : null,
          appBar: phone && _picked.isNotEmpty
              ? _selectionAppBar(l, charts, pins)
              : AppBar(
                  title: Text(widget.title ?? l.chartDatabase),
                  actions: [
                    if (wide) SizedBox(width: 360, child: search),
                    if (phone) ...[
                      if (canImport)
                        IconButton(tooltip: l.flowImport, onPressed: _import, icon: const Icon(Icons.file_open_outlined)),
                    ] else ...[
                      const SizedBox(width: Space.m),
                      Tooltip(message: cmdLabel('N'), child: newBtn),
                      if (canImport) ...[
                        const SizedBox(width: Space.s),
                        Tooltip(message: cmdLabel('I'), child: importBtn),
                      ],
                    ],
                    const SizedBox(width: Space.m),
                  ],
                ),
          body: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 200, child: filterColumn),
                      const SizedBox(width: Space.m),
                      Expanded(child: listPanel),
                      if (sel != null) ...[
                        const SizedBox(width: Space.m),
                        SizedBox(width: 320, child: _preview(l, sel, pins.contains(sel.id))),
                      ],
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      search,
                      const SizedBox(height: Space.m),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          for (final f in filters)
                            FilterChip(
                              label: Text(filterName(f)),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      Expanded(child: listPanel),
                    ],
                  ),
          ),
        ),
      ),
    ),
    );
  }

  /// The long-press sheet: call, WhatsApp, report, edit, pin, trash; "Open chart" opens it from here.
  void _actions(ChartRecord c) => showClientActions(context, c,
      db: db, engine: widget.engine, onOpen: _open, onChanged: () {
        if (mounted) setState(() {});
      });

  /// A phone with charts selected: ✕, "2 selected", and pin, folder, trash as icons; tag, export and select all in ⋮
  /// (more icons cut the count off at 360 dp).
  AppBar _selectionAppBar(L l, List<ChartRecord> charts, Set<String> pins) {
    final allPinned = _picked.every(pins.contains);
    return AppBar(
      backgroundColor: context.tokens.selection,
      leading: IconButton(
        tooltip: l.flowClearSelection,
        icon: const Icon(Icons.close),
        onPressed: () => setState(_picked.clear),
      ),
      title: Text(l.flowSelected(_picked.length)),
      actions: [
        IconButton(
          key: const ValueKey('selPin'),
          tooltip: allPinned ? l.flowUnpin : l.flowPin,
          icon: Icon(allPinned ? Icons.push_pin : Icons.push_pin_outlined),
          onPressed: () => setState(() {
            for (final id in _picked) {
              db.setPinned(id, !allPinned);
            }
          }),
        ),
        IconButton(tooltip: l.flowMoveToFolder, icon: const Icon(Icons.drive_file_move_outline), onPressed: _moveTo),
        IconButton(
          key: const ValueKey('selTrash'),
          tooltip: l.moveToTrash,
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _trash([..._picked]),
        ),
        PopupMenuButton<void>(
          tooltip: l.more,
          itemBuilder: (_) => [
            PopupMenuItem(onTap: _addTag, child: Text(l.flowAddTag)),
            PopupMenuItem(onTap: () => exportCharts(context, _pickedCharts, db), child: Text(l.export)),
            PopupMenuItem(
              onTap: () => setState(() => _picked.addAll(charts.map((c) => c.id))),
              child: Text(l.flowSelectAll),
            ),
          ],
        ),
      ],
    );
  }

  /// A small D1 and the key facts, so the right person is confirmed before opening.
  Widget _preview(L l, ChartRecord c, bool pinned) {
    final t = Terms.of(context);
    final p = profileById(c.profileId);
    Widget chart;
    var facts = <(String, Object)>[];
    try {
      final v = _compute(c);
      final m = v.planets[1];
      chart = buildChart(
        context,
        title: t.varga(1),
        lons: [v.asc.lon, for (final x in v.planets) x.lon],
        retro: [false, for (final x in v.planets) x.retro],
        style: AppSettings(db).chartStyle,
      );
      facts = [
        (t.planet('lagna'), signDms(t, v.asc.lon, seconds: false)),
        (t.planet('moon'), '${t.sign(m.sign)} · ${t.nakshatra(m.nakshatra)} ${m.pada}'),
        (l.dasha, dashaChain([for (final d in v.dasha) d.lord], t)),
      ];
    } catch (e) {
      chart = ErrorState(e);
    }
    return PanelFrame(
      title: chartName(l, c),
      // the actions stay in view; the facts scroll
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                chart,
                const SizedBox(height: Space.m),
                KeyValueList([
                  (l.flowBorn, birthText(c, weekday: Terms.of(context))),
                  (l.place, placeTextOf(Terms.of(context), c)),
                  ...facts,
                  (l.profile, profileName(l, p)),
                  if (c.accuracy != null)
                    (
                      l.accuracy,
                      '${c.accuracy}${c.uncertaintyMin == null ? '' : '  ± ${c.uncertaintyMin} ${l.shellMinutes}'}',
                    ),
                  if (c.folder != null) (l.folder, c.folder!),
                  if (c.tags.isNotEmpty) (l.tags, c.tags.join(', ')),
                  if (c.notes != null) (l.notes, c.notes!),
                ]),
                ClientDetails(c, db, onResend: () => _report(c, resend: true)),
              ],
            ),
          ),
          const Divider(height: Space.l),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              FilledButton(onPressed: () => _open(c), child: Text(l.open)),
              OutlinedButton(onPressed: () => _edit(c), child: Text('${l.edit} (F2)')),
              OutlinedButton(onPressed: () => _report(c), child: Text(l.flowReport)),
            ],
          ),
          const SizedBox(height: Space.s),
          Wrap(
            children: [
              TextButton(
                onPressed: () => setState(() => db.setPinned(c.id, !pinned)),
                child: Text(pinned ? l.flowUnpin : l.flowPin),
              ),
              TextButton(onPressed: () => _duplicate(c), child: Text('${l.flowDuplicate} (${cmdLabel('D')})')),
              TextButton(onPressed: () => exportCharts(context, [c], db), child: Text(l.export)),
              TextButton(onPressed: () => _trash([c.id]), child: Text('${l.moveToTrash} (Del)')),
            ],
          ),
        ],
      ),
    );
  }
}
