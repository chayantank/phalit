import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../onboarding/first_run.dart'; // daily-flow hook: first-run wizard
import '../l10n/terms.dart';
import '../settings/app_settings.dart';
import '../settings/practice.dart';
import '../theme/theme.dart';
import 'workspace.dart';

class KundliApp extends StatelessWidget {
  const KundliApp({super.key, required this.settings, required this.engine, required this.dbPath, this.wizard = false});
  final AppSettings settings;
  final Engine engine;
  final String dbPath;

  /// Show the first-run wizard until it is finished or skipped (daily-flow hook; tests leave it off).
  final bool wizard;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final t = settings.theme;
          // The theme's type scale depends on the script, so the language is resolved here (null = the device's).
          final lang = settings.language ??
              (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'hi' ? 'hi' : 'en');
          final touch = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
          ThemeData theme(Brightness b, {bool hc = false}) => buildTheme(b,
              highContrast: hc, hindi: lang == 'hi', touch: touch, planetColours: settings.planetColours);
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            // "Phalit — <practice>" (the window and task switcher title where the platform takes it from here)
            onGenerateTitle: (c) => switch (settings.nameIn(c)) { '' => L.of(c).appTitle, final n => L.of(c).brandWindowTitle(n) },
            theme: theme(Brightness.light, hc: t == AppTheme.contrast),
            darkTheme: theme(Brightness.dark),
            highContrastTheme: theme(Brightness.light, hc: true),
            highContrastDarkTheme: theme(Brightness.dark, hc: true),
            themeMode: switch (t) { AppTheme.dark => ThemeMode.dark, AppTheme.system => ThemeMode.system, _ => ThemeMode.light },
            locale: Locale(lang),
            localizationsDelegates: [L.delegate, ...GlobalMaterialLocalizations.delegates],
            supportedLocales: L.supportedLocales,
            // one global zoom on top of the OS text size; the names mode for Terms.of; the system bars of the theme
            // shown under every route (pages, sheets, the first run)
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: systemBarsStyle(Theme.of(context).brightness),
                child: MediaQuery(
                  data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(10) / 10 * settings.zoom)),
                  child: TermsScope(names: settings.names, child: child!),
                ),
              );
            },
            home: wizard && !settings.onboarded
                ? FirstRunWizard(settings: settings, engine: engine)
                : Workspace(
                    // another database file (Settings) starts a fresh workspace on it
                    key: ValueKey(settings.path),
                    db: settings.db,
                    engine: engine,
                    settings: settings,
                    dbPath: dbPath,
                  ),
          );
        },
      );
}
