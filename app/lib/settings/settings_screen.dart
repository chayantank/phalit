import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../charts/chart_data.dart' show ChartStyle;
import '../data/backup.dart' show appVersion;
import '../data/db_location.dart';
import '../data/engine.dart';
import '../import/import_screen.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_shell.dart' show isPhone, isTablet, kpTabOn, kpTabSetting;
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

/// Settings' pages, in order; the keyboard page is on a computer only.
enum SettingsPage { practice, display, calculation, report, data, keyboard, about }

/// Settings: on a phone a list of pages (your practice, appearance, calculation, reports, data and backup, about),
/// each opened on its own; wider, every page as a panel on one scroll.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings, required this.dbPath, this.engine, this.page});
  final AppSettings settings;

  /// The file at start-up; [AppSettings.path] is the live one (the file can be moved from here).
  final String dbPath;

  /// For .jhd and CSV import; without it the import entry is hidden.
  final Engine? engine;

  /// One page alone (a phone's sub-page); null: the list on a phone, everything wider.
  final SettingsPage? page;

  /// A phone: one page at a time (a tablet keeps the panels).
  static bool _paged(BuildContext context) => isPhone(context) && !isTablet(context);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final l = L.of(context);
          final s = settings;
          final paged = _paged(context);
          final pages = [
            for (final p in SettingsPage.values)
              // no keys on a phone or tablet; wider, the report's look stays in Your practice (one preview)
              if ((p != SettingsPage.keyboard || !context.tokens.touch) && (p != SettingsPage.report || paged) &&
                  (s.shows(ProOnly.practice) || (p != SettingsPage.practice && p != SettingsPage.report)) &&
                  (s.shows(ProOnly.calculation) || p != SettingsPage.calculation))
                p,
          ];
          Widget scroll(List<Widget> children) => ListView(
                // the last button clear of the system navigation bar
                padding: const EdgeInsets.all(Space.m)
                    .copyWith(bottom: Space.m + MediaQuery.viewPaddingOf(context).bottom),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                    ),
                  ),
                ],
              );
          final Widget body;
          if (page case final p?) {
            body = scroll([_body(context, p, paged: true)]);
          } else if (paged) {
            // the first page: a plain list, an icon and a one-line summary each
            body = ListView(
              padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom),
              children: [
                // the mode first: one tap, no restart
                ListTile(
                  key: const ValueKey('settings_mode'),
                  leading: Icon(Icons.person_outline, color: context.tokens.accent),
                  title: Text(l.modeRow(modeName(l, s.mode))),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: Space.s),
                    child: ModeChoice(settings: s),
                  ),
                  minVerticalPadding: Space.m,
                ),
                for (final p in pages)
                  ListTile(
                    key: ValueKey('settings_${p.name}'),
                    leading: Icon(_icon(p), color: context.tokens.accent),
                    title: Text(_title(l, p)),
                    subtitle: Text(_summary(context, p), maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    minVerticalPadding: Space.m,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => SettingsScreen(settings: s, dbPath: dbPath, engine: engine, page: p))),
                  ),
              ],
            );
          } else {
            body = scroll([
              Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: PanelFrame(
                  title: l.modeTitle,
                  padding: const EdgeInsets.all(Space.l),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ModeChoice(settings: s),
                    ),
                  ),
                ),
              ),
              for (final p in pages)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: PanelFrame(
                    title: _title(l, p),
                    padding: _tableBody(p) ? EdgeInsets.zero : const EdgeInsets.all(Space.l),
                    child: _body(context, p, paged: false),
                  ),
                ),
            ]);
          }
          return Scaffold(
            backgroundColor: context.tokens.canvas,
            appBar: AppBar(title: Text(page == null ? l.settings : _title(l, page!))),
            body: body,
          );
        },
      );

  static bool _tableBody(SettingsPage p) => p == SettingsPage.calculation || p == SettingsPage.keyboard;

  static IconData _icon(SettingsPage p) => switch (p) {
        SettingsPage.practice => Icons.badge_outlined,
        SettingsPage.display => Icons.palette_outlined,
        SettingsPage.calculation => Icons.calculate_outlined,
        SettingsPage.report => Icons.description_outlined,
        SettingsPage.data => Icons.backup_outlined,
        SettingsPage.keyboard => Icons.keyboard_outlined,
        SettingsPage.about => Icons.info_outline,
      };

  static String _title(L l, SettingsPage p) => switch (p) {
        SettingsPage.practice => l.brandYourPractice,
        SettingsPage.display => l.pol3Appearance,
        SettingsPage.calculation => l.pol3Calculation,
        SettingsPage.report => l.pol3Reports,
        SettingsPage.data => l.pol3DataBackup,
        SettingsPage.keyboard => l.keyboard,
        SettingsPage.about => l.pol3AboutApp,
      };

  String _summary(BuildContext context, SettingsPage p) {
    final l = L.of(context);
    return switch (p) {
      SettingsPage.practice => switch (settings.nameIn(context)) { '' => l.pol3PracticeSub, final n => n },
      SettingsPage.display => l.pol3AppearanceSub,
      SettingsPage.calculation => l.pol3CalculationSub(profileName(l, profileById(settings.profileId))),
      SettingsPage.report => l.pol3ReportsSub,
      SettingsPage.data => l.pol3DataSub,
      SettingsPage.keyboard => '',
      SettingsPage.about => l.pol3AboutSub(appVersion),
    };
  }

  /// A page's controls; [paged]: on its own phone page (cards for the profiles, not the table).
  Widget _body(BuildContext context, SettingsPage page, {required bool paged}) {
    final l = L.of(context);
    final s = settings;
    final tt = Theme.of(context).textTheme;
    Widget seg<T>(T value, Map<T, String> options, ValueChanged<T> set) =>
        Segments(value: value, options: options, onChanged: set);
    String opt(Profile p, String k) => optionLabel(l, p.options[k]!);
    switch (page) {
      case SettingsPage.practice:
        return BrandingFields(settings: s, part: paged ? BrandingPart.practice : null);
      case SettingsPage.report:
        return BrandingFields(settings: s, part: BrandingPart.report);
      case SettingsPage.calculation when paged:
        // a phone: one card per profile, as the first run shows them; the table's columns do not fit
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final p in builtinProfiles)
            Card(
              margin: const EdgeInsets.only(bottom: Space.s),
              color: p.id == s.profileId ? context.tokens.selection : null,
              child: ListTile(
                key: ValueKey('profile_${p.id}'),
                selected: p.id == s.profileId,
                title: Text(profileName(l, p), style: tt.titleSmall),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: Text(profileSummary(l, p)),
                ),
                trailing: Icon(p.id == s.profileId ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: p.id == s.profileId ? context.tokens.accent : context.tokens.muted),
                onTap: () => s.profileId = p.id,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(Space.s),
            child: Text(l.dbProfilesHelp, style: tt.labelSmall),
          ),
        ]);
      case SettingsPage.calculation:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
        ]);
      case SettingsPage.display:
        return Column(children: [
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
          if (defaultTargetPlatform == TargetPlatform.android && s.shows(ProOnly.kpTab))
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
            ),
          ),
          FormRow(
            l.language,
            seg(s.language ?? Localizations.localeOf(context).languageCode, const {'en': 'English', 'hi': 'हिन्दी'},
                (v) => s.language = v),
          ),
          // charts and tables can be Devanagari under an English UI, and the other way round
          FormRow(
            l.chartLabels,
            seg(s.chartLabels ?? 'ui', {'ui': l.chartLabelsUi, 'en': l.chartLabelsEn, 'hi': l.chartLabelsHi},
                (v) => s.chartLabels = v == 'ui' ? null : v),
          ),
          // each mode shown by what it does to a name (Jupiter / Guru); the Hindi UI always uses Hindi names,
          // so the choice is hidden there
          if (!Terms.of(context).hindi)
            FormRow(
              l.names,
              seg(s.names, {for (final n in Names.values) n: Terms(names: n).planet('jupiter')}, (v) => s.names = v),
            ),
        ]);
      case SettingsPage.data:
        return Column(children: [
          YourDataRows(db: s.db, onRestored: s.reloaded),
          FormRow(
            l.flowImportExport,
            Wrap(spacing: Space.m, runSpacing: Space.s, children: [
              if ((engine, s.shows(ProOnly.clients)) case (final e?, true))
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
        ]);
      case SettingsPage.keyboard:
        return DenseTable(
          columns: [Col(l.flowAction), Col(l.flowShortcut)],
          rows: [for (final a in Act.values) DenseRow([actLabel(l, a), keyLabel(a)])],
        );
      case SettingsPage.about:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SelectableText(l.aboutText, style: tt.bodySmall),
          if (s.nameIn(context) case final n when n.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(l.brandMadeFor(n), style: tt.bodySmall),
            ),
          FormRow(l.pol3Version, SelectableText(appVersion, style: tt.bodySmall)),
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
        ]);
    }
  }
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
