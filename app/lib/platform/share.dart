/// Android hands files to the share sheet (decision 7: reports via the share sheet); desktop keeps its save dialogs.
library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// True where a finished file goes to the share sheet instead of a save dialog.
bool get shareInsteadOfSave => defaultTargetPlatform == TargetPlatform.android;

/// Opens the system share sheet with one file of [bytes] named [name] (the plugin writes it to the app's cache).
Future<void> shareFile(Uint8List bytes, String name, String mime) => SharePlus.instance
    .share(ShareParams(files: [XFile.fromData(bytes, mimeType: mime)], fileNameOverrides: [name]));

/// A finished file: the share sheet on Android, a save dialog elsewhere. False when the save dialog was cancelled.
Future<bool> saveOrShare(List<int> bytes, String name, String mime) async {
  final b = Uint8List.fromList(bytes);
  if (shareInsteadOfSave) {
    await shareFile(b, name, mime);
    return true;
  }
  return await FilePicker.saveFile(fileName: name, bytes: b, mimeType: mime) != null;
}
