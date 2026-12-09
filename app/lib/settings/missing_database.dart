import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db_location.dart';
import '../l10n/app_localizations.dart';
import '../ui/ui.dart';

/// Start-up screen when the database file the user chose is gone (decision 9): never open an empty default
/// silently. "Locate file" picks the moved file; "Use default" opens (or creates) the default one. [onChoose] gets
/// the file to open; the caller remembers it and starts the app.
class MissingDatabaseApp extends StatelessWidget {
  const MissingDatabaseApp({super.key, required this.missing, required this.defaultPath, required this.onChoose});
  final String missing, defaultPath;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final hindi = WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'hi';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, hindi: hindi),
      darkTheme: buildTheme(Brightness.dark, hindi: hindi),
      themeMode: ThemeMode.system,
      locale: Locale(hindi ? 'hi' : 'en'),
      localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
      supportedLocales: L.supportedLocales,
      home: MissingDatabase(missing: missing, defaultPath: defaultPath, onChoose: onChoose),
    );
  }
}

class MissingDatabase extends StatefulWidget {
  const MissingDatabase({super.key, required this.missing, required this.defaultPath, required this.onChoose});
  final String missing, defaultPath;
  final ValueChanged<String> onChoose;

  @override
  State<MissingDatabase> createState() => _MissingDatabaseState();
}

class _MissingDatabaseState extends State<MissingDatabase> {
  String? _error;

  Future<void> _locate() async {
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['db', 'sqlite']);
      final path = f?.path;
      if (path == null) return;
      final bad = checkDatabaseFile(path);
      if (bad != null) throw bad;
      widget.onChoose(path);
    } catch (e) {
      setState(() => _error = '${L.of(context).flowDatabaseError}: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: context.tokens.canvas,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          // scrolls, so the panel takes its content's height (and fits a small window)
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xxl),
            child: PanelFrame(
              title: l.flowDbMissingTitle,
              padding: const EdgeInsets.all(Space.xl),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Notice(l.flowDbMissing(widget.missing)),
                const SizedBox(height: Space.l),
                Text(l.flowDbMissingHelp(widget.defaultPath), style: tt.bodyMedium),
                if (_error != null) ...[const SizedBox(height: Space.l), Notice(_error!, tone: Tone.bad)],
                const SizedBox(height: Space.xl),
                Wrap(alignment: WrapAlignment.end, spacing: Space.m, runSpacing: Space.s, children: [
                  OutlinedButton(onPressed: () => widget.onChoose(widget.defaultPath), child: Text(l.flowUseDefault)),
                  FilledButton(autofocus: true, onPressed: _locate, child: Text(l.flowLocateFile)),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
