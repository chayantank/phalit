import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../charts/chart_data.dart' show ChartStyle;
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart';
import '../settings/practice.dart';
import '../settings/profiles.dart';
import '../settings/settings_screen.dart' show DatabaseFileTile;
import '../shell/chart_slot.dart';
import '../entry/form_row.dart';
import '../mobile/mobile_shell.dart' show kpTabOn, kpTabSetting;
import '../ui/ui.dart';

// A sample chart for the style and theme previews (lagna first, then Sun .. Ketu; sidereal longitudes).
const _lons = [64.07, 271.02, 33.2, 117.4, 271.9, 25.05, 308.8, 322.6, 71.27, 251.27];
const _retro = [false, false, false, false, true, true, false, false, true, true];

/// First-run wizard: language, chart style, theme, default profile, home place (the Now chart
/// the app opens on), database location, one step at a time. Every choice is saved as it is made; Skip keeps the
/// defaults. Either way it is not shown again.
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
          Widget chart(ChartStyle style) => buildChart(context, title: '', lons: _lons, retro: _retro, style: style);
          final lang = s.language ?? (Localizations.localeOf(context).languageCode == 'hi' ? 'hi' : 'en');
          final steps = <(String, Widget)>[
            (
              l.language,
              _choices([
                for (final (code, name) in [('en', 'English'), ('hi', 'हिन्दी')])
                  _Tile(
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
                      Text('${Terms(hindi: code == 'hi').planet('jupiter')} · ${Terms(hindi: code == 'hi').sign(1)}',
                          style: tt.bodyMedium!.copyWith(color: context.tokens.muted)),
                    ]),
                  ),
              ]),
            ),
            (
              l.chartStyle,
              _choices([
                for (final (st, name) in [
                  (ChartStyle.north, l.styleNorth),
                  (ChartStyle.south, l.styleSouth),
                  (ChartStyle.east, l.styleEast),
                ])
                  _Tile(
                    selected: s.chartStyle == st,
                    label: name,
                    onTap: () => s.chartStyle = st,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      ExcludeSemantics(child: IgnorePointer(child: chart(st))),
                      const SizedBox(height: Space.m),
                      Text(name, style: tt.titleMedium),
                    ]),
                  ),
              ]),
            ),
            // text size and theme in one step: the wizard itself redraws at the size picked (a live preview)
            (
              l.chart11StepLook,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.chart11TextSize, style: tt.labelLarge),
                const SizedBox(height: Space.m),
                _choices([
                  for (final (z, name) in [(1.0, l.chart11SizeNormal), (1.2, l.chart11SizeLarge), (1.5, l.chart11SizeHuge)])
                    _Tile(
                      selected: (s.zoom - z).abs() < .05,
                      label: name,
                      onTap: () => s.zoom = z,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // each sample at its own size, whatever size is picked now
                        Text(lang == 'hi' ? 'अ आ' : 'Aa',
                            style: tt.titleLarge,
                            textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(1) / s.zoom * z)),
                        const SizedBox(height: Space.s),
                        Text(name, style: tt.titleMedium),
                      ]),
                    ),
                ], width: 160),
                const SizedBox(height: Space.l),
                Container(
                  key: const ValueKey('textPreview'),
                  padding: const EdgeInsets.all(Space.m),
                  decoration: BoxDecoration(
                    color: context.tokens.panel,
                    border: Border.all(color: context.tokens.line),
                    borderRadius: BorderRadius.circular(Radii.panel),
                  ),
                  child: Builder(builder: (context) {
                    final t = Terms.of(context);
                    return Text(
                      '${t.planet('lagna')} ${t.sign(2)} 4°04′ · ${t.planet('sun')} ${t.sign(9)} 1°01′ · '
                      '${t.planet('moon')} ${t.sign(1)} 3°12′',
                      style: tt.bodyLarge,
                    );
                  }),
                ),
                const SizedBox(height: Space.xxl),
                Text(l.theme, style: tt.labelLarge),
                const SizedBox(height: Space.m),
                _choices([
                for (final (th, name) in [
                  (AppTheme.light, l.themeLight),
                  (AppTheme.dark, l.themeDark),
                  (AppTheme.contrast, l.themeContrast),
                  (AppTheme.system, l.themeSystem),
                ])
                  _Tile(
                    selected: s.theme == th,
                    label: name,
                    onTap: () => s.theme = th,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      // the sample chart drawn in that theme
                      Theme(
                        data: buildTheme(th == AppTheme.dark ? Brightness.dark : Brightness.light,
                            highContrast: th == AppTheme.contrast, hindi: lang == 'hi'),
                        child: Builder(
                          builder: (c) => Container(
                            color: c.tokens.panel,
                            padding: const EdgeInsets.all(Space.s),
                            child: ExcludeSemantics(child: IgnorePointer(child: chart(s.chartStyle))),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.m),
                      Text(name, style: tt.titleMedium),
                    ]),
                  ),
                ], width: 190),
              ]),
            ),
            (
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
                      Text(
                        [for (final k in ['ayanamsa', 'node', 'houses', 'year']) optionLabel(l, p.options[k]!)]
                            .join(' · '),
                        style: tt.bodySmall!.copyWith(color: context.tokens.muted),
                      ),
                    ]),
                  ),
              ], width: 260),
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
            ),
            (
              l.frameHomePlace,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.frameHomeHelp, style: tt.bodyMedium),
                const SizedBox(height: Space.l),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 480,
                    child: HomePlacePicker(engine: widget.engine, current: s.homePlace, onPicked: (p) => s.homePlace = p),
                  ),
                ),
              ]),
            ),
            // the practice: printed on reports and shown in the app (the rest is in Settings › Your practice)
            (
              l.brandYourPractice,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.brandLaterInSettings, style: tt.bodyMedium),
                const SizedBox(height: Space.l),
                for (final (label, value, save, hint) in [
                  (l.brandName, s.practiceName, (String v) => s.practiceName = v, null),
                  (l.brandTitle, s.practiceTitle, (String v) => s.practiceTitle = v, l.brandTitleHint),
                  (l.brandPhone, s.practicePhone, (String v) => s.practicePhone = v, null),
                ])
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
                          onChanged: (v) => save(v.trim()),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
            if (!Platform.isAndroid)
              (
                l.flowDatabaseLocation,
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l.flowDatabaseHelp, style: tt.bodyMedium),
                  const SizedBox(height: Space.l),
                  DatabaseFileTile(settings: s),
                ]),
              ),
          ];
          final last = _step == steps.length - 1;
          final tok = context.tokens;

          // step indicator: number (✓ when passed) and name; each step can be revisited
          final indicator = Wrap(spacing: Space.l, runSpacing: Space.s, children: [
            for (final (i, (name, _)) in steps.indexed)
              Semantics(
                selected: i == _step,
                button: true,
                child: InkWell(
                  onTap: () => setState(() => _step = i),
                  borderRadius: BorderRadius.circular(Radii.control),
                  child: Container(
                    constraints: BoxConstraints(minHeight: tok.touch ? tok.control : 0), // 48 dp on touch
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
                      Flexible(child: Text(name, style: i == _step ? tt.labelLarge : tt.bodySmall!.copyWith(color: tok.muted))),
                    ]),
                  ),
                ),
              ),
          ]);

          return Scaffold(
            backgroundColor: tok.canvas,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 880),
                  child: ListView(padding: const EdgeInsets.all(Space.xxl), children: [
                    Row(children: [
                      if (s.practiceName.isNotEmpty) ...[PracticeLogo(s, size: 40), const SizedBox(width: Space.l)],
                      Expanded(
                        child: Text(
                          switch (s.nameIn(context)) { '' => l.flowWelcome, final n => l.brandWelcome(n) },
                          style: tt.titleLarge,
                        ),
                      ),
                    ]),
                    const SizedBox(height: Space.s),
                    Text(l.flowWelcomeText, style: tt.bodyMedium!.copyWith(color: tok.muted)),
                    const SizedBox(height: Space.xxl),
                    indicator,
                    const SizedBox(height: Space.xxl),
                    Semantics(header: true, child: Text(steps[_step].$1, style: tt.titleMedium)),
                    const SizedBox(height: Space.l),
                    steps[_step].$2,
                    const SizedBox(height: Space.xxl),
                    Row(children: [
                      TextButton(onPressed: () => s.onboarded = true, child: Text(l.flowSkip)),
                      const Spacer(),
                      if (_step > 0) OutlinedButton(onPressed: () => setState(() => _step--), child: Text(l.flowBack)),
                      const SizedBox(width: Space.m),
                      FilledButton(
                        onPressed: () => last ? s.onboarded = true : setState(() => _step++),
                        child: Text(last ? l.flowStart : l.flowNext),
                      ),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        },
      );

  Widget _choices(List<Widget> tiles, {double width = 240}) => Wrap(
        spacing: Space.l,
        runSpacing: Space.l,
        children: [for (final t in tiles) SizedBox(width: width, child: t)],
      );
}

/// A big selectable choice: a framed tile, accent frame and tint when chosen (the frame weight and the radio
/// semantics say it too, not the colour alone).
class _Tile extends StatelessWidget {
  const _Tile({required this.selected, required this.label, required this.onTap, required this.child});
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
    String label(Place p) => [p.name, ?p.admin1, ?p.country].join(', ');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      TextField(
        autofocus: true,
        decoration: InputDecoration(hintText: l.placeHint, prefixIcon: const Icon(Icons.place_outlined, size: 18)),
        onChanged: (q) => setState(() => _hits = q.trim().length < 2 ? [] : widget.engine.search(q)),
        onSubmitted: (_) => _hits.isEmpty ? null : _pick(_hits.first),
      ),
      for (final p in _hits.take(6))
        ListTile(dense: true, title: Text(label(p)), subtitle: Text(p.tz), onTap: () => _pick(p)),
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
      title: Text(l.frameHomePlace),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.frameHomeHelp, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: Space.m),
          HomePlacePicker(engine: engine, current: current, onPicked: (p) => Navigator.pop(context, p)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
    );
  }
}
