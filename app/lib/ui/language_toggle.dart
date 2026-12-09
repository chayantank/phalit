import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/terms.dart';
import '../settings/app_settings.dart';

/// One click: English / Hindi UI (the whole app switches live; saved in AppSettings.language), and in the English UI
/// English / Sanskrit names ("Jupiter" / "Guru"). [languageKey], [namesKey]: shortcut labels for the tooltips.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle(this.settings, {super.key, this.languageKey = '', this.namesKey = '', this.names = true});
  final AppSettings settings;
  final String languageKey, namesKey;

  /// Show the names toggle too (false in a narrow app bar; the palette still has it).
  final bool names;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    Widget seg<T>(String tip, T value, Map<T, String> items, ValueChanged<T> set) => Tooltip(
          message: tip,
          child: SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [for (final e in items.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {value},
            onSelectionChanged: (s) => set(s.single),
          ),
        );
    return Wrap(spacing: 8, runSpacing: 4, children: [
      seg('${l.toggleLanguage}  $languageKey', hindi ? 'hi' : 'en', const {'en': 'EN', 'hi': 'हि'},
          (v) => settings.language = v),
      if (names && !hindi)
        seg('${l.toggleNames}  $namesKey', settings.names, {
          for (final n in Names.values) n: Terms(names: n).planet('jupiter'), // the example says what the mode does
        }, (v) => settings.names = v),
    ]);
  }
}
