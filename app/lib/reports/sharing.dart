// Sending a report to its client: the send sheet, and the client's details with the reports sent before (chart menu,
// chart database). The report builder does the sending and logs it (ChartDb.logReport).
import 'package:material_ui/material_ui.dart';

import '../clients/client_page.dart' show openClientPage;
import '../data/db.dart';
import '../l10n/app_localizations.dart';
import '../platform/share.dart';
import '../shell/workspace.dart' show WorkspaceState;
import '../ui/ui.dart';

/// How a report leaves the builder. [chat] and [copy] only help find the client in WhatsApp; nothing is sent.
enum SendWay { whatsapp, email, share, save, chat, copy }

/// The chart's phone as `+` and digits, or null when it has none (or an unusable one, from an import).
String? phoneOf(ChartRecord c) => c.phone == null ? null : normalisePhone(c.phone!);

/// The send sheet: Android sends to WhatsApp (the honest flow said: WhatsApp asks for the contact), by e-mail or to
/// other apps, and with a number helps find the chat; desktop e-mails, saves or shares. The way picked, or null.
Future<SendWay?> pickSendWay(BuildContext context, ChartRecord c) => showModalBottomSheet<SendWay>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (ctx) {
    final l = L.of(ctx);
    final phone = phoneOf(c);
    final email = c.email?.isNotEmpty ?? false ? c.email : null;
    Widget tile(SendWay w, IconData icon, String title, [String? sub]) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: sub == null ? null : Text(sub),
      onTap: () => Navigator.pop(ctx, w),
    );
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Text(l.sendTitle, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            if (shareInsteadOfSave) ...[
              tile(SendWay.whatsapp, Icons.send, l.sendWhatsApp, l.uxcSendHowShort),
              if (phone != null) ...[
                tile(SendWay.copy, Icons.copy, l.sendCopyNumber, '$phone · ${l.sendHowNumber}'),
                tile(SendWay.chat, Icons.chat_outlined, l.sendOpenChat, phone),
              ],
              tile(SendWay.email, Icons.mail_outline, l.sendByEmail, email ?? l.uxcNoEmail),
              tile(SendWay.share, Icons.share, l.sendOtherApps),
            ] else ...[
              tile(SendWay.email, Icons.mail_outline, l.sendByEmail, email ?? l.uxcNoEmail),
              tile(SendWay.save, Icons.save_alt, l.flowSavePdf),
              tile(SendWay.share, Icons.ios_share, l.reportShare),
            ],
          ],
        ),
      ),
    );
  },
);

/// When a report was sent, as a date in the device's zone.
String sentDay(ReportSent r) => dmy(DateTime.parse(r.sent).toLocal());

/// The client's phone and e-mail, then the reports sent, newest first; [onResend] makes the last one again.
class ClientDetails extends StatelessWidget {
  const ClientDetails(this.chart, this.db, {super.key, this.onResend});
  final ChartRecord chart;
  final ChartDb db;
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final sent = db.reportsFor(chart.id);
    final contact = [
      if (chart.phone case final p? when p.isNotEmpty) (l.sendPhone, p),
      if (chart.email case final e? when e.isNotEmpty) (l.sendEmail, e),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (contact.isNotEmpty) KeyValueList(contact),
        SectionHeader(
          l.sendSent,
          trailing: sent.isEmpty || onResend == null ? null : TextButton(onPressed: onResend, child: Text(l.sendResend)),
        ),
        if (sent.isEmpty)
          Text(l.sendNoneSent, style: tt.bodySmall?.copyWith(color: context.tokens.muted))
        else
          for (final r in sent.take(20))
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${sentDay(r)} · ${l.reportModel(r.model)} · ${l.v111SentVia(r.via)}', style: tt.bodySmall),
                Text(r.fileName, style: tt.labelSmall?.copyWith(color: context.tokens.muted)),
              ]),
            ),
      ],
    );
  }
}

/// The client page for [c] (the phone's chart menu): a chart picked there opens in the workspace. Outside a workspace
/// (no engine to hand), the [ClientDetails] sheet.
Future<void> showClientDetails(BuildContext context, ChartRecord c, ChartDb db, {VoidCallback? onResend}) async {
  final ws = context.findAncestorStateOfType<WorkspaceState>();
  if (ws != null) {
    final open = await openClientPage(context, c, db: db, engine: ws.engine, settings: ws.widget.settings);
    if (open != null && ws.mounted) ws.openChart(open);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${L.of(ctx).sendClient} · ${c.name}', style: Theme.of(ctx).textTheme.titleMedium),
          ClientDetails(c, db, onResend: onResend == null ? null : () {
            Navigator.pop(ctx);
            onResend();
          }),
        ]),
      ),
    ),
  );
}
