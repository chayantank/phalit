/// Design tokens and ThemeData. Screens read colours from [Tokens] (`context.tokens`) or the
/// ColorScheme built from it, sizes from [Space] and the TextTheme; never raw colours or font sizes.
library;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

/// The system bars for a theme, edge to edge: transparent with no scrim (the app paints under them: the bottom bar's
/// surface, or the page), icons dark on the light theme and light on the dark one. Without this the 3-button
/// navigation bar kept a light scrim over the dark theme.
SystemUiOverlayStyle systemBarsStyle(Brightness b) {
  final icons = b == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: b, // iOS: the bar's background
    systemStatusBarContrastEnforced: false,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
    systemNavigationBarContrastEnforced: false,
  );
}

/// light (default) | dark | contrast (high contrast, light) | system (follow the OS: light or dark).
enum AppTheme { light, dark, contrast, system }

/// Spacing scale (logical px, before zoom). Pick from these; no other paddings.
abstract final class Space {
  static const xs = 2.0, s = 4.0, m = 8.0, l = 12.0, xl = 16.0, xxl = 24.0;
}

/// Corner radii: controls and chips [control], panels and dialogs [panel]. Everything else is square.
abstract final class Radii {
  static const control = 4.0, panel = 6.0;
}

/// Meaning carried by a colour. Always paired with text or a symbol (A3: never colour alone).
/// good: benefic, good tara, exalted/own/friend, pass; bad: malefic, bad tara, debilitated/enemy, fail;
/// warn: assumptions, unverified, overrides; accent: selection, the lagna, "now"; neutral: everything else.
enum Tone { neutral, good, bad, warn, accent }

/// The app's colour and density tokens. Get them with `context.tokens`.
@immutable
class Tokens extends ThemeExtension<Tokens> {
  const Tokens({
    required this.canvas, required this.panel, required this.sunken, required this.line, required this.lineStrong,
    required this.text, required this.muted, required this.accent, required this.selection, required this.hover,
    required this.good, required this.goodBg, required this.bad, required this.badBg, required this.warn,
    required this.warnBg, required this.transit, required this.now, required this.chartField, required this.planets,
    this.touch = false, this.planetColours = true,
  });

  /// Window background (rails, strips, behind panels).
  final Color canvas;

  /// Panel and table background.
  final Color panel;

  /// Panel headers, table headers, the settings strip.
  final Color sunken;

  /// Hairlines: row separators, panel borders (decorative).
  final Color line;

  /// Lines that carry meaning: chart lines, focus outlines, control borders (>= 3:1 on [panel]).
  final Color lineStrong;

  /// Body text (>= 4.5:1 on panel, sunken, selection) and secondary text.
  final Color text, muted;

  /// Selection, lagna, links, the running period.
  final Color accent;

  /// Selected row / chip background; hovered row background.
  final Color selection, hover;
  final Color good, goodBg, bad, badBg, warn, warnBg;

  /// Second label set on charts (transits), always also italic and prefixed `t`.
  final Color transit;

  /// The running period's row background and the "now" marker; always together with the word "now".
  final Color now;

  /// Chart drawing background.
  final Color chartField;

  /// Per-graha label colours keyed by glossary id ('sun' … 'ketu'); read them through [planet].
  final Map<String, Color> planets;

  /// Touch density (Android, iOS): taller rows and controls.
  final bool touch;

  /// Display setting "planet colours"; off draws every graha in [text].
  final bool planetColours;

  /// A graha's label colour: `context.tokens.planet('jupiter')`. The lagna, unknown ids and the setting off give
  /// [text]. Never the only signal: the abbreviation is always drawn too.
  Color planet(String id) => planetColours ? planets[id] ?? text : text;

  /// Minimum table row height: 24 on desktop, 44 on touch.
  double get row => touch ? 44 : 24;

  /// Minimum control height (buttons, chips, dropdowns): 48 dp touch targets on touch.
  double get control => touch ? 48 : 28;

  /// Height of a panel's title bar.
  double get header => touch ? 44 : 32;

  Color fg(Tone t) => switch (t) {
        Tone.neutral => text, Tone.good => good, Tone.bad => bad, Tone.warn => warn, Tone.accent => accent,
      };

  Color bg(Tone t) => switch (t) {
        Tone.neutral => sunken, Tone.good => goodBg, Tone.bad => badBg, Tone.warn => warnBg, Tone.accent => selection,
      };

  static const light = Tokens(
    canvas: Color(0xFFF1EFEB), panel: Color(0xFFFFFFFF), sunken: Color(0xFFF5F4F1), line: Color(0xFFE2E0DB),
    lineStrong: Color(0xFF8C877F), text: Color(0xFF1C1B19), muted: Color(0xFF5F5B54), accent: Color(0xFF9C4A00),
    selection: Color(0xFFFBEAD6), hover: Color(0xFFF2F0EB), good: Color(0xFF1E6B35), goodBg: Color(0xFFE6F2E8),
    bad: Color(0xFFA8261B), badBg: Color(0xFFFBE9E7), warn: Color(0xFF7A4F00), warnBg: Color(0xFFFDF3DC),
    transit: Color(0xFF1F57A3), now: Color(0xFFFFF4C2), chartField: Color(0xFFFFFFFF),
    planets: {
      'sun': Color(0xFFB43C0A), 'moon': Color(0xFF6D28D9), 'mars': Color(0xFFB91C1C), 'mercury': Color(0xFF13702F),
      'jupiter': Color(0xFF806000), 'venus': Color(0xFFBE185D), 'saturn': Color(0xFF1D4ED8), 'rahu': Color(0xFF44403C),
      'ketu': Color(0xFF7A5230),
    },
  );

  static const dark = Tokens(
    canvas: Color(0xFF141413), panel: Color(0xFF1C1C1B), sunken: Color(0xFF242422), line: Color(0xFF34332F),
    lineStrong: Color(0xFF8A867E), text: Color(0xFFECEAE6), muted: Color(0xFFABA79F), accent: Color(0xFFF2A65A),
    selection: Color(0xFF3D2B17), hover: Color(0xFF292826), good: Color(0xFF7CCB8F), goodBg: Color(0xFF1E3324),
    bad: Color(0xFFFF9A8F), badBg: Color(0xFF3E1E1B), warn: Color(0xFFE9BE5C), warnBg: Color(0xFF3A2F14),
    transit: Color(0xFF8DB6F5), now: Color(0xFF3A3210), chartField: Color(0xFF1C1C1B),
    planets: {
      'sun': Color(0xFFFB923C), 'moon': Color(0xFFC4B5FD), 'mars': Color(0xFFF87171), 'mercury': Color(0xFF4ADE80),
      'jupiter': Color(0xFFE8C547), 'venus': Color(0xFFF472B6), 'saturn': Color(0xFF93C5FD), 'rahu': Color(0xFFD6D3D1),
      'ketu': Color(0xFFD2A77D),
    },
  );

  static const contrastLight = Tokens(
    canvas: Color(0xFFE6E6E6), panel: Color(0xFFFFFFFF), sunken: Color(0xFFF0F0F0), line: Color(0xFF6E6E6E),
    lineStrong: Color(0xFF000000), text: Color(0xFF000000), muted: Color(0xFF1F1F1F), accent: Color(0xFF6A2C00),
    selection: Color(0xFFFFE6B3), hover: Color(0xFFE8E8E8), good: Color(0xFF00501C), goodBg: Color(0xFFDDF2E2),
    bad: Color(0xFF8A0000), badBg: Color(0xFFFDE0DE), warn: Color(0xFF5A3A00), warnBg: Color(0xFFFFF0C2),
    transit: Color(0xFF0A3D8F), now: Color(0xFFFFF0A0), chartField: Color(0xFFFFFFFF),
    planets: {
      'sun': Color(0xFF9A3412), 'moon': Color(0xFF5B21B6), 'mars': Color(0xFF991B1B), 'mercury': Color(0xFF166534),
      'jupiter': Color(0xFF854D0E), 'venus': Color(0xFF9D174D), 'saturn': Color(0xFF1E3A8A), 'rahu': Color(0xFF1C1917),
      'ketu': Color(0xFF5C3A1E),
    },
  );

  static const contrastDark = Tokens(
    canvas: Color(0xFF000000), panel: Color(0xFF000000), sunken: Color(0xFF121212), line: Color(0xFF9E9E9E),
    lineStrong: Color(0xFFFFFFFF), text: Color(0xFFFFFFFF), muted: Color(0xFFE6E6E6), accent: Color(0xFFFFC27A),
    selection: Color(0xFF4A3000), hover: Color(0xFF1F1F1F), good: Color(0xFF9BF0AE), goodBg: Color(0xFF0F2A17),
    bad: Color(0xFFFFB3AB), badBg: Color(0xFF3A0D0A), warn: Color(0xFFFFD978), warnBg: Color(0xFF2E2300),
    transit: Color(0xFFA9CBFF), now: Color(0xFF3A3000), chartField: Color(0xFF000000),
    // high-contrast dark: the dark palette, with Mars lighter for 4.5:1 on this selection
    planets: {
      'sun': Color(0xFFFB923C), 'moon': Color(0xFFC4B5FD), 'mars': Color(0xFFFCA5A5), 'mercury': Color(0xFF4ADE80),
      'jupiter': Color(0xFFE8C547), 'venus': Color(0xFFF472B6), 'saturn': Color(0xFF93C5FD), 'rahu': Color(0xFFD6D3D1),
      'ketu': Color(0xFFD2A77D),
    },
  );

  Tokens _with({required bool touch, required bool planetColours}) => Tokens(
        canvas: canvas, panel: panel, sunken: sunken, line: line, lineStrong: lineStrong, text: text, muted: muted,
        accent: accent, selection: selection, hover: hover, good: good, goodBg: goodBg, bad: bad, badBg: badBg,
        warn: warn, warnBg: warnBg, transit: transit, now: now, chartField: chartField, planets: planets,
        touch: touch, planetColours: planetColours,
      );

  @override
  Tokens copyWith() => this;

  // Themes switch instantly.
  @override
  Tokens lerp(Tokens? other, double t) => t < .5 || other == null ? this : other;
}

extension TokensOf on BuildContext {
  /// The theme's tokens (light tokens under a theme built elsewhere, e.g. a bare test MaterialApp).
  Tokens get tokens => Theme.of(this).extension<Tokens>() ?? Tokens.light;
}

/// Bundled families (pubspec.yaml). Noto Sans first: it has the tabular digits; Devanagari, then the arrows and
/// geometric shapes (Math), then the node glyphs (Symbols) fall back in that order.
const fontFamily = 'NotoSans';
const fontFallback = ['NotoSansDevanagari', 'NotoSansMath', 'NotoSansSymbols'];

/// Numbers in tables: tabular (fixed-width) digits so columns line up. (The theme's text styles already have them.)
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

/// [hindi]: Devanagari needs more size and line height than Latin at the same nominal size, so the
/// whole scale grows and every style gets a fixed line height: mixed Latin/Devanagari/symbol runs then share one
/// line box instead of each font's own (the bundled fallbacks also share Noto Sans's ascent and descent:
/// tool/match_font_metrics.py, so Devanagari and digits sit on one baseline). [touch]: Android/iOS density.
/// [planetColours]: the Display setting.
ThemeData buildTheme(Brightness b,
    {bool highContrast = false, bool hindi = false, bool touch = false, bool planetColours = true}) {
  final dark = b == Brightness.dark;
  final t = (highContrast ? (dark ? Tokens.contrastDark : Tokens.contrastLight) : (dark ? Tokens.dark : Tokens.light))
      ._with(touch: touch, planetColours: planetColours);
  final k = (hindi ? 1.08 : 1.0) * (touch ? 15 / 14 : 1.0);
  final h = hindi ? 1.55 : 1.4;
  TextStyle s(double size, FontWeight w, Color c) => TextStyle(
        // the family is set here too: component themes (buttons, chips) use these styles before ThemeData applies it
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: (size * k).roundToDouble(),
        fontWeight: w,
        color: c,
        height: h,
        leadingDistribution: TextLeadingDistribution.even,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  const regular = FontWeight.w400, semi = FontWeight.w600;
  final text = TextTheme(
    titleLarge: s(18, semi, t.text), // dialog titles
    titleMedium: s(15, semi, t.text), // the chart header (name, birth data)
    titleSmall: s(13, semi, t.text), // panel titles
    bodyLarge: s(14, regular, t.text), // text fields, list tiles
    bodyMedium: s(14, regular, t.text), // default text
    bodySmall: s(13, regular, t.text), // table cells, dense lists
    labelLarge: s(13, semi, t.text), // buttons, tabs
    labelMedium: s(12, semi, t.muted), // table headers, section headers, field labels
    labelSmall: s(11, regular, t.muted), // captions, notes under tables
  );
  final scheme = ColorScheme.fromSeed(seedColor: t.accent, brightness: b).copyWith(
    primary: t.accent,
    onPrimary: t.panel,
    primaryContainer: t.selection,
    onPrimaryContainer: t.text,
    secondaryContainer: t.selection,
    onSecondaryContainer: t.text,
    tertiary: t.transit,
    error: t.bad,
    errorContainer: t.badBg,
    onErrorContainer: t.bad,
    surface: t.panel,
    onSurface: t.text,
    onSurfaceVariant: t.muted,
    surfaceContainerLowest: t.panel,
    surfaceContainerLow: t.panel,
    surfaceContainer: t.sunken,
    surfaceContainerHigh: t.sunken,
    surfaceContainerHighest: t.sunken,
    surfaceTint: Colors.transparent,
    outline: t.lineStrong,
    outlineVariant: t.line,
  );
  final hair = BorderSide(color: t.line);
  final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control));
  // Buttons keep standard density: compact would take 8 px off [Tokens.control] and clip Devanagari.
  final controlSize = WidgetStatePropertyAll(Size(0, t.control));
  final pad = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: touch ? Space.xl : Space.l));
  return ThemeData(
    brightness: b,
    colorScheme: scheme,
    extensions: [t],
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    textTheme: text,
    visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
    materialTapTargetSize: touch ? MaterialTapTargetSize.padded : MaterialTapTargetSize.shrinkWrap,
    scaffoldBackgroundColor: t.panel,
    canvasColor: t.panel,
    dividerColor: t.line,
    hoverColor: t.hover,
    focusColor: t.selection,
    highlightColor: Colors.transparent,
    splashFactory: touch ? InkRipple.splashFactory : NoSplash.splashFactory,
    dividerTheme: DividerThemeData(color: t.line, space: 1, thickness: 1),
    iconTheme: IconThemeData(color: t.muted, size: touch ? 22 : 18),
    appBarTheme: AppBarTheme(
      backgroundColor: t.panel, foregroundColor: t.text, elevation: 0, scrolledUnderElevation: 0,
      titleTextStyle: text.titleMedium, toolbarHeight: touch ? 56 : 44, shape: Border(bottom: hair),
      systemOverlayStyle: systemBarsStyle(b),
    ),
    cardTheme: CardThemeData(
      color: t.panel, elevation: 0, margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel), side: hair),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.panel, elevation: 2, titleTextStyle: text.titleLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.panel), side: hair),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.panel, elevation: 2, textStyle: text.bodyMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control), side: hair),
    ),
    menuTheme: MenuThemeData(style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(t.panel), elevation: const WidgetStatePropertyAll(2),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control), side: hair)),
    )),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: text.labelSmall!.copyWith(color: t.panel),
      decoration: BoxDecoration(color: t.text, borderRadius: BorderRadius.circular(Radii.control)),
    ),
    listTileTheme: ListTileThemeData(
      dense: !touch, minVerticalPadding: Space.xs, horizontalTitleGap: Space.m, minLeadingWidth: 20,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
      selectedColor: t.text, selectedTileColor: t.selection, iconColor: t.muted,
      titleTextStyle: text.bodyMedium, subtitleTextStyle: text.labelSmall, leadingAndTrailingTextStyle: text.labelSmall,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: t.text, unselectedLabelColor: t.muted, labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w400),
      indicatorColor: t.accent, indicatorSize: TabBarIndicatorSize.label, dividerColor: t.line,
      labelPadding: const EdgeInsets.symmetric(horizontal: Space.l), tabAlignment: TabAlignment.start,
      overlayColor: WidgetStatePropertyAll(t.hover),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: ButtonStyle(
      visualDensity: touch ? VisualDensity.standard : VisualDensity.compact, minimumSize: controlSize, textStyle: WidgetStatePropertyAll(text.labelLarge),
      shape: WidgetStatePropertyAll(controlShape), side: WidgetStatePropertyAll(BorderSide(color: t.lineStrong)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.m)),
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.selection : t.panel),
      foregroundColor: WidgetStatePropertyAll(t.text),
    )),
    chipTheme: ChipThemeData(
      showCheckmark: false, backgroundColor: t.panel, selectedColor: t.selection, labelStyle: text.labelLarge,
      side: BorderSide(color: t.lineStrong), shape: controlShape, padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      labelPadding: const EdgeInsets.symmetric(horizontal: Space.s),
    ),
    filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(
      visualDensity: VisualDensity.standard, minimumSize: controlSize, padding: pad, shape: WidgetStatePropertyAll(controlShape),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(
      visualDensity: VisualDensity.standard, minimumSize: controlSize, padding: pad, shape: WidgetStatePropertyAll(controlShape),
      textStyle: WidgetStatePropertyAll(text.labelLarge), foregroundColor: WidgetStatePropertyAll(t.text),
      side: WidgetStatePropertyAll(BorderSide(color: t.lineStrong)),
    )),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(
      visualDensity: VisualDensity.standard, minimumSize: controlSize, shape: WidgetStatePropertyAll(controlShape), textStyle: WidgetStatePropertyAll(text.labelLarge),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.m)),
    )),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(
      visualDensity: VisualDensity.standard, shape: WidgetStatePropertyAll(controlShape), iconSize: WidgetStatePropertyAll(touch ? 22 : 18),
      minimumSize: WidgetStatePropertyAll(Size.square(t.control)), padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      foregroundColor: WidgetStatePropertyAll(t.muted),
    )),
    inputDecorationTheme: InputDecorationTheme(
      isDense: !touch, filled: true, fillColor: t.panel,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.m),
      labelStyle: text.bodyMedium!.copyWith(color: t.muted), hintStyle: text.bodyMedium!.copyWith(color: t.muted),
      helperStyle: text.labelSmall, errorStyle: text.labelSmall!.copyWith(color: t.bad),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.control), borderSide: BorderSide(color: t.lineStrong)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.control), borderSide: BorderSide(color: t.lineStrong)),
    ),
    dataTableTheme: DataTableThemeData(
      headingRowHeight: t.row + 4, dataRowMinHeight: t.row, dataRowMaxHeight: t.row + 8, horizontalMargin: Space.m,
      columnSpacing: Space.xl, headingTextStyle: text.labelMedium, dataTextStyle: text.bodySmall,
      headingRowColor: WidgetStatePropertyAll(t.sunken), dividerThickness: 1,
    ),
    checkboxTheme: CheckboxThemeData(visualDensity: VisualDensity.compact, side: BorderSide(color: t.lineStrong, width: 1.5)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.accent, linearTrackColor: t.line, linearMinHeight: 2),
    scrollbarTheme: const ScrollbarThemeData(thickness: WidgetStatePropertyAll(6), radius: Radius.circular(3)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.sunken, indicatorColor: t.selection, height: 60, elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium!.copyWith(color: t.text)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: t.text,
        contentTextStyle: text.bodyMedium!.copyWith(color: t.panel)),
  );
}
