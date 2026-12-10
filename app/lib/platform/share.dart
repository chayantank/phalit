/// Android hands files to the share sheet (reports via the share sheet), or straight to WhatsApp or an e-mail app;
/// desktop keeps its save dialogs.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// True where a finished file goes to the share sheet instead of a save dialog.
bool get shareInsteadOfSave => defaultTargetPlatform == TargetPlatform.android;

/// Opens the system share sheet with one file of [bytes] named [name] (the plugin writes it to the app's cache).
/// True unless the sheet was closed without picking an app (where the system tells).
Future<bool> shareFile(Uint8List bytes, String name, String mime) async =>
    (await SharePlus.instance
            .share(ShareParams(files: [XFile.fromData(bytes, mimeType: mime)], fileNameOverrides: [name])))
        .status !=
    ShareResultStatus.dismissed;

/// A finished file: the share sheet on Android, a save dialog elsewhere; [toFolder]: the save dialog on Android too
/// (the system's "save to" picker: Downloads, an SD card, Drive). True only when it was saved or handed to an app.
Future<bool> saveOrShare(List<int> bytes, String name, String mime, {bool toFolder = false}) async {
  final b = Uint8List.fromList(bytes);
  if (shareInsteadOfSave && !toFolder) {
    final r = await SharePlus.instance
        .share(ShareParams(files: [XFile.fromData(b, mimeType: mime)], fileNameOverrides: [name]));
    return r.status == ShareResultStatus.success;
  }
  return await FilePicker.saveFile(fileName: name, bytes: b, mimeType: mime) != null;
}

// ---------------------------------------------------------------- a report to a client (packages/phalit_send)

const _send = MethodChannel('phalit/send');

/// WhatsApp, then WhatsApp Business: tried in turn by [sendToWhatsApp].
const whatsAppPackages = ['com.whatsapp', 'com.whatsapp.w4b'];

/// [bytes] written as [name] in cache/phalit_send, the folder the send plugin lends files from (older ones removed).
Future<String> _lendable(Uint8List bytes, String name) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/phalit_send');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  final f = File('${dir.path}/$name');
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
}

/// Android: the PDF straight to WhatsApp, else WhatsApp Business, else the share sheet. WhatsApp then asks for the
/// contact: Android has no public way to attach a file to one chat. 'whatsapp', or 'share' when neither is installed.
Future<String> sendToWhatsApp(Uint8List bytes, String name) async {
  final path = await _lendable(bytes, name);
  for (final p in whatsAppPackages) {
    if (await _send.invokeMethod<bool>('sendFile', {'path': path, 'mime': 'application/pdf', 'package': p}) == true) {
      return 'whatsapp';
    }
  }
  await _send.invokeMethod<bool>('sendFile', {'path': path, 'mime': 'application/pdf'});
  return 'share';
}

/// Android: the PDF to an e-mail app with [email] (the client's, if known) and [subject] filled in; the share sheet when
/// there is no e-mail app.
Future<void> sendByEmail(Uint8List bytes, String name, {String? email, required String subject}) async {
  final path = await _lendable(bytes, name);
  await _send.invokeMethod<bool>(
      'sendFile', {'path': path, 'mime': 'application/pdf', 'email': email, 'subject': subject});
}

/// The client's WhatsApp chat: `https://wa.me/919876543210` for `+919876543210` (see normalisePhone).
String waLink(String phone) => 'https://wa.me/${phone.replaceAll(RegExp(r'\D'), '')}';

/// A new e-mail to [to] with [subject] and [body] filled in (no attachment: a mailto link cannot carry one).
String mailtoLink(String to, String subject, String body) =>
    'mailto:$to?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';

/// Opens [url] in the app that takes it (WhatsApp for wa.me, the mail app for mailto). False when nothing did.
Future<bool> openLink(String url) async {
  if (defaultTargetPlatform == TargetPlatform.android) return await _send.invokeMethod<bool>('view', {'uri': url}) == true;
  // no shell in between: the link is one argument, never read as a command
  final (cmd, args) = switch (defaultTargetPlatform) {
    TargetPlatform.macOS => ('open', [url]),
    TargetPlatform.windows => ('rundll32', ['url.dll,FileProtocolHandler', url]),
    _ => ('xdg-open', [url]),
  };
  return (await Process.run(cmd, args)).exitCode == 0;
}
