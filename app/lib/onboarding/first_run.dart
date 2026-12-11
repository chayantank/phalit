import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../charts/chart_data.dart' show ChartStyle;
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart';
import '../settings/practice.dart';
import '../settings/profiles.dart';
import '../settings/settings_screen.dart' show DatabaseFileTile, TextSizeChoice;
import '../shell/chart_slot.dart';
import '../entry/form_row.dart';
import '../mobile/mobile_shell.dart' show kpTabOn, kpTabSetting;
import '../ui/ui.dart';

// A sample chart for the style and theme previews (lagna first, then Sun .. Ketu; sidereal longitudes).
const _lons = [64.07, 271.02, 33.2, 117.4, 271.9, 25.05, 308.8, 322.6, 71.27, 251.27];
const _retro = [false, false, false, false, true, true, false, false, true, true];

/// First-run wizard: language, सामान्य or ज्योतिषी, chart style, theme and text size, then (ज्योतिषी only) the
/// default profile and the practice, and (desktop) the database location, one step at a time. Every choice is saved
/// as it is made; Skip keeps the defaults and is सामान्य. Either way it is not shown again. Back / Skip / Next stay
/// pinned at the bottom. The home place is not asked: until one is set (on the home page or in Settings) the app uses
/// the last chart's place.
class FirstRunWizard extends StatefulWidget {
  const FirstRunWizard({super.key, required this.settings, required this.engine});
  final AppSettings settings;
  final Engine engine;

  @override
  State<FirstRunWizard> createState() => _FirstRunWizardState();
}

class _FirstRunWizardState extends State<FirstRunWizard> {
  int _step = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          final l = L.of(context);
          final s = widget.settings;
          final tt = Theme.of(context).textTheme;
          final tok = context.tokens;
          final narrow = MediaQuery.sizeOf(context).width < 600;
          Widget chart(ChartStyle style) => ExcludeSemantics(
              child: IgnorePointer(child: buildChart(context, title: '', lons: _lons, retro: _retro, style: style)));
          final pro = s.modeChoice == AppMode.pro;
          final lang = s.language ?? (Localizations.localeOf(context).languageCode == 'hi' ? 'hi' : 'en');
          // (name, content, fill): a filling step (a carousel) gets the space left and never scrolls
          final steps = <(String, Widget, bool)>[
            (
              l.language,
              // side by side, Hindi first, equal widths
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 2 * 240 + Space.m),
                  child: IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final (i, (code, name)) in [('hi', 'हिन्दी'), ('en', 'English')].indexed) ...[
                        if (i > 0) const SizedBox(width: Space.m),
                        Expanded(
                          child: _Tile(
                            selected: lang == code,
                            label: name,
                            onTap: () {
                              s.language = code;
                              s.chartStyle = ChartStyle.north; // North for English and Hindi
                            },
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(name, style: tt.titleLarge),
                              const SizedBox(height: Space.s),
                              // what the names look like in that language, from the glossary
                              Text(
                                  '${Terms(hindi: code == 'hi').planet('jupiter')} · '
                                  '${Terms(hindi: code == 'hi').sign(1)}',
                                  style: tt.bodyMedium!.copyWith(color: tok.muted)),
                            ]),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
              false,
            ),
            // सामान्य or ज्योतिषी: nothing preselected; Skip (or Next without a choice) is सामान्य
            (
              l.modeWho,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.modeWhoHelp, style: tt.bodyMedium!.copyWith(color: tok.muted)),
                const SizedBox(height: Space.l),
                for (final (m, title, sub) in [
                  (AppMode.basic, l.modeBasicCard, l.modeBasicCardSub),
                  (AppMode.pro, l.modeProCard, l.modeProCardSub),
                ]) ...[
                  _Tile(
                    key: ValueKey('mode_${m.name}'),
                    selected: s.modeChoice == m,
                    label: title,
                    onTap: () => s.mode = m,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: tt.titleLarge),
                      const SizedBox(height: Space.s),
                      Text(sub, style: tt.bodyMedium!.copyWith(color: tok.muted)),
                    ]),
                  ),
                  const SizedBox(height: Space.l),
                ],
              ]),
              false,
            ),
            (
              l.chartStyle,
              _Carousel<ChartStyle>(
                key: const ValueKey('styleCarousel'),
                value: s.chartStyle,
                onChanged: (v) => s.chartStyle = v,
                items: [
                  for (final (st, name) in [
                    (ChartStyle.north, l.styleNorth),
                    (ChartStyle.south, l.styleSouth),
                    (ChartStyle.east, l.styleEast),
                  ])
                    (st, name, chart(st)),
                ],
              ),
              true,
            ),
            // theme, then text size: the wizard itself redraws in the theme and at the size picked (a live preview)
            (
              l.chart11StepLook,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: _Carousel<AppTheme>(
                    key: const ValueKey('themeCarousel'),
                    value: s.theme,
                    onChanged: (v) => s.theme = v,
                    aspect: .8,
                    items: [
                      // following the phone first: the default
                      for (final (th, name) in [
                        (AppTheme.system, l.themeSystem),
                        (AppTheme.light, l.themeLight),
                        (AppTheme.dark, l.themeDark),
                        (AppTheme.contrast, l.themeContrast),
                      ])
                        (th, name, _ThemePreview(theme: th, hindi: lang == 'hi', chart: chart(s.chartStyle))),
                    ],
                  ),
                ),
                const SizedBox(height: Space.m),
                Text(l.chart11TextSize, style: tt.labelLarge),
                const SizedBox(height: Space.s),
                TextSizeChoice(settings: s),
              ]),
              true,
            ),
            // the calculation profile and the practice are the astrologer's
            if (pro) (
              l.defaultProfile,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _choices([
                  for (final p in builtinProfiles)
                    _Tile(
                      selected: s.profileId == p.id,
                      label: profileName(l, p),
                      onTap: () => s.profileId = p.id,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(spacing: Space.m, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Text(profileName(l, p), style: tt.titleMedium),
                          if (p.id == defaultProfileId) StatusTag(l.defaultLabel, tone: Tone.accent),
                        ]),
                        const SizedBox(height: Space.s),
                        Text(profileSummary(l, p), style: tt.bodySmall!.copyWith(color: tok.muted)),
                      ]),
                    ),
                ], width: narrow ? double.infinity : 260),
                const SizedBox(height: Space.l),
                // KP as the phone's third tab (Transit otherwise); a long-press on the tab changes it later
                SwitchListTile(
                  key: const ValueKey('kpDaily'),
                  contentPadding: EdgeInsets.zero,
                  value: kpTabOn(s.db),
                  title: Text(l.chart11KpDaily),
                  subtitle: Text(l.chart11KpDailyHelp),
                  onChanged: (v) => setState(() => s.db.setSetting(kpTabSetting, v ? 'kp' : 'transit')),
                ),
              ]),
              false,
            ),
            // the practice: printed on reports and shown in the app (the rest is in Settings › Your practice)
            if (pro) (
              l.brandYourPractice,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.brandLaterInSettings, style: tt.bodyMedium),
                const SizedBox(height: Space.l),
                // the astrologer's own details: the phone's autofill may offer them; the number on the phone pad
                for (final (i, (label, value, save, hint, kb, fill)) in [
                  (l.brandName, s.practiceName, (String v) => s.practiceName = v, null, TextInputType.name,
                      AutofillHints.name),
                  (l.brandTitle, s.practiceTitle, (String v) => s.practiceTitle = v, l.brandTitleHint,
                      TextInputType.text, null),
                  (l.brandPhone, s.practicePhone, (String v) => s.practicePhone = v, null, TextInputType.phone,
                      AutofillHints.telephoneNumber),
                ].indexed)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: FormRow(
                        label,
                        TextFormField(
                          key: ValueKey('practice $label'),
                          initialValue: value,
                          decoration: InputDecoration(hintText: hint),
                          keyboardType: kb,
                          autofillHints: [?fill],
                          textCapitalization: kb == TextInputType.phone ? TextCapitalization.none : TextCapitalization.words,
                          textInputAction: i < 2 ? TextInputAction.next : TextInputAction.done,
                          onChanged: (v) => save(v.trim()),
                        ),
                      ),
                    ),
                  ),
              ]),
              false,
            ),
            if (!Platform.isAndroid)
              (
                l.flowDatabaseLocation,
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l.flowDatabaseHelp, style: tt.bodyMedium),
                  const SizedBox(height: Space.l),
                  DatabaseFileTile(settings: s),
                ]),
                false,
              ),
          ];
          final last = _step == steps.length - 1;
          final (name, body, fill) = steps[_step];

          // step indicator: number (✓ when passed) and name; each step can be revisited. A phone shows it on the
          // first step only, two to a row; its other steps show "2/6" beside their name.
          Widget stepChip(int i, String name) => Semantics(
                selected: i == _step,
                button: true,
                child: InkWell(
                  onTap: () => setState(() => _step = i),
                  borderRadius: BorderRadius.circular(Radii.control),
                  child: Container(
                    constraints: BoxConstraints(minHeight: tok.touch ? 40 : 0),
                    padding: const EdgeInsets.all(Space.xs),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _step ? tok.accent : i < _step ? tok.selection : tok.panel,
                          border: Border.all(color: i <= _step ? tok.accent : tok.lineStrong),
                        ),
                        child: Text(i < _step ? '✓' : '${i + 1}',
                            style: tt.labelSmall!.copyWith(color: i == _step ? tok.panel : tok.text)),
                      ),
                      const SizedBox(width: Space.s),
                      Flexible(
                        child: Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: i == _step ? tt.labelLarge : tt.bodySmall!.copyWith(color: tok.muted)),
                      ),
                    ]),
                  ),
                ),
              );
          final Widget? indicator = !narrow
              ? Wrap(spacing: Space.l, runSpacing: Space.s, children: [
                  for (final (i, (name, _, _)) in steps.indexed) stepChip(i, name),
                ])
              : null;

          final pad = narrow ? Space.l : Space.xxl;
          final name0 = s.nameIn(context);
          final head = <Widget>[
            if (_step == 0 || !narrow) ...[
              Row(children: [
                if (s.practiceName.isNotEmpty) ...[PracticeLogo(s, size: 40), const SizedBox(width: Space.l)],
                Expanded(
                  child: Text(name0 == '' ? l.flowWelcome : l.brandWelcome(name0), style: tt.titleLarge),
                ),
              ]),
              // the language is not chosen yet: the greeting in the other script too
              if (_step == 0 && name0 == '')
                Text(lang == 'hi' ? 'Welcome to Phalit' : 'फलित में आपका स्वागत है',
                    style: tt.titleSmall!.copyWith(color: tok.muted)),
              const SizedBox(height: Space.s),
              Text(l.flowWelcomeText, style: tt.bodyMedium!.copyWith(color: tok.muted)),
              SizedBox(height: narrow ? Space.l : Space.xxl),
            ],
            if (indicator != null) ...[indicator, const SizedBox(height: Space.xxl)],
            // a phone: "Step 2 of 6 · Chart style" over a progress bar, one line instead of the six chips
            if (narrow) ...[
              Semantics(
                header: true,
                child: Text(l.uxcStep(_step + 1, steps.length, name), style: tt.titleMedium),
              ),
              const SizedBox(height: Space.s),
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: (_step + 1) / steps.length,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: tok.accent,
                  backgroundColor: tok.line,
                ),
              ),
            ] else
              Semantics(header: true, child: Text(name, style: tt.titleMedium)),
            const SizedBox(height: Space.l),
          ];

          // Back / Skip / Next (Start on the last step), always on screen: above the keyboard and the system bar
          final bar = DecoratedBox(
            decoration: BoxDecoration(color: tok.panel, border: Border(top: BorderSide(color: tok.line))),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: pad, vertical: Space.m),
                    child: Row(children: [
                      Visibility.maintain(
                        visible: _step > 0,
                        child: OutlinedButton(
                          onPressed: _step > 0 ? () => setState(() => _step--) : null,
                          child: Text(l.flowBack),
                        ),
                      ),
                      Expanded(
                        child: Center(child: TextButton(onPressed: _finish, child: Text(l.flowSkip))),
                      ),
                      FilledButton(
                        key: const ValueKey('wizardNext'),
                        onPressed: () => last ? _finish() : setState(() => _step++),
                        child: Text(last ? l.flowStart : l.flowNext),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          );

          Widget page(Widget child) =>
              Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 880), child: child));
          return Scaffold(
            backgroundColor: tok.canvas,
            body: Column(children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    // a carousel: the header, then the carousel in the space left (never scrolled); too short for that
                    // (a phone on its side, very large text): it scrolls, the carousel at a fixed height
                    builder: (context, c) => fill && c.maxHeight >= 300 + 200 * MediaQuery.textScalerOf(context).scale(1)
                        ? page(Padding(
                            padding: EdgeInsets.fromLTRB(pad, pad, pad, Space.m),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              ...head,
                              Expanded(child: body),
                            ]),
                          ))
                        // keyed by step: each step opens at its top, not at the last step's scroll offset
                        : page(ListView(key: ValueKey(_step), padding: EdgeInsets.all(pad), children: [
                            ...head,
                            fill ? SizedBox(height: 280 + 160 * MediaQuery.textScalerOf(context).scale(1), child: body) : body,
                          ])),
                  ),
                ),
              ),
              bar,
            ]),
          );
        },
      );

  /// Start or Skip: no mode chosen is सामान्य (an unset mode would read as ज्योतिषी).
  void _finish() {
    final s = widget.settings;
    if (s.modeChoice == null) s.mode = AppMode.basic;
    s.onboarded = true;
  }

  Widget _choices(List<Widget> tiles, {double width = 240}) => Wrap(
        spacing: Space.l,
        runSpacing: Space.l,
        children: [for (final t in tiles) SizedBox(width: width, child: t)],
      );
}

/// One choice at a time, large in the middle: ‹ › at the sides, a swipe, the dots and its name below. The one shown
/// is the one chosen ([onChanged] as it comes into view).
class _Carousel<T> extends StatefulWidget {
  const _Carousel({super.key, required this.items, required this.value, required this.onChanged, this.aspect = 1});
  final List<(T, String, Widget)> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// The preview's width over its height.
  final double aspect;

  @override
  State<_Carousel<T>> createState() => _CarouselState<T>();
}

class _CarouselState<T> extends State<_Carousel<T>> {
  int get _i => widget.items.indexWhere((e) => e.$1 == widget.value).clamp(0, widget.items.length - 1);
  late final _page = PageController(initialPage: _i);

  @override
  void didUpdateWidget(_Carousel<T> old) {
    super.didUpdateWidget(old);
    // chosen elsewhere (the language resets the style): show it
    if (_page.hasClients && _page.page?.round() != _i) _page.jumpToPage(_i);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _go(int i) => _page.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), tt = Theme.of(context).textTheme, tok = context.tokens;
    final i = _i, n = widget.items.length;
    final prev = IconButton(
      key: const ValueKey('carouselPrev'),
      tooltip: l.onb2Previous,
      onPressed: i > 0 ? () => _go(i - 1) : null,
      icon: const Icon(Icons.chevron_left, size: 32),
    );
    final next = IconButton(
      key: const ValueKey('carouselNext'),
      tooltip: l.onb2NextChoice,
      onPressed: i < n - 1 ? () => _go(i + 1) : null,
      icon: const Icon(Icons.chevron_right, size: 32),
    );
    // the preview gets the whole width (about 300 dp on a phone); ‹ › flank its name below
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: PageView(
          controller: _page,
          onPageChanged: (j) => widget.onChanged(widget.items[j].$1),
          children: [
            for (final (v, name, preview) in widget.items)
              Semantics(
                label: name,
                selected: v == widget.value,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.aspect,
                    child: Container(
                      padding: const EdgeInsets.all(Space.s),
                      decoration: BoxDecoration(
                        color: tok.panel,
                        borderRadius: BorderRadius.circular(Radii.panel),
                        border: Border.all(color: v == widget.value ? tok.accent : tok.line, width: 2),
                      ),
                      child: Center(child: preview),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: Space.s),
      Row(children: [
        prev,
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.check_circle, size: 20, color: tok.accent),
              const SizedBox(width: Space.s),
              Flexible(
                  child: Text(widget.items[i].$2, style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
        next,
      ]),
      const SizedBox(height: Space.s),
      ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var j = 0; j < n; j++)
            Container(
              width: j == i ? 20 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: j == i ? tok.accent : tok.lineStrong,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/// The app in miniature in [theme]: a title bar, the sample chart and a line of text.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.theme, required this.hindi, required this.chart});
  final AppTheme theme;
  final bool hindi;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    // the system theme as the device has it now
    final dark = theme == AppTheme.dark ||
        (theme == AppTheme.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    return Theme(
      data: buildTheme(dark ? Brightness.dark : Brightness.light, highContrast: theme == AppTheme.contrast, hindi: hindi),
      child: Builder(builder: (c) {
        final tok = c.tokens, tt = Theme.of(c).textTheme, t = Terms(hindi: hindi);
        return ClipRRect(
          borderRadius: BorderRadius.circular(Radii.control),
          child: ColoredBox(
            color: tok.canvas,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: tok.panel,
                padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                child: Text(hindi ? 'फलित' : 'Phalit', style: tt.titleSmall!.copyWith(color: tok.accent)),
              ),
              Expanded(child: Padding(padding: const EdgeInsets.all(Space.s), child: Center(child: chart))),
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.s),
                child: Text('${t.planet('lagna')} ${t.sign(2)} · ${t.planet('moon')} ${t.sign(1)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodySmall!.copyWith(color: tok.text)),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// A big selectable choice: a framed tile, accent frame and tint when chosen (the frame weight and the radio
/// semantics say it too, not the colour alone).
class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.selected, required this.label, required this.onTap, required this.child});
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.panel),
        child: Container(
          padding: const EdgeInsets.all(Space.l),
          decoration: BoxDecoration(
            color: selected ? t.selection : t.panel,
            borderRadius: BorderRadius.circular(Radii.panel),
            border: Border.all(color: selected ? t.accent : t.line, width: selected ? 2 : 1),
          ),
          child: Stack(children: [
            child,
            if (selected)
              Positioned(right: 0, top: 0, child: Icon(Icons.check_circle, size: 20, color: t.accent)),
          ]),
        ),
      ),
    );
  }
}

/// Type-ahead over the offline atlas for the home place; [onPicked] on a click or Enter.
class HomePlacePicker extends StatefulWidget {
  const HomePlacePicker({super.key, required this.engine, required this.onPicked, this.current});
  final Engine engine;
  final Place? current;
  final ValueChanged<Place> onPicked;

  @override
  State<HomePlacePicker> createState() => _HomePlacePickerState();
}

class _HomePlacePickerState extends State<HomePlacePicker> {
  List<Place> _hits = [];
  late Place? _picked = widget.current;

  void _pick(Place p) {
    setState(() {
      _picked = p;
      _hits = [];
    });
    widget.onPicked(p);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    // in Hindi the atlas's Hindi names, as the new-chart place field shows them
    String label(Place p) => placeLabel(p, hindi: Terms.of(context).hindi);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      TextField(
        autofocus: true,
        decoration: InputDecoration(hintText: l.placeHint, prefixIcon: const Icon(Icons.place_outlined, size: 18)),
        onChanged: (q) => setState(() => _hits = q.trim().length < 2 ? [] : widget.engine.search(q)),
        onSubmitted: (_) => _hits.isEmpty ? null : _pick(_hits.first),
      ),
      for (final p in _hits.take(6))
        ListTile(title: Text(label(p)), onTap: () => _pick(p)),
      if (_picked != null)
        Padding(
          padding: const EdgeInsets.only(top: Space.m),
          child: Text('✓ ${label(_picked!)}', style: tt.bodyMedium),
        ),
    ]);
  }
}

/// ⚙ › Set home place: the picker in a dialog; returns the place, or null.
class HomePlaceDialog extends StatelessWidget {
  const HomePlaceDialog({super.key, required this.engine, this.current});
  final Engine engine;
  final Place? current;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return AlertDialog(
      title: Text(l.pol1HomeTitle),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.pol1HomeHelp, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: Space.m),
          HomePlacePicker(engine: engine, current: current, onPicked: (p) => Navigator.pop(context, p)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
    );
  }
}
