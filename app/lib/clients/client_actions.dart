/// A client's actions, for a long-press on any client row (home, the chart list) and the client page: call,
/// WhatsApp, e-mail, a new report or the last one again, edit, pin, trash. Actions that need data the client lacks
/// (no phone: no call) are left out.
///
/// The one call for a list's `onLongPress`:
///   showClientActions(context, client, db: db, engine: engine, settings: settings,
///       onOpen: (c) => openTheChart(c), onChanged: () => setState(() {}));
library;

import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../entry/birth_entry_dialog.dart';
import '../l10n/app_localizations.dart';
import '../mobile/home_today.dart' show dashaTag;
import '../platform/share.dart';
import '../reports/report_builder.dart';
import '../reports/sharing.dart' show phoneOf, sentDay;
import '../settings/app_settings.dart';
import '../shell/workspace.dart' show WorkspaceState, chartName;
import '../ui/ui.dart';
import 'client_page.dart';

export 'client_page.dart' show ClientPage, openClientPage;

/// What can be done for a client, in the sheet's order.
enum ClientAction { call, whatsapp, email, report, resend, open, page, edit, pin, unpin, trash }

/// The actions [c] allows: contact ones only with a phone or e-mail; resend only after a report; open only when the
/// caller can open a chart. सामान्य has none of the contact or report ones (the client page stays); a chart's saved
/// phone and e-mail stay as they are.
List<ClientAction> clientActions(ChartRecord c, ChartDb db, {bool canOpen = true, bool page = true}) => [
  if (modeShows(modeIn(db), ProOnly.clients)) ...[
    if (phoneOf(c) != null) ...[ClientAction.call, ClientAction.whatsapp],
    if (c.email?.isNotEmpty ?? false) ClientAction.email,
    ClientAction.report,
    if (db.reportsFor(c.id).isNotEmpty) ClientAction.resend,
  ],
  if (canOpen) ClientAction.open,
  if (page) ClientAction.page,
  ClientAction.edit,
  db.pinnedIds().contains(c.id) ? ClientAction.unpin : ClientAction.pin,
  ClientAction.trash,
];

/// The long-press sheet for [client]. [onOpen]: opens a chart (the client's, or one of its horary questions);
/// without it there is no "Open chart". [onChanged]: after an edit, pin or trash (and its Undo), to redraw the list.
/// [settings]: the report branding (default: read from [db]). [extra]: the caller's own rows (icon, label, action),
/// before Trash (home's "off the recent list").
Future<void> showClientActions(
  BuildContext context,
  ChartRecord client, {
  required ChartDb db,
  required Engine engine,
  AppSettings? settings,
  ValueChanged<ChartRecord>? onOpen,
  VoidCallback? onChanged,
  List<(IconData, String, VoidCallback)> extra = const [],
}) async {
  final a = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) =>
        ClientActionsSheet(client: client, db: db, engine: engine, canOpen: onOpen != null, extra: extra),
  );
  if (a is VoidCallback) return a();
  if (a is! ClientAction || !context.mounted) return;
  await runClientAction(context, a, client,
      db: db, engine: engine, settings: settings, onOpen: onOpen, onChanged: onChanged);
}

/// Does [a] for [c] from [context] (a page or list still on screen).
Future<void> runClientAction(
  BuildContext context,
  ClientAction a,
  ChartRecord c, {
  required ChartDb db,
  required Engine engine,
  AppSettings? settings,
  ValueChanged<ChartRecord>? onOpen,
  VoidCallback? onChanged,
}) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.of(context);
  Future<void> link(String url) async {
    var ok = false;
    try {
      ok = await openLink(url);
    } catch (_) {}
    if (!ok) m.showSnackBar(SnackBar(content: Text(l.uxcOpenFailed)));
  }

  Future<void> report({bool resend = false}) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReportBuilder(chart: c, engine: engine, settings: settings ?? AppSettings(db), resend: resend),
    ));
    onChanged?.call(); // the report log
  }

  switch (a) {
    case ClientAction.call:
      await link('tel:${phoneOf(c)}');
    case ClientAction.whatsapp:
      await link(waLink(phoneOf(c)!));
    case ClientAction.email:
      await link('mailto:${c.email}');
    case ClientAction.report:
      await report();
    case ClientAction.resend:
      await report(resend: true);
    case ClientAction.open:
      onOpen?.call(c);
    case ClientAction.page:
      final open = await openClientPage(context, c, db: db, engine: engine, settings: settings);
      onChanged?.call(); // edited, pinned or trashed there
      if (open != null) onOpen?.call(open);
    case ClientAction.edit:
      await editClient(context, c, db: db, engine: engine);
      onChanged?.call();
    case ClientAction.pin || ClientAction.unpin:
      db.setPinned(c.id, a == ClientAction.pin);
      onChanged?.call();
    case ClientAction.trash:
      db.trash(c.id);
      onChanged?.call();
      m
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(l.uxcTrashed(1)),
          action: SnackBarAction(label: l.flowUndo, onPressed: () {
            db.restore(c.id);
            onChanged?.call();
          }),
        ));
  }
}

/// The birth form for [c]; saved, and an open copy in the workspace follows. The saved chart, or null.
Future<ChartRecord?> editClient(BuildContext context, ChartRecord c, {required ChartDb db, required Engine engine})
    async {
  final ws = context.findAncestorStateOfType<WorkspaceState>();
  final e = await showBirthEntry(context, engine, initial: c, profileId: c.profileId, db: db);
  if (e == null) return null;
  db.save(e);
  if (ws != null && ws.mounted) {
    ws.update(() {
      for (final o in ws.open.where((o) => o.rec.id == e.id)) {
        o.rec = e;
      }
    });
  }
  return e;
}

/// The initials in a tinted circle: one or two letters (a Devanagari letter with its vowel sign).
class ClientAvatar extends StatelessWidget {
  const ClientAvatar(this.name, {super.key, this.size = 40, this.selected = false});
  final String name;
  final double size;

  /// Ticked (a selection): a check mark in place of the letters.
  final bool selected;

  /// The app's one rule: the first letters of the first and last words ("Ram Kumar Sharma" → "RS"), as the desktop
  /// rail shows them; "?" for no name.
  static String initials(String name) {
    final w = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (w.isEmpty) return '?';
    // Devanagari: two syllables read as a word ("रामि"), so the first one alone
    if (RegExp(r'[\u0900-\u097F]').hasMatch(w.first)) return w.first.characters.first;
    return [w.first, if (w.length > 1) w.last].map((x) => x.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? tok.accent : tok.selection),
        child: selected
            ? Icon(Icons.check, color: tok.panel, size: size * .55)
            : Text(
                initials(name),
                maxLines: 1,
                textScaler: TextScaler.noScaling, // the circle does not grow with the text
                style: TextStyle(fontSize: size * .38, fontWeight: FontWeight.w600, color: tok.accent, height: 1.1),
              ),
      ),
    );
  }
}

/// The sheet's body: who it is, the contact and report buttons in a row, then the rest as a list. Pops the action.
class ClientActionsSheet extends StatelessWidget {
  const ClientActionsSheet(
      {super.key, required this.client, required this.db, required this.engine, this.canOpen = true,
      this.extra = const []});
  final ChartRecord client;

  /// The caller's own rows, before Trash; a tap pops its callback.
  final List<(IconData, String, VoidCallback)> extra;
  final ChartDb db;
  final Engine engine;
  final bool canOpen;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), tt = Theme.of(context).textTheme, tok = context.tokens;
    final c = client;
    final acts = clientActions(c, db, canOpen: canOpen);
    final tag = c.kind == 'natal' ? dashaTag(context, engine, c) : null;
    void pick(ClientAction a) => Navigator.pop(context, a);

    // the contact and report buttons: large, a label under each
    final quick = [
      // no number yet: adding one is the first contact action (it opens the form); none in सामान्य
      if (phoneOf(c) == null && modeShows(modeIn(db), ProOnly.clients)) (ClientAction.edit, Icons.add_call, l.uxcAddPhone),
      for (final a in acts)
        ?switch (a) {
          ClientAction.call => (a, Icons.call_outlined, l.uxcCall),
          ClientAction.whatsapp => (a, Icons.chat_outlined, l.uxcWhatsApp),
          ClientAction.email => (a, Icons.mail_outline, l.uxcEmail),
          ClientAction.report => (a, Icons.picture_as_pdf_outlined, l.uxcNewReport),
          _ => null,
        },
    ];
    Widget tile(ClientAction a, IconData icon, String title, {bool danger = false}) => ListTile(
      key: ValueKey('clientAction ${a.name}'),
      leading: Icon(icon, color: danger ? Theme.of(context).colorScheme.error : null),
      title: Text(title, style: danger ? TextStyle(color: Theme.of(context).colorScheme.error) : null),
      onTap: () => pick(a),
    );
    final last = db.reportsFor(c.id).firstOrNull;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
              child: Row(children: [
                ClientAvatar(chartName(l, c), size: 48),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(chartName(l, c), style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text('${dateTime(naive(c.birthLocal))} · ${placeTextOf(Terms.of(context), c).split(',').first}',
                        style: tt.bodySmall!.copyWith(color: tok.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (tag != null) Text(tag, style: tt.labelMedium!.copyWith(color: tok.accent)),
                  ]),
                ),
              ]),
            ),
            if (quick.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s),
                child: Row(children: [
                  for (final (a, icon, label) in quick)
                    Expanded(
                      child: InkWell(
                        key: ValueKey('clientAction ${a == ClientAction.edit ? 'addPhone' : a.name}'),
                        borderRadius: BorderRadius.circular(Radii.panel),
                        onTap: () => pick(a),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.s),
                          child: Column(children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(color: tok.selection, shape: BoxShape.circle),
                              child: Icon(icon, color: tok.accent),
                            ),
                            const SizedBox(height: Space.xs),
                            Text(label, style: tt.labelMedium, textAlign: TextAlign.center, maxLines: 2),
                          ]),
                        ),
                      ),
                    ),
                  // never one huge button alone: up to four slots
                  for (var i = quick.length; i < 3; i++) const Spacer(),
                ]),
              ),
              const Divider(height: Space.l),
            ],
            for (final a in acts) ...[
              if (a == ClientAction.trash)
                for (final (icon, label, go) in extra)
                  ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, go)),
              ?switch (a) {
                ClientAction.resend => tile(a, Icons.replay, l.sendResendOn(sentDay(last!))),
                ClientAction.open => tile(a, Icons.open_in_new, l.uxcOpenChart),
                ClientAction.page => tile(a, Icons.person_outline, l.sendClient),
                ClientAction.edit => tile(a, Icons.edit_outlined, l.editChart),
                ClientAction.pin => tile(a, Icons.push_pin_outlined, l.flowPin),
                ClientAction.unpin => tile(a, Icons.push_pin, l.flowUnpin),
                ClientAction.trash => tile(a, Icons.delete_outline, l.moveToTrash, danger: true),
                _ => null,
              },
            ],
          ],
        ),
      ),
    );
  }
}
