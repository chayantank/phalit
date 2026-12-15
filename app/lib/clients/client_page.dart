/// ग्राहक विवरण: one client on one page (in सामान्य without the contact, sent and new-report parts). Who it is, the phone and e-mail (a tap calls or writes), the running dasha,
/// the client's charts (the birth chart and the horary questions asked), the reports sent with resend, and the notes.
library;

import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../mobile/home_today.dart' show dashaTag;
import '../reports/sharing.dart' show phoneOf, sentDay;
import '../settings/app_settings.dart';
import '../shell/workspace.dart' show chartName;
import '../ui/ui.dart';
import 'client_actions.dart';

/// The client page for [client]; resolves to a chart to open (the birth chart or a horary question's), or null.
Future<ChartRecord?> openClientPage(BuildContext context, ChartRecord client,
        {required ChartDb db, required Engine engine, AppSettings? settings}) =>
    Navigator.of(context).push<ChartRecord>(MaterialPageRoute(
      builder: (_) => ClientPage(client: client, db: db, engine: engine, settings: settings),
    ));

/// An Indian mobile as it is read aloud, "+91 94250 12345"; other numbers as stored.
String phoneText(String phone) => RegExp(r'^\+91\d{10}$').hasMatch(phone)
    ? '+91 ${phone.substring(3, 8)} ${phone.substring(8)}'
    : phone;

class ClientPage extends StatefulWidget {
  const ClientPage({super.key, required this.client, required this.db, required this.engine, this.settings});
  final ChartRecord client;
  final ChartDb db;
  final Engine engine;
  final AppSettings? settings;

  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  late ChartRecord c = widget.client;
  ChartDb get db => widget.db;

  Future<void> _run(ClientAction a) async {
    if (a == ClientAction.edit) {
      final e = await editClient(context, c, db: db, engine: widget.engine);
      if (e != null && mounted) setState(() => c = e);
      return;
    }
    await runClientAction(context, a, c,
        db: db,
        engine: widget.engine,
        settings: widget.settings,
        onOpen: (r) => Navigator.pop(context, r),
        onChanged: () {
          if (mounted) setState(() {});
        });
    // trashed: the page closes (the list behind has the Undo)
    if (a == ClientAction.trash && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), tt = Theme.of(context).textTheme, tok = context.tokens, t = Terms.of(context);
    final phone = phoneOf(c);
    final email = c.email?.isNotEmpty ?? false ? c.email : null;
    final pinned = db.pinnedIds().contains(c.id);
    final natal = c.kind == 'natal';
    final tag = natal ? dashaTag(context, widget.engine, c) : null;
    final born = naive(c.birthLocal);
    final now = DateTime.now();
    final age = now.year - born.year - (now.month * 100 + now.day < born.month * 100 + born.day ? 1 : 0);
    final sent = db.reportsFor(c.id);
    // सामान्य: no contact details, reports sent or new report (KAN-42)
    final pro = modeShows(modeIn(db), ProOnly.clients);
    final questions = natal ? db.horaryFor(c.id) : const <HoraryEntry>[];
    final notes = [
      if (c.notes case final n? when n.isNotEmpty) (l.notes, n),
      if (c.tags.isNotEmpty) (l.tags, c.tags.join(', ')),
      if (c.folder case final f? when f.isNotEmpty) (l.folder, f),
    ];
    String verdict(String? v) => switch (v) {
      'yes' => l.kpVerdictYes,
      'qualified' => l.kpVerdictQualified,
      'no' => l.kpVerdictNo,
      null => '–',
      _ => l.kpVerdictUnknown,
    };
    Widget section(String title, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: SectionHeader(title, trailing: trailing),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l.sendClient),
        actions: [
          IconButton(
            key: const ValueKey('clientEdit'),
            tooltip: l.editChart,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _run(ClientAction.edit),
          ),
          PopupMenuButton<ClientAction>(
            tooltip: l.uxcMore,
            onSelected: _run,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: pinned ? ClientAction.unpin : ClientAction.pin,
                child: Text(pinned ? l.flowUnpin : l.flowPin),
              ),
              PopupMenuItem(value: ClientAction.trash, child: Text(l.moveToTrash)),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: Space.l + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          // who: initials, name, sex and age, birth
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClientAvatar(chartName(l, c), size: 56),
              const SizedBox(width: Space.l),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(chartName(l, c), style: tt.titleLarge)),
                    if (pinned) ...[
                      const SizedBox(width: Space.s),
                      Icon(Icons.push_pin, size: 16, color: tok.muted, semanticLabel: l.flowPinned),
                    ],
                  ]),
                  if (natal)
                    Text(
                      [
                        if (c.sex == 'm') l.male,
                        if (c.sex == 'f') l.female,
                        if (age >= 0 && age < 150) l.uxcAge(age),
                      ].join(' · '),
                      style: tt.bodyMedium!.copyWith(color: tok.muted),
                    ),
                  const SizedBox(height: Space.xs),
                  Text(birthText(c, weekday: t), style: tt.bodySmall),
                  Text(placeTextOf(t, c), style: tt.bodySmall),
                ]),
              ),
            ]),
          ),
          if (tag != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                decoration: BoxDecoration(color: tok.sunken, borderRadius: BorderRadius.circular(Radii.control)),
                child: Row(children: [
                  Text('${l.uxcRunningDasha}: ', style: tt.bodyMedium!.copyWith(color: tok.muted)),
                  Expanded(child: Text(tag, style: tt.titleSmall!.copyWith(color: tok.accent))),
                ]),
              ),
            ),

          // contact: a tap on the number calls, the chat icon opens WhatsApp
          if (pro) section(l.uxcContact),
          if (pro && phone != null)
            ListTile(
              key: const ValueKey('clientPhone'),
              leading: const Icon(Icons.call_outlined),
              title: Text(phoneText(phone)),
              subtitle: Text(l.sendPhone),
              onTap: () => _run(ClientAction.call),
              trailing: IconButton(
                key: const ValueKey('clientWhatsApp'),
                tooltip: l.uxcWhatsApp,
                icon: Icon(Icons.chat_outlined, color: tok.accent),
                onPressed: () => _run(ClientAction.whatsapp),
              ),
            ),
          if (pro && email != null)
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(email),
              subtitle: Text(l.sendEmail),
              onTap: () => _run(ClientAction.email),
            ),
          if (pro && phone == null)
            ListTile(
              key: const ValueKey('clientAddPhone'),
              leading: Icon(Icons.add_call, color: tok.accent),
              title: Text(l.uxcAddPhone, style: TextStyle(color: tok.accent)),
              onTap: () => _run(ClientAction.edit),
            ),

          // the client's charts: the birth chart, then the horary questions asked, newest first
          section(l.uxcCharts),
          ListTile(
            key: const ValueKey('clientBirthChart'),
            leading: const Icon(Icons.description_outlined),
            title: Text(natal ? l.uxcBirthChart : chartName(l, c)),
            subtitle: Text(dateTime(born)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(context, c),
          ),
          for (final h in questions)
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(
                [l.v102vHoraryName(h.number), if (h.question.isNotEmpty) h.question].join(': '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text([
                if (h.event != null) '${l.kpEventName(h.event!)}: ${verdict(h.verdict)}',
                dmy(utcFromJd(h.jdUt).toLocal()),
              ].join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final r = db.get(h.chartId);
                if (r != null) Navigator.pop(context, r);
              },
            ),
          if (natal && questions.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l + 40, 0, Space.l, Space.s),
              child: Text(l.uxcNoQuestions, style: tt.bodySmall!.copyWith(color: tok.muted)),
            ),

          // the reports given, newest first, with the last one again
          if (pro) ...[
          section(
            l.sendSent,
            trailing: sent.isEmpty
                ? null
                : TextButton.icon(
                    key: const ValueKey('clientResend'),
                    onPressed: () => _run(ClientAction.resend),
                    icon: const Icon(Icons.replay, size: 18),
                    label: Text(l.sendResend),
                  ),
          ),
          if (sent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Text(l.sendNoneSent, style: tt.bodySmall!.copyWith(color: tok.muted)),
            )
          else
            for (final r in sent.take(20))
              ListTile(
                dense: true,
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text('${sentDay(r)} · ${l.reportModel(r.model)}'),
                subtitle: Text(l.v111SentVia(r.via)),
              ),
          ],
          if (notes.isNotEmpty) ...[
            section(l.notes),
            Padding(padding: const EdgeInsets.symmetric(horizontal: Space.l), child: KeyValueList(notes)),
          ],
        ],
      ),
      // the two things a visit is for, in thumb reach
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(color: tok.panel, border: Border(top: BorderSide(color: tok.line))),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Row(children: [
              if (pro) ...[
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('clientReport'),
                  onPressed: () => _run(ClientAction.report),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(l.uxcNewReport),
                ),
              ),
              const SizedBox(width: Space.m),
              ],
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('clientOpen'),
                  onPressed: () => Navigator.pop(context, c),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l.uxcOpenChart),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
