import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../charts/chart_data.dart' show ChartStyle;
import '../data/db_location.dart';
import '../data/engine.dart';
import '../import/import_screen.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_shell.dart' show kpTabOn, kpTabSetting;
import '../shell/chart_database.dart';
import '../shell/shortcuts.dart';
import '../entry/form_row.dart';
import '../ui/ui.dart';
import 'app_settings.dart';
import 'branding_fields.dart';
import 'data_safety.dart';
import 'licences.dart';
import 'practice.dart';
import 'profiles.dart';

/// Settings: profiles, display, your data, keyboard, about.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings, required this.dbPath, this.engine});
  final AppSettings settings;

  /// The file at start-up; [AppSettings.path] is the live one (the file can be moved from here).
  final String dbPath;

  /// For .jhd and CSV import; without it the import entry is hidden.
  final Engine? engine;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final l = L.of(context);
          final s = settings;
          final tt = Theme.of(context).textTheme;
          Widget seg<T>(T value, Map<T, String> options, ValueChanged<T> set) =>
              Segments(value: value, options: options, onChanged: set);
          Widget group(String title, Widget child, {EdgeInsets padding = const EdgeInsets.all(Space.l)}) => Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: PanelFrame(title: title, padding: padding, child: child),
              );
          String opt(Profile p, String k) => optionLabel(l, p.options[k]!);
          return Scaffold(
            backgroundColor: context.tokens.canvas,
            appBar: AppBar(title: Text(l.settings)),
            // the last button clear of the system navigation bar
            body: ListView(
                padding: const EdgeInsets.all(Space.m)
                    .copyWith(bottom: Space.m + MediaQuery.viewPaddingOf(context).bottom),
                children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    group(
                      l.profiles,
                      padding: EdgeInsets.zero,
                      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        DenseTable(
                          moreLabel: l.dbAllColumns,
                          columns: [
                            Col(l.profile),
                            Col(l.ayanamsa),
                            Col(l.node, priority: 2),
                            Col(l.houses, priority: 3),
                            Col(l.dashaYear, priority: 1),
                            Col(l.sunrise, priority: 4),
                            Col(l.flowKarakas, numeric: true, priority: 5),
                          ],
                          rows: [
                            for (final p in builtinProfiles)
                              DenseRow(
                                [
                                  '${p.id == s.profileId ? '● ' : '○ '}${profileName(l, p)}'
                                      '${p.id == s.profileId ? '  (${l.defaultLabel})' : ''}',
                                  opt(p, 'ayanamsa'),
                                  opt(p, 'node'),
                                  opt(p, 'houses'),
                                  opt(p, 'year'),
                                  opt(p, 'sunrise'),
                                  opt(p, 'karakas'),
                                ],
                                selected: p.id == s.profileId,
                                strong: p.id == s.profileId,
                                onTap: () => s.profileId = p.id,
                              ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(Space.m),
                          child: Text(l.dbProfilesHelp, style: tt.labelSmall), // neither "click" nor "tap"
                        ),
                      ]),
                    ),
                    group(
                      l.display,
                      Column(children: [
                        FormRow(
                          l.theme,
                          seg(s.theme, {
                            AppTheme.system: l.themeSystem, // the default
                            AppTheme.light: l.themeLight,
                            AppTheme.dark: l.themeDark,
                            AppTheme.contrast: l.themeContrast,
                          }, (v) => s.theme = v),
                        ),
                        // the first run's name and control on a phone; a computer keeps the fine slider (zoom keys)
                        FormRow(
                          l.chart11TextSize,
                          context.tokens.touch
                              ? TextSizeChoice(settings: s)
                              : Row(children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 280),
                                child: Slider(
                                  value: s.zoom,
                                  min: 0.7,
                                  max: 2.0,
                                  divisions: 13,
                                  label: '${(s.zoom * 100).round()}%',
                                  semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                                  onChanged: (v) => s.zoom = v,
                                ),
                              ),
                            ),
                            Text('${(s.zoom * 100).round()}%', style: tt.bodySmall),
                          ]),
                        ),
                        FormRow(
                          l.chartStyle,
                          seg(s.chartStyle, {
                            ChartStyle.north: l.styleNorth,
                            ChartStyle.south: l.styleSouth,
                            ChartStyle.east: l.styleEast,
                          }, (v) => s.chartStyle = v),
                        ),
                        // the phone's third bottom tab (mobile_shell.dart): Transit, or KP for daily KP work
                        if (defaultTargetPlatform == TargetPlatform.android)
                          StatefulBuilder(
                            builder: (context, again) => FormRow(
                              l.sendThirdTab,
                              seg(kpTabOn(s.db) ? 'kp' : 'transit', {'transit': l.transit, 'kp': l.kp},
                                  (v) => again(() => s.db.setSetting(kpTabSetting, v))),
                            ),
                          ),
                        // label left, switch right (a phone stacked the switch under its label)
                        Material(
        type: MaterialType.transparency, // on the panel's box: the ink shows
        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l.shellPlanetColours, style: tt.labelMedium),
                          value: s.planetColours,
                          onChanged: (v) => s.planetColours = v,
                        )),
                        FormRow(
                          l.language,
                          seg(s.language ?? Localizations.localeOf(context).languageCode,
                              const {'en': 'English', 'hi': 'हिन्दी'}, (v) => s.language = v),
                        ),
                        // charts and tables can be Devanagari under an English UI, and the other way round
                        FormRow(
                          l.chartLabels,
                          seg(s.chartLabels ?? 'ui', {'ui': l.chartLabelsUi, 'en': l.chartLabelsEn, 'hi': l.chartLabelsHi},
                              (v) => s.chartLabels = v == 'ui' ? null : v),
                        ),
                        // each mode shown by what it does to a name (Jupiter / Guru); the Hindi UI always uses Hindi names,
                        // so the choice is hidden there
                        if (!Terms.of(context).hindi) FormRow(
                          l.names,
                          seg(s.names, {for (final n in Names.values) n: Terms(names: n).planet('jupiter')},
                              (v) => s.names = v),
                        ),
                      ]),
                    ),
                    group(
                      l.dataYourData,
                      Column(children: [
                        YourDataRows(db: s.db, onRestored: s.reloaded),
                        FormRow(
                          l.flowImportExport,
                          Wrap(spacing: Space.m, runSpacing: Space.s, children: [
                            if (engine case final e?)
                              OutlinedButton.icon(
                                icon: const Icon(Icons.file_open_outlined),
                                label: Text(l.flowImportCharts),
                                onPressed: () => openImport(context, s.db, e, s.profileId),
                              ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.save_alt),
                              label: Text(l.exportAll),
                              onPressed: () => exportCharts(context, s.db.list(), s.db),
                            ),
                          ]),
                        ),
                        // where the file is: for the technically minded, not in everyone's way
                        ExpansionTile(
                          title: Text(l.dbAdvanced, style: tt.labelMedium),
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(top: Space.s),
                          shape: const Border(),
                          collapsedShape: const Border(),
                          children: [FormRow(l.databaseFile, DatabaseFileTile(settings: s))],
                        ),
                      ]),
                    ),
                    group(l.brandYourPractice, BrandingFields(settings: s)),
                    if (!context.tokens.touch) // no keys on a phone or tablet
                      group(
                        l.keyboard,
                        padding: EdgeInsets.zero,
                        DenseTable(
                          columns: [Col(l.flowAction), Col(l.flowShortcut)],
                          rows: [for (final a in Act.values) DenseRow([actLabel(l, a), keyLabel(a)])],
                        ),
                      ),
                    group(
                      l.about,
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SelectableText(l.aboutText, style: tt.bodySmall),
                        if (s.nameIn(context) case final n when n.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.s),
                            child: Text(l.brandMadeFor(n), style: tt.bodySmall),
                          ),
                        FormRow(l.sourceCode, SelectableText(sourceCodeUrl, style: tt.bodySmall)),
                        FormRow(
                          l.licences,
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.description_outlined),
                              label: Text(l.licences),
                              onPressed: () => showLicensePage(
                                context: context,
                                applicationName: l.appTitle,
                                applicationLegalese: 'Copyright © 2026 Chayan Tank. AGPL-3.0-or-later. $sourceCodeUrl',
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]),
          );
        },
      );
}

/// The database file: where it is, move it elsewhere (a copy; the old file is kept), or open another.
class DatabaseFileTile extends StatelessWidget {
  const DatabaseFileTile({super.key, required this.settings});
  final AppSettings settings;

  Future<void> _move(BuildContext context) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.of(context);
    final old = settings.path;
    try {
      final dir = (await FilePicker.pickDirectory(dialogTitle: l.flowMoveDatabase))?.toFilePath();
      if (dir == null) return;
      final to = await settings.moveDatabase(dir);
      m.showSnackBar(SnackBar(content: Text(l.flowDatabaseMoved(to, old))));
    } catch (e) {
      m.showSnackBar(errorSnack(m, l.flowDatabaseError, e));
    }
  }

  Future<void> _open(BuildContext context) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.of(context);
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['db', 'sqlite']);
      final path = f?.path;
      if (path == null) return;
      final bad = checkDatabaseFile(path);
      if (bad != null) throw bad;
      await settings.useDatabase(path);
      m.showSnackBar(SnackBar(content: Text(l.flowDatabaseOpened(path))));
    } catch (e) {
      m.showSnackBar(errorSnack(m, l.flowDatabaseError, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SelectableText(settings.path, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: Space.s),
      // shortcut: desktop only; Android keeps the file in app storage (a SAF-picked folder is not a plain path)
      if (!Platform.isAndroid)
        Wrap(spacing: Space.m, runSpacing: Space.s, children: [
          OutlinedButton(onPressed: () => _move(context), child: Text(l.flowMoveDatabase)),
          OutlinedButton(onPressed: () => _open(context), child: Text(l.flowOpenDatabase)),
        ]),
    ]);
  }
}

/// Text size as three named steps (normal, large, very large) with the app redrawn at once; used by the first run and
/// Settings. A zoom set elsewhere (the zoom keys on a computer) shows no step selected.
class TextSizeChoice extends StatelessWidget {
  const TextSizeChoice({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), s = settings;
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<double>(
        key: const ValueKey('textSize'),
        showSelectedIcon: false,
        emptySelectionAllowed: true,
        segments: [
          for (final (z, name) in [(1.0, l.chart11SizeNormal), (1.2, l.chart11SizeLarge), (1.5, l.chart11SizeHuge)])
            ButtonSegment(value: z, label: Text(name, maxLines: 1, softWrap: false)),
        ],
        selected: {
          for (final z in [1.0, 1.2, 1.5])
            if ((s.zoom - z).abs() < .05) z,
        },
        onSelectionChanged: (v) {
          if (v.isNotEmpty) s.zoom = v.first;
        },
      ),
    );
  }
}
