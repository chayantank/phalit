import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Every keyboard action of the workspace (research 3.4 plus decision 6). The key map below is plain data so it can
/// be made rebindable later. The preset* acts are in the order of the workspace's Preset enum (Ctrl+1..9).
enum Act {
  palette, newChart, nowChart, openDb, editChart, closeChart, nextChart, prevChart, report, reopenSession,
  stepBack, stepFwd, bigStepBack, bigStepFwd, stepSmaller, stepLarger, cursorNow, play, live, goToDate, rectify,
  presetNatal, presetVargas, presetDasha, presetKp, presetJaimini, presetTransit, presetMatch, presetClassic,
  presetCompare,
  cycleStyle, styleNorth, styleSouth, styleEast,
  ayanamsa, node, houses, dashaYear, profile,
  inspector, present, editLayout, escape,
  settings, zoomIn, zoomOut, zoomReset, help, toggleLanguage, toggleNames, theme, toggleRail,
}

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;

/// Phones and tablets: no shortcut text anywhere.
bool get touchDevice => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// Ctrl on Windows/Linux/Android, Cmd on macOS.
SingleActivator cmd(LogicalKeyboardKey k, {bool shift = false}) =>
    SingleActivator(k, control: !_mac, meta: _mac, shift: shift);

/// Keys without Ctrl/Cmd/Alt act only when no text field has focus.
const plainKeys = {
  Act.stepBack, Act.stepFwd, Act.bigStepBack, Act.bigStepFwd, Act.cursorNow, Act.help, Act.cycleStyle,
  Act.styleNorth, Act.styleSouth, Act.styleEast, Act.inspector, Act.escape, Act.stepSmaller, Act.stepLarger, Act.play,
  Act.live, Act.goToDate, Act.rectify,
};

const _digits = [
  LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5, LogicalKeyboardKey.digit6, LogicalKeyboardKey.digit7, LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9, LogicalKeyboardKey.digit0,
];

Map<Act, List<ShortcutActivator>> defaultKeys() => {
      Act.palette: [cmd(LogicalKeyboardKey.keyK)],
      Act.newChart: [cmd(LogicalKeyboardKey.keyN)],
      Act.nowChart: [cmd(LogicalKeyboardKey.keyT)],
      Act.openDb: [cmd(LogicalKeyboardKey.keyO)],
      Act.editChart: [const SingleActivator(LogicalKeyboardKey.f2), cmd(LogicalKeyboardKey.keyE)],
      Act.closeChart: [cmd(LogicalKeyboardKey.keyW)],
      Act.nextChart: [const SingleActivator(LogicalKeyboardKey.tab, control: true)],
      Act.prevChart: [const SingleActivator(LogicalKeyboardKey.tab, control: true, shift: true)],
      Act.report: [cmd(LogicalKeyboardKey.keyP)],
      Act.reopenSession: [const SingleActivator(LogicalKeyboardKey.f8)],
      Act.stepBack: [const SingleActivator(LogicalKeyboardKey.arrowLeft), const CharacterActivator('[')],
      Act.stepFwd: [const SingleActivator(LogicalKeyboardKey.arrowRight), const CharacterActivator(']')],
      Act.bigStepBack: [const SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true), const CharacterActivator('{')],
      Act.bigStepFwd: [const SingleActivator(LogicalKeyboardKey.arrowRight, shift: true), const CharacterActivator('}')],
      Act.stepSmaller: [const CharacterActivator(','), const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true)],
      Act.stepLarger: [const CharacterActivator('.'), const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true)],
      Act.cursorNow: [const CharacterActivator('t'), const CharacterActivator('T')],
      // spec F6: P play, L live, G go to date; R switches the time bar to moving the birth time
      Act.play: [const CharacterActivator('p'), const CharacterActivator('P')],
      Act.live: [const CharacterActivator('l'), const CharacterActivator('L')],
      Act.goToDate: [const CharacterActivator('g'), const CharacterActivator('G')],
      Act.rectify: [const CharacterActivator('r'), const CharacterActivator('R')],
      for (var i = 0; i < 9; i++) Act.values[Act.presetNatal.index + i]: [cmd(_digits[i])],
      Act.cycleStyle: [const SingleActivator(LogicalKeyboardKey.keyN, alt: true)],
      Act.styleNorth: [const CharacterActivator('n'), const CharacterActivator('N')],
      Act.styleSouth: [const CharacterActivator('s'), const CharacterActivator('S')],
      Act.styleEast: [const CharacterActivator('e'), const CharacterActivator('E')],
      Act.ayanamsa: [cmd(LogicalKeyboardKey.keyA, shift: true)],
      Act.node: [cmd(LogicalKeyboardKey.keyN, shift: true)],
      Act.houses: [cmd(LogicalKeyboardKey.keyH, shift: true)],
      Act.dashaYear: [cmd(LogicalKeyboardKey.keyY, shift: true)],
      Act.profile: [cmd(LogicalKeyboardKey.keyP, shift: true)],
      Act.inspector: [const CharacterActivator('i'), const CharacterActivator('I')],
      Act.present: [const SingleActivator(LogicalKeyboardKey.f11), const SingleActivator(LogicalKeyboardKey.f5)],
      Act.editLayout: [cmd(LogicalKeyboardKey.keyE, shift: true)],
      Act.escape: [const SingleActivator(LogicalKeyboardKey.escape)],
      Act.settings: [cmd(LogicalKeyboardKey.comma)],
      Act.zoomIn: [cmd(LogicalKeyboardKey.equal), cmd(LogicalKeyboardKey.add)],
      Act.zoomOut: [cmd(LogicalKeyboardKey.minus)],
      Act.zoomReset: [cmd(LogicalKeyboardKey.digit0)],
      Act.help: [const CharacterActivator('?')],
      Act.toggleLanguage: [cmd(LogicalKeyboardKey.keyL, shift: true)],
      Act.toggleNames: [cmd(LogicalKeyboardKey.keyS, shift: true)],
      Act.theme: [cmd(LogicalKeyboardKey.keyT, shift: true)],
      Act.toggleRail: [cmd(LogicalKeyboardKey.keyB)],
    };

/// Number keys follow the D-number: 1 2 3 4 7 9 at once, 0 for D10; two digits typed
/// together for the rest ("1 6" D16, "6 0" D60).
const vargaKeys = [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60];

String vargaKeyLabel(int n) => touchDevice ? '' : n == 10 ? '0' : '$n'.split('').join(' ');

/// Alt+letter opens a view: the letters in the order of the workspace's ViewId (Chart, Positions, Dasha, Transit,
/// Facts, Vargas, Strength, Ashtakavarga, KP, Jaimini, Yogas, Match, paNchang).
const viewLetters = 'CPDTFVSAKJYMN';

// Letter key ids are their lowercase code points.
SingleActivator viewKey(int i) => SingleActivator(LogicalKeyboardKey(viewLetters.toLowerCase().codeUnitAt(i)), alt: true);

String viewKeyLabel(int i) => _label(SingleActivator(LogicalKeyboardKey(viewLetters.toLowerCase().codeUnitAt(i)), alt: true));

/// "Ctrl+S" on Windows/Linux, "⌘S" on macOS, nothing on touch devices.
String cmdLabel(String key) => touchDevice ? '' : _mac ? '⌘$key' : 'Ctrl+$key';

/// The first key of an action: "Ctrl+Shift+A" on Windows/Linux, "⇧⌘A" on macOS (Apple's order ⌃⌥⇧⌘), "" on touch.
String keyLabel(Act a) => _label(defaultKeys()[a]!.first);

String _label(ShortcutActivator k) {
  if (touchDevice) return '';
  if (k is CharacterActivator) return k.character.toUpperCase();
  final s = k as SingleActivator;
  final key = switch (s.trigger) {
    LogicalKeyboardKey.equal => '+',
    LogicalKeyboardKey.minus => '-',
    LogicalKeyboardKey.comma => ',',
    LogicalKeyboardKey.arrowLeft => '←',
    LogicalKeyboardKey.arrowRight => '→',
    LogicalKeyboardKey.tab => _mac ? '⇥' : 'Tab',
    LogicalKeyboardKey.escape => 'Esc',
    final t => t.keyLabel,
  };
  if (_mac) return [if (s.control) '⌃', if (s.alt) '⌥', if (s.shift) '⇧', if (s.meta) '⌘', key].join();
  return [if (s.control) 'Ctrl', if (s.meta) 'Win', if (s.alt) 'Alt', if (s.shift) 'Shift', key].join('+');
}

/// A tooltip: the label, then its key when there is one ("Inspector  I").
String keyTip(String label, Act a) => [label, keyLabel(a)].where((s) => s.isNotEmpty).join('  ');

String actLabel(L l, Act a) => switch (a) {
      Act.palette => l.commandPalette,
      Act.newChart => l.newChart,
      Act.nowChart => l.uxBChartForNow,
      Act.openDb => l.chartDatabase,
      Act.editChart => l.editChart,
      Act.closeChart => l.closeChart,
      Act.nextChart => l.nextChart,
      Act.prevChart => l.prevChart,
      Act.report => l.flowReport,
      Act.reopenSession => l.shellReopenSession,
      Act.stepBack => l.stepBack,
      Act.stepFwd => l.stepForward,
      Act.bigStepBack => l.bigStepBack,
      Act.bigStepFwd => l.bigStepForward,
      Act.stepSmaller => l.shellStepSmaller,
      Act.stepLarger => l.shellStepLarger,
      Act.cursorNow => l.cursorNow,
      Act.play => '${l.timePlay} / ${l.timePause}',
      Act.live => l.timeLive,
      Act.goToDate => l.timeGoToDate,
      Act.rectify => l.timeRectify,
      Act.presetNatal => '${l.layout}: ${l.presetNatal}',
      Act.presetVargas => '${l.layout}: ${l.vargas}',
      Act.presetDasha => '${l.layout}: ${l.dasha}',
      Act.presetKp => '${l.layout}: ${l.kp}',
      Act.presetJaimini => '${l.layout}: ${l.jaimini}',
      Act.presetTransit => '${l.layout}: ${l.transit}',
      Act.presetMatch => '${l.layout}: ${l.matchmaking}',
      Act.presetClassic => '${l.layout}: ${l.presetClassic}',
      Act.presetCompare => '${l.layout}: ${l.shellCompare}',
      Act.cycleStyle => l.shellCycleStyle,
      Act.styleNorth => '${l.chartStyle}: ${l.styleNorth}',
      Act.styleSouth => '${l.chartStyle}: ${l.styleSouth}',
      Act.styleEast => '${l.chartStyle}: ${l.styleEast}',
      Act.ayanamsa => '${l.ayanamsa}…',
      Act.node => '${l.node}…',
      Act.houses => '${l.houses}…',
      Act.dashaYear => '${l.dashaYear}…',
      Act.profile => l.changeProfile,
      Act.inspector => l.shellInspector,
      Act.present => l.shellPresent,
      Act.editLayout => l.shellEditLayout,
      Act.escape => l.shellExitMode,
      Act.settings => l.settings,
      Act.zoomIn => l.zoomIn,
      Act.zoomOut => l.zoomOut,
      Act.zoomReset => l.zoomReset,
      Act.help => l.keyboard,
      Act.toggleLanguage => l.toggleLanguage,
      Act.toggleNames => l.toggleNames,
      Act.theme => l.theme,
      Act.toggleRail => l.shellToggleRail,
    };

class ViewIntent extends Intent {
  const ViewIntent(this.view);
  final int view;
}

class VargaIntent extends Intent {
  const VargaIntent(this.digit);
  final int digit;
}

class ActIntent extends Intent {
  const ActIntent(this.act);
  final Act act;
}

bool get _typing => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() != null;

/// Wraps the workspace: maps keys to [onAct], [onView] and [onVarga]. Plain keys are ignored while typing.
class WorkspaceKeys extends StatelessWidget {
  const WorkspaceKeys(
      {super.key, required this.onAct, required this.onView, required this.onVarga, required this.child, this.focusNode});
  final void Function(Act) onAct;
  final void Function(int) onView;
  /// A digit key (0-9) typed in the workspace; see [vargaKeys].
  final void Function(int) onVarga;
  final Widget child;

  /// Focus it to give the keys back to the workspace (after a docked form closes).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => Shortcuts(
        shortcuts: {
          for (final e in defaultKeys().entries) for (final k in e.value) k: ActIntent(e.key),
          for (var i = 0; i < viewLetters.length; i++) viewKey(i): ViewIntent(i),
          for (var d = 0; d < 10; d++) SingleActivator(_digits[(d + 9) % 10]): VargaIntent(d),
        },
        child: Actions(
          actions: {
            ActIntent: _ActAction(onAct, focusNode),
            ViewIntent: CallbackAction<ViewIntent>(onInvoke: (i) => onView(i.view)),
            VargaIntent: _VargaAction(onVarga),
          },
          child: Focus(autofocus: true, focusNode: focusNode, child: child),
        ),
      );
}

class _ActAction extends Action<ActIntent> {
  _ActAction(this.onAct, this.keys);
  final void Function(Act) onAct;
  final FocusNode? keys;

  // Esc in a text field leaves it: the workspace keys work again
  @override
  bool isEnabled(ActIntent intent) => !plainKeys.contains(intent.act) || !_typing || intent.act == Act.escape;

  @override
  Object? invoke(ActIntent intent) {
    if (intent.act == Act.escape && _typing) {
      keys?.requestFocus();
    } else {
      onAct(intent.act);
    }
    return null;
  }
}

class _VargaAction extends Action<VargaIntent> {
  _VargaAction(this.onVarga);
  final void Function(int) onVarga;

  @override
  bool isEnabled(VargaIntent intent) => !_typing;

  @override
  Object? invoke(VargaIntent intent) {
    onVarga(intent.digit);
    return null;
  }
}
