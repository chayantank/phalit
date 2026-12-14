/// Phone and tablet navigation: home (the start page) → chart (Chart / Dasha / Transit /
/// More on a bottom bar, or a rail in landscape) → a view as its own page. The pages are a nested Navigator built
/// from state, so every page rebuilds with the workspace: a time cursor moved inside a view's own page moves that
/// page too. The phone's Chart tab stacks cards; a tablet's shows D1 and D9 side by side over tabbed tables.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart' show ChartStyle;
import '../clients/client_actions.dart' show ClientAvatar, showClientActions;
import '../settings/app_settings.dart' show AppMode, AppSettings, ProOnly, modeMenuItem;
import '../settings/data_safety.dart' show backupDatabase, restoreDatabase;
import '../settings/settings_screen.dart' show TextSizeChoice;
import '../settings/profiles.dart' show optionLabel, profileById, profileName;
import '../shell/inspector.dart';
import '../data/db.dart' show ChartDb, ChartRecord, placeTextOf;
import '../data/engine.dart' show Place;
import '../entry/birth_entry_dialog.dart' show closeOpenNewChart;
import '../import/import_screen.dart';
import '../l10n/app_localizations.dart';
import '../reports/report_builder.dart';
import '../reports/sharing.dart' show sentDay, showClientDetails;
import '../platform/intake.dart';
import '../shell/chart_header.dart';
import '../shell/chart_database.dart' show ChartDatabase, exportCharts;
import '../shell/hosted.dart';
import '../shell/panels.dart';
import '../shell/shortcuts.dart' show Act;
import '../shell/time_bar.dart' show stepName, stepOrder, timeSteps;
import '../shell/workspace.dart';
import '../views/explain/explain_host.dart' show explainView;
import '../views/time/time_common.dart' show liveCursor;
import '../ui/ui.dart';
import 'home_today.dart';

/// The phone's third bottom tab: Transit, or KP for those who use it daily (first run, ⋮, a long-press on the tab).
const kpTabSetting = 'mobile_third_tab';
bool kpTabOn(ChartDb db) => db.setting(kpTabSetting) == 'kp';

/// The phone chart's bottom-bar tabs; the third is Transit or KP ([kpTabOn]).
enum PhoneTab { chart, explain, dasha, third, more }

/// The bottom bar in [m]: ज्योतिषी कुंडली · समझें · दशा · गोचर/KP · और; सामान्य कुंडली · समझें · और.
List<PhoneTab> phoneTabs(AppMode m) => m == AppMode.pro
    ? const [PhoneTab.chart, PhoneTab.explain, PhoneTab.dasha, PhoneTab.third, PhoneTab.more]
    : const [PhoneTab.chart, PhoneTab.explain, PhoneTab.more];

/// The vargas pinned to the phone's chart pager after D1, D9 and Chalit ("10,7").
const _pinnedSetting = 'mobile_chart_pages';

bool get _touch => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// The mobile shell (one view at a time, this file): a narrow window, or a touch device under 1400 dp wide (phones
/// and tablets; a larger touch screen gets the desktop frame). See [isTablet] for the tablet layout.
bool isPhone(BuildContext context) => _narrow(context) || (_touch && MediaQuery.sizeOf(context).width < 1400);

/// The mobile shell's tablet layout: a touch screen at least 600 dp on its short side. On touch the size
/// counts in text units: a tablet at large text (800 dp at 200 % is 400) gets the phone layout.
bool isTablet(BuildContext context) => isPhone(context) && !_narrow(context);

bool _narrow(BuildContext context) {
  final s = MediaQuery.sizeOf(context) / (_touch ? math.max(1.0, MediaQuery.textScalerOf(context).scale(1)) : 1.0);
  return s.width < phoneWidth || (_touch && s.shortestSide < phoneWidth);
}

/// Large text (above 130 %): the page scrolls as a whole so the chrome never squeezes the view.
bool _bigText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) > 13;

/// Status and navigation bar icons that match the app's theme (not the system's) when drawing edge to edge.
Widget systemBars(BuildContext context, Widget child) {
  final dark = Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return AnnotatedRegion(
    value: SystemUiOverlayStyle(
      statusBarIconBrightness: dark,
      systemNavigationBarIconBrightness: dark,
      statusBarBrightness: dark == Brightness.dark ? Brightness.light : Brightness.dark,
    ),
    child: child,
  );
}

/// Views that move with the time cursor on their own page (besides every view of a derived chart).
final _cursorViews = {ViewId.dasha.index, ViewId.transit.index, ViewId.kp.index, ViewId.panchang.index};

/// Views that are one panel with their own title (the rest get a frame); as in shell/layout.dart.
const _framedViews = {
  ViewId.chart,
  ViewId.positions,
  ViewId.facts,
  ViewId.varga,
  ViewId.running,
  ViewId.transitPositions,
};

class MobileShell extends StatefulWidget {
  const MobileShell({super.key, required this.ws});
  final WorkspaceState ws;

  @override
  State<MobileShell> createState() => MobileShellState();
}

class MobileShellState extends State<MobileShell> {
  final _nav = GlobalKey<NavigatorState>();
  int tab = 0; // the bottom bar's index into [phoneTabs]
  int? view; // a view open as its own page ([readingsView]: the readings)
  bool home = true; // the charts list is on top (open charts stay open)
  OpenChart? _shown;
  bool _inspecting = false; // the Inspector sheet is up
  final _scaffold = GlobalKey<ScaffoldState>();
  final _dasha = GlobalKey<DashaPanelState>(); // the Dasha tab's panel: Back goes up its levels first

  /// The phone's Chart tab, top to bottom; D9 and the other vargas are pages of the chart card.
  static final cards = [ViewId.chart, ViewId.running, ViewId.positions, ViewId.facts];

  // read once (not a database query per build); written through on change
  late bool _kp = kpTabOn(ws.db);
  late List<int> _pinned = [for (final v in (ws.db.setting(_pinnedSetting) ?? '').split(',')) ?int.tryParse(v)];

  void _setPinned(List<int> v) => setState(() {
    _pinned = v;
    ws.db.setSetting(_pinnedSetting, v.join(','));
  });

  /// The third tab between Transit and KP; it stays the selected tab.
  void _swapThird() => setState(() {
    _kp = !_kp;
    ws.db.setSetting(kpTabSetting, _kp ? 'kp' : 'transit');
  });

  AppSettings get _s => ws.widget.settings;
  List<PhoneTab> get _tabs {
    // समझें explains a birth chart: not the Now chart or a horary question's
    final kind = (ws.current?.parent ?? ws.current)?.rec.kind;
    return [for (final t in phoneTabs(_s.mode)) if (t != PhoneTab.explain || (kind != 'now' && kind != 'horary')) t];
  }

  /// The tab shown (the last one, More, after a switch to the mode with fewer).
  PhoneTab get _tab => _tabs[math.min(tab, _tabs.length - 1)];
  void _goTab(PhoneTab t) => setState(() => tab = math.max(0, _tabs.indexOf(t)));

  /// [view] for the readings (phal) page: not a view of its own on the desktop (a tab of Yogas there).
  static const readingsView = -1;

  WorkspaceState get ws => widget.ws;

  /// A view as its own page over the focused chart (palette, More, Alt+letter).
  void openView(int i) {
    if (i >= 0 && !_s.shows(ViewId.values[i])) return; // hidden in सामान्य (palette, Alt+letter)
    if (ws.current != null) {
      setState(() {
        home = false;
        // समझें is a bottom tab here, not a page
        if (i == ViewId.explain.index) {
          view = null;
          tab = _tabs.indexOf(PhoneTab.explain);
        } else {
          view = i;
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _shown = ws.current;
    // every start (cold, after first run) is home; the last chart stays open behind it
    home = true;
    // Android: a shared message opens a new chart filled from it; the launcher shortcuts
    listenIntake((kind, value) async {
      if (!mounted) return;
      if (kind == 'share') {
        // one form: a new share replaces the open one's details instead of stacking another
        if (await closeOpenNewChart() && mounted) ws.newChart(prefill: value);
      } else if (value == 'new') {
        ws.newChart();
      } else if (value == 'horary') {
        _horaryNow();
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MobileShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // a chart opened or switched anywhere (list, palette, switcher, new chart) comes to the front
    if (ws.current != _shown) {
      _shown = ws.current;
      home = _shown == null;
      if (home) view = null;
    }
    // a planet, house or period selected (chart tap, table row, dasha hero): the Inspector as a sheet
    if (ws.inspector && ws.selected != null && !_inspecting && !home) {
      _inspecting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _inspect());
    }
  }

  /// Tablet: a 360 dp sheet from the right; phone: a draggable bottom sheet, half the height to start.
  void _inspect() {
    final c = ws.current;
    if (!mounted || c == null) return _closed();
    if (isTablet(context) && view == null && _scaffold.currentState != null) {
      return _scaffold.currentState!.openEndDrawer();
    }
    // half the height, more where that is short (landscape, large text); the facts scroll if the sheet is dragged lower
    final room = 360 * MediaQuery.textScalerOf(context).scale(1);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: (room / MediaQuery.sizeOf(context).height).clamp(0.5, 0.95),
        minChildSize: 0.25,
        maxChildSize: 0.95,
        // the scroll view only carries the drag to the sheet; the Inspector scrolls its own lists
        // its footer clear of the 3-button navigation bar (useSafeArea keeps only the top clear)
        builder: (ctx, sc) => SafeArea(top: false, child: LayoutBuilder(
          builder: (ctx, box) => SingleChildScrollView(
            controller: sc,
            child: SizedBox(
              height: math.max(box.maxHeight, room),
              child: Inspector(ws.focused(c), basic: _s.basic, onClose: () => Navigator.pop(ctx)),
            ),
          ),
        )),
      ),
    ).whenComplete(_closed);
  }

  void _closed() {
    _inspecting = false;
    if (ws.inspector) ws.update(() => ws.inspector = false);
  }

  /// The screen last built (home, tab, page, chart, route on top): leaving it drops a setting's Undo.
  (bool, int, int?, OpenChart?, bool)? _screen;

  @override
  Widget build(BuildContext context) {
    final c = ws.current;
    final f = c == null || home ? null : ws.focused(c);
    // a page pushed on top counts, not the picker's own sheet closing again
    final screen = (home, tab, view, c, ModalRoute.of(context)?.isCurrent ?? true);
    if (_screen case (final h, final t, final v, final o, final top)
        when (h, t, v, o) != (home, tab, view, c) || (top && !screen.$5)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ws.dropUndo());
    }
    _screen = screen;
    return NavigatorPopHandler(
      onPopWithResult: (_) => _nav.currentState!.maybePop(),
      child: Navigator(
        key: _nav,
        pages: [
          MaterialPage(key: const ValueKey('charts'), child: _charts(context)),
          if (f != null) MaterialPage(key: const ValueKey('chart'), child: _chart(context, f)),
          if (f != null && view != null) MaterialPage(key: ValueKey('view $view'), child: _view(context, f, view!)),
        ],
        onDidRemovePage: (p) => setState(() {
          if (p.key == ValueKey('view $view')) {
            view = null;
            // a Now-chart page opened from home or a client: back there
            if (_back case final b?) {
              _back = null;
              if (b.home) {
                home = true;
              } else if (b.chart case final c? when ws.open.contains(c)) {
                ws.update(() => ws.focus = ws.open.indexOf(c));
              }
            }
          }
          if (p.key == const ValueKey('chart')) {
            home = true;
            view = null;
          }
        }),
      ),
    );
  }

  // ------------------------------------------------------------------ pages

  /// Home, the app's start page, made for anyone: the app name, search and Settings in the bar; today in one line; two
  /// big actions (a new chart, my charts) and three small ones; the charts viewed last. A new user gets a welcome in
  /// place of the big actions and the list. A tablet puts the list beside the rest.
  Widget _charts(BuildContext context) {
    final l = L.of(context);
    final tt = Theme.of(context).textTheme;
    final tok = context.tokens;
    final q = _query.text.trim();
    final count = ws.db.list().length;
    final empty = count == 0;
    final opened = ws.db.list(recent: true);
    // none opened yet: the newest
    final recent = opened.isNotEmpty ? opened : ws.db.list().take(20).toList();
    Widget head(String t, {Widget? action}) => Padding(
      padding: EdgeInsets.fromLTRB(Space.xl, Space.xxl, action == null ? Space.xl : Space.s, Space.s),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(t, style: tt.titleMedium)),
          ),
          ?action,
        ],
      ),
    );
    // side by side where both fit (a phone at normal text), else one under the other, each icon beside its words
    Widget pair(BuildContext context, BoxConstraints box, List<Widget> Function(bool row) cards) {
      final side = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 300;
      final two = cards(!side);
      return side
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Expanded(child: two[0]), const SizedBox(width: Space.l), Expanded(child: two[1])],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [two[0], const SizedBox(height: Space.l), two[1]],
          );
    }
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, 0),
      child: LayoutBuilder(
        builder: (context, box) => pair(context, box, (row) => [
          HomeCard(
            row: row,
            key: const ValueKey('homeNewChart'),
            filled: true,
            icon: Icons.add,
            title: l.hsNewTitle,
            subtitle: l.hsNewSub,
            onTap: ws.newChart,
          ),
          HomeCard(
            row: row,
            key: const ValueKey('homeMyCharts'),
            icon: Icons.folder_open_outlined,
            title: l.hsMineTitle,
            subtitle: l.hsMineSub,
            badge: '$count',
            onTap: ws.openDatabase,
          ),
        ]),
      ),
    );
    // three at most: everything else is inside a chart (its tabs and More), the ⋮ menu or Settings
    final small = [
      ('match', Icons.favorite_border, l.hsMatch, _matchHome),
      ('panchang', Icons.calendar_month_outlined, l.hsPanchang, () => _nowView(ViewId.panchang)),
      if (_s.shows(ProOnly.horary)) ('horary', Icons.help_outline, l.hsAsk, _horaryNow),
    ];
    final shortcuts = Padding(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.xl, 0),
      child: LayoutBuilder(
        builder: (context, box) {
          // three across where their words fit; at large text one under the other
          final across = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 300;
          final items = [
            for (final (k, icon, label, onTap) in small)
              HomeShortcut(key: ValueKey('tile_$k'), icon: icon, label: label, onTap: onTap, row: !across),
          ];
          return across
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, x) in items.indexed) ...[
                        if (i > 0) const SizedBox(width: Space.m),
                        Expanded(child: x),
                      ],
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, x) in items.indexed) ...[if (i > 0) const SizedBox(height: Space.m), x],
                  ],
                );
        },
      ),
    );
    // a new user: one thing to do, said warmly; a backup to bring back for someone moving phones
    final welcome = Padding(
      key: const ValueKey('homeWelcome'),
      padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xxl, Space.xxl, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  'फ',
                  style: tt.headlineMedium!.copyWith(color: Theme.of(context).colorScheme.onPrimary),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          Text(l.hsWelcomeTitle, textAlign: TextAlign.center, style: tt.headlineSmall),
          const SizedBox(height: Space.m),
          Text(l.hsWelcomeBody, textAlign: TextAlign.center, style: tt.bodyMedium!.copyWith(color: tok.muted)),
          const SizedBox(height: Space.xxl),
          FilledButton.icon(
            key: const ValueKey('homeNewChart'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(HomeCard.radius)),
            ),
            onPressed: ws.newChart,
            icon: const Icon(Icons.add),
            label: Text(l.hsFirst, style: tt.titleMedium!.copyWith(color: Theme.of(context).colorScheme.onPrimary)),
          ),
          const SizedBox(height: Space.s),
          Center(
            child: TextButton(key: const ValueKey('homeRestore'), onPressed: _restore, child: Text(l.home2Restore)),
          ),
        ],
      ),
    );
    // no city chosen yet: no panchang for a guessed one, the city asked for instead
    final homePlace = ws.widget.settings.homePlace;
    final top = [
      if (homePlace == null)
        TodayPrompt(onPick: ws.pickHome)
      else
        TodayStrip(
          place: homePlace,
          profile: profileById(ws.widget.settings.profileId),
          onTap: () => _nowView(ViewId.panchang),
        ),
      if (empty) welcome else actions,
      if (empty) const SizedBox(height: Space.xl),
      shortcuts,
    ];
    final tablet = isTablet(context) && MediaQuery.sizeOf(context).width >= 720;
    final shown = _searching ? searchClients(ws.db, q) : recent.take(tablet ? 20 : 3).toList();
    final rows = <Widget>[
      // no match: not a dead end, the name typed starts a new chart
      if (_searching && shown.isEmpty && q.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.noMatches, style: tt.bodyMedium),
              const SizedBox(height: Space.l),
              FilledButton.tonalIcon(
                key: const ValueKey('searchNewChart'),
                // the name typed fills the form
                onPressed: () {
                  _closeSearch();
                  ws.newChart(name: RegExp(r'\d').hasMatch(q) ? null : q); // not a phone number as the name
                },
                icon: const Icon(Icons.add),
                label: Text(l.newChart),
              ),
            ],
          ),
        ),
      if (_searching && q.isNotEmpty && shown.isNotEmpty) head(l.homeResults),
      if (!_searching && shown.isNotEmpty)
        head(
          l.hsRecent,
          action: TextButton(key: const ValueKey('homeSeeAll'), onPressed: ws.openDatabase, child: Text(l.home2SeeAll)),
        ),
    ];
    // the last row clear of the 3-button navigation bar
    final bottom = EdgeInsets.only(bottom: Space.xxl + MediaQuery.paddingOf(context).bottom);
    Widget list(List<Widget> before) => ListView.builder(
      padding: bottom,
      itemCount: before.length + shown.length,
      itemBuilder: (_, i) => i < before.length ? before[i] : _client(shown[i - before.length], removable: !_searching),
    );
    final search = TextField(
      key: const ValueKey('homeSearch'),
      controller: _query,
      autofocus: true,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: l.hsSearchHint,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
      ),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => FocusScope.of(context).unfocus(),
    );
    return PopScope(
      // Back closes the search first
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _closeSearch(),
      child: Scaffold(
        appBar: _searching
            ? AppBar(
                leading: BackButton(onPressed: _closeSearch),
                title: search,
                actions: [
                  if (q.isNotEmpty)
                    IconButton(
                      tooltip: l.cancel,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_query.clear),
                    ),
                ],
              )
            : AppBar(
                // the app's name, not the practice's (that is in Settings › Your practice and on the reports)
                title: Text(l.appTitle, style: tt.titleLarge!.copyWith(color: tok.accent, fontWeight: FontWeight.w700)),
                actions: [
                  IconButton(
                    key: const ValueKey('homeSearchButton'),
                    tooltip: l.hsSearch,
                    onPressed: () => setState(() => _searching = true),
                    icon: const Icon(Icons.search),
                  ),
                  IconButton(
                    key: const ValueKey('homeSettings'),
                    tooltip: l.settings,
                    onPressed: ws.openSettings,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                  // the less used, off the page: the Now chart, the city, the display, import and backups
                  _menu([
                    (l.hsNowChart, _nowChart),
                    (homePlace == null ? l.pol1PickCity : l.pol1ChangeCity, ws.pickHome),
                    ('${l.pol1Display}…', () => _displaySheet(l)),
                    modeMenuItem(context, _s),
                    null,
                    if (_s.shows(ProOnly.clients))
                      (l.hsImport, () => openImport(ws.context, ws.db, ws.engine, ws.widget.settings.profileId)),
                    (l.hsBackup, () => backupDatabase(ws.context, ws.db)),
                    (l.dataRestore, _restore),
                  ]),
                ],
              ),
        // landscape: clear of the side navigation bar
        body: SafeArea(
          top: false,
          bottom: false,
          child: _searching
              ? list(rows)
              : tablet
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 420, child: ListView(padding: bottom, children: top)),
                    VerticalDivider(width: 1, color: tok.line),
                    Expanded(child: list(rows)),
                  ],
                )
              : list([...top, ...rows]),
        ),
      ),
    );
  }

  /// ज्योतिषी mode: the professional extras on home; for now the running dasha on each row.
  bool get pro => _s.shows(ProOnly.homeDasha);

  /// A chart on home: name, birth date and place; tap opens it, long-press offers the rest.
  Widget _client(ChartRecord r, {required bool removable}) {
    final l = L.of(context), tt = Theme.of(context).textTheme, tok = context.tokens;
    final tag = pro ? dashaTag(context, ws.engine, r) : null;
    final name = chartName(l, r);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
      leading: ClientAvatar(r.name), // the same initials as the client sheet and page
      title: Text(name, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${dmy(naive(r.birthLocal))} · ${placeTextOf(Terms.of(context), r)}',
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall!.copyWith(color: tok.muted),
          ),
          if (tag != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: DecoratedBox(
                decoration: BoxDecoration(color: tok.sunken, borderRadius: BorderRadius.circular(Radii.control)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
                  child: Text(tag, style: tt.labelMedium),
                ),
              ),
            ),
        ],
      ),
      // ज्योतिषी: a shortcut straight to समझें (सामान्य opens there anyway)
      trailing: pro && r.kind != 'now' && r.kind != 'horary'
          ? IconButton(
              key: ValueKey('homeExplain_${r.id}'),
              tooltip: l.undTab,
              icon: Icon(Icons.auto_stories_outlined, color: tok.accent),
              onPressed: () => _openClient(r, explain: true),
            )
          : Icon(Icons.chevron_right, color: tok.muted),
      onTap: () => _openClient(r),
      onLongPress: () => _clientActions(r, removable: removable),
    );
  }

  void _openClient(ChartRecord r, {bool explain = false}) {
    if (_searching) _closeSearch(); // Back from the chart comes to home, not to the search with its keyboard
    ws.openChart(r);
    setState(() {
      home = false;
      tab = _s.basic || explain ? math.max(0, _tabs.indexOf(PhoneTab.explain)) : 0; // सामान्य opens a kundli on समझें
    });
  }

  /// The one hook for a client's long-press on home: the shared client sheet (call, WhatsApp, report, client page,
  /// edit, pin, trash), with "off the recent list" for a recent client.
  void _clientActions(ChartRecord r, {required bool removable}) => showClientActions(
    context,
    r,
    db: ws.db,
    engine: ws.engine,
    settings: ws.widget.settings,
    onOpen: _openClient,
    onChanged: () {
      if (mounted) setState(() {});
    },
    extra: [if (removable) (Icons.remove_circle_outline, L.of(context).home2Remove, () => _forget(r))],
  );

  /// Off the recent list (and closed if open); the chart itself stays saved.
  void _forget(ChartRecord r) {
    ws.db.db.execute('UPDATE charts SET opened = NULL WHERE id = ?', [r.id]);
    final i = ws.open.indexWhere((o) => o.rec.id == r.id);
    if (i >= 0) {
      ws.update(() => ws.focus = i);
      ws.closeChart();
    }
    _shown = ws.current; // closing falls back to the Now chart: stay home
    setState(() {});
  }

  Future<void> _restore() async {
    if (await restoreDatabase(ws.context, ws.db)) ws.widget.settings.reloaded();
  }

  /// The client search in the app bar.
  bool _searching = false;
  void _closeSearch() => setState(() {
    _searching = false;
    _query.clear();
  });

  /// Where a Now chart is cast: the home place; with none chosen yet, a horary over a client's chart takes the
  /// client's place, anything else asks for the city now (null: not chosen).
  Future<Place?> _nowPlace({bool clientOk = false}) async {
    if (ws.widget.settings.homePlace case final p?) return p;
    final c = home ? null : ws.current?.parent ?? ws.current;
    if (clientOk && c != null && c.rec.kind == 'natal') return WorkspaceState.placeOf(c.rec);
    await ws.pickHome();
    return ws.widget.settings.homePlace;
  }

  /// The Now chart at the home place, from home.
  Future<void> _nowChart() async {
    final p = await _nowPlace();
    if (p == null || !mounted) return;
    ws.openNow(at: p);
    setState(() {
      home = false;
      tab = 0;
    });
  }

  String _born(ChartRecord r) => '${dateTime(naive(r.birthLocal))} · ${placeTextOf(Terms.of(context), r)}';

  /// Home search: the charts whose name or phone has this.
  final _query = TextEditingController();

  /// Where Back from a Now-chart page opened by [_nowView] goes: home, or the client's chart it was opened over.
  ({bool home, OpenChart? chart})? _back;

  /// A view of the Now chart at the home place (horary, panchang) as its own page; Back returns to where it was
  /// opened (home or the client's chart), not to the Now chart.
  Future<void> _nowView(ViewId v) async {
    final p = await _nowPlace(clientOk: v == ViewId.kp);
    if (p == null || !mounted) return;
    _back = (home: home, chart: home ? null : ws.current);
    ws.openNow(at: p);
    setState(() {
      home = false;
      view = v.index;
    });
  }

  /// A numbered (1-249) KP horary without a client: the Now chart's KP page, on its question tab (logged as
  /// standalone questions).
  /// सामान्य has no KP: the launcher shortcut opens home and says where it is.
  void _horaryNow() {
    if (_s.shows(ProOnly.horary)) {
      _nowView(ViewId.kp);
      return;
    }
    setState(() {
      home = true;
      view = null;
    });
    final l = L.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.rfKpInPro(l.modePro))));
  }

  /// Matching from home: pick the first person from the database, then their matching page (partner picker there).
  Future<void> _matchHome() async {
    final c = await Navigator.of(ws.context).push<ChartRecord>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ChartDatabase(
          db: ws.db,
          engine: ws.engine,
          profileId: ws.widget.settings.profileId,
          title: L.of(context).v111MatchPickFirst,
        ),
      ),
    );
    if (c == null || !mounted) return;
    ws.openChart(c);
    _back = (home: true, chart: null); // Back from the match goes home, where it was started
    setState(() {
      home = false;
      view = ViewId.match.index;
    });
  }

  void _focus(int i) {
    ws.update(() => ws.focus = i);
    setState(() => home = false);
  }

  /// The focused chart: settings line, then the tab's content; the time cursor where results follow it. In
  /// landscape the tabs move to a rail on the left and the chart sits beside its tables, sized to the height.
  Widget _chart(BuildContext context, Focused f) {
    final l = L.of(context);
    final derived = f.chart.parent != null;
    final land = MediaQuery.orientationOf(context) == Orientation.landscape;
    final tablet = isTablet(context);
    final kp = _kp;
    final tabs = _tabs, cur = _tab;
    final body = switch (cur) {
      PhoneTab.chart when tablet => _tabletChart(context, f),
      PhoneTab.chart when land => LayoutBuilder(
        builder: (context, c) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // wide enough for degrees (the portrait label rules), scrolling down where the height is shorter
            SizedBox(
              width: math.min(c.maxWidth / 2, math.max(c.maxHeight, 340)),
              child: SingleChildScrollView(child: _s.shows(ProOnly.vargaPages) ? _swipe(f, ChartPanel(f)) : _d1(f)),
            ),
            Expanded(
              child: ListView(
                children: [
                  _header(f),
                  for (final (i, v) in cards.indexed)
                    if (v != ViewId.chart && _s.shows(v)) _card(l, f, i),
                ],
              ),
            ),
          ],
        ),
      ),
      // the planet strip stays pinned under the app bar once the chart scrolls away
      PhoneTab.chart => CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(f)),
          for (var i = 0; i < cards.length; i++)
            if (_s.shows(cards[i])) ...[
              SliverToBoxAdapter(child: _card(l, f, i)),
              if (cards[i] == ViewId.chart)
                SliverPersistentHeader(pinned: true, delegate: _Pinned(PlanetStrip.extent(context), PlanetStrip(f, plain: _s.basic))),
            ],
          const SliverPadding(padding: EdgeInsets.only(bottom: Space.m)),
        ],
      ),
      // the running MD / AD / PD first; every dasha system is under More
      PhoneTab.dasha => _DashaTab(f, panel: _dasha, page: _bigText(context) || (land && !tablet)),
      PhoneTab.third when kp => views(l, ws.db)[ViewId.kp.index].$2(f),
      PhoneTab.third => transitView(f),
      PhoneTab.explain => explainView(f, pro: !_s.basic, open: (v) => openView(v.index)),
      PhoneTab.more => _more(l),
    };
    final style = f.chart.style;
    final dests = [
      for (final t in tabs)
        switch (t) {
          PhoneTab.chart => (Icons.grid_view, l.chart),
          PhoneTab.explain => (Icons.auto_stories_outlined, l.undTab),
          PhoneTab.dasha => (Icons.timeline, l.dasha),
          PhoneTab.third => kp ? (Icons.account_tree_outlined, l.kp) : (Icons.public, l.transit),
          PhoneTab.more => (Icons.more_horiz, l.more),
        },
    ];
    final third = tabs.indexOf(PhoneTab.third); // -1 in सामान्य
    final framed = _framed(
      l,
      f,
      body,
      cur == PhoneTab.dasha || cur == PhoneTab.third || (derived && cur == PhoneTab.chart),
      // the settings line where it acts on what is shown: the chart (beside it in landscape) and transits; the Dasha
      // tab gives its height to the hero and periods (its year option is in More › Dasha), More has nothing to set.
      // A tablet has it in the app bar.
      strip: !tablet && cur == PhoneTab.third && !kp,
      tall: !tablet && land && cur == PhoneTab.third,
      list: cur == PhoneTab.dasha || cur == PhoneTab.more || cur == PhoneTab.explain || (cur == PhoneTab.chart && (tablet || !land)),
    );
    // Back on a phone: up the dasha levels first, then to the Chart tab, then home; from the tab a kundli opened on
    // (सामान्य: समझें) straight home
    return PopScope(
      canPop: cur == PhoneTab.chart || (_s.basic && cur == PhoneTab.explain),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || (cur == PhoneTab.dasha && (_dasha.currentState?.up() ?? false))) return;
        setState(() => tab = 0);
      },
      child: Scaffold(
        key: _scaffold,
        endDrawer: tablet
            ? Drawer(
                width: 360,
                child: SafeArea(child: Inspector(f, basic: _s.basic, onClose: () => _scaffold.currentState?.closeEndDrawer())),
              )
            : null,
        onEndDrawerChanged: (open) => open ? null : _closed(),
        appBar: AppBar(
          title: tablet
              ? Row(
                  children: [
                    Flexible(child: _switcher(l, f)),
                    const SizedBox(width: Space.l),
                    if (_s.shows(ProOnly.calculation))
                      Expanded(flex: 3, child: _MoreRight(ws.settingsChips(f, phone: true), bg: context.tokens.panel)),
                  ],
                )
              : _switcher(l, f),
          actions: [
            // the report is the deliverable for every client: one tap from the chart, labelled (an icon at large text)
            if (_bigText(context))
              IconButton(
                key: const ValueKey('reportAction'),
                tooltip: l.flowReport,
                onPressed: () => _report(f),
                icon: const Icon(Icons.picture_as_pdf_outlined),
              )
            else
              TextButton.icon(
                key: const ValueKey('reportAction'),
                onPressed: () => _report(f),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(l.flowReport),
              ),
            // only what is nowhere else on the page: the report is in the app bar, Transit and the profile on the
            // header's chips, the client's details and Settings in More
            _menu([
              (l.editChart, ws.editChart),
              if (f.natal.rec.kind == 'natal') ...[
                if (ws.db.reportsFor(f.natal.rec.id).firstOrNull case final r?)
                  (l.sendResendOn(sentDay(r)), () => _report(f, resend: true)),
                (l.export, () => exportCharts(ws.context, [f.natal.rec], ws.db)),
              ],
              null,
              (
                '${l.chartStyle}: ${_styleName(l, style)}',
                () => ws.update(() => f.chart.style = ChartStyle.values[(style.index + 1) % ChartStyle.values.length]),
              ),
              if (_s.shows(ProOnly.kpTab)) (l.chart11ThirdTab(kp ? l.kp : l.transit), _swapThird),
              ('${l.pol1Display}…', () => _displaySheet(l)),
              modeMenuItem(context, _s),
              null,
              (l.closeChart, ws.closeChart),
            ]),
          ],
        ),
        body: land
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      selectedIndex: tabs.indexOf(cur),
                      onDestinationSelected: (i) => setState(() => tab = i),
                      // at large text four labelled destinations would not fit the height: icons, labels as tooltips
                      // five destinations: on a short landscape phone (412 dp) the labels would not fit either
                      labelType: _bigText(context) || MediaQuery.sizeOf(context).height < 480
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      destinations: [
                        for (final (k, (i, t)) in dests.indexed)
                          NavigationRailDestination(
                            icon: k == third
                                ? GestureDetector(
                                    onLongPress: _swapThird,
                                    child: Icon(i, semanticLabel: t),
                                  )
                                : Tooltip(message: t, child: Icon(i)),
                            label: Text(t),
                          ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: SafeArea(left: false, child: framed)),
                ],
              )
            : framed,
        bottomNavigationBar: land
            ? null
            : NavigationBar(
                height: _bigText(context) ? null : 64, // not 80: the Dasha tab keeps room for its periods
                selectedIndex: tabs.indexOf(cur),
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: [
                  for (final (k, (i, t)) in dests.indexed)
                    if (k == third) // a long-press picks Transit or KP (its tooltip would take the long-press)
                      GestureDetector(
                        key: const ValueKey('thirdTab'),
                        onLongPress: _swapThird,
                        child: Semantics(
                          onLongPressHint: l.chart11ThirdTab(kp ? l.transit : l.kp),
                          child: NavigationDestination(icon: Icon(i), label: t, tooltip: ''),
                        ),
                      )
                    else
                      NavigationDestination(icon: Icon(i), label: t),
                ],
              ),
      ),
    );
  }

  /// The phone chart page's one compact header: when, where, lagna, Moon, dasha, the settings and Transit chips.
  Widget _header(Focused f) {
    final natal = f.chart.parent ?? f.chart;
    return ChartHeader(
      f,
      onSettings: _s.shows(ProOnly.calculation) ? () => _settingsSheet(L.of(context), f) : null,
      onNatal: () => _focus(ws.open.indexOf(natal)),
      onTransit: _s.shows(ProOnly.transitChart) ? ws.openTransit : null,
      plain: _s.basic,
    );
  }

  /// The chart page's summary (tablet): when and where (a Now or transit chart: its moment), lagna, Moon sign and
  /// nakshatra, the running dasha. Parts wrap whole, never mid-date.
  Widget _summary(BuildContext context, Focused f) {
    final l = L.of(context);
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final v = f.view;
    final moon = v?.planets.where((p) => p.name == 'moon').firstOrNull;
    final natal = f.chart.parent ?? f.chart;
    final pills = natal.rec.kind == 'now' || !_s.shows(ProOnly.transitChart) ? null : _pills(l, natal, f.chart.parent != null);
    final parts = [
      if (f.chart.parent != null)
        '${l.followsCursor} ${zoned(atHome(f.cursor))}'
      else if (pills == null)
        '${f.rec.kind == 'now' ? '${l.now} ' : ''}${birthText(f.rec, weekday: t)}',
      placeTextOf(t, f.rec),
      if (v != null) '${t.planet('lagna')} ${_s.basic ? t.sign(v.asc.sign) : signDms(t, v.asc.lon, seconds: false)}',
      if (moon != null) '${t.planet('moon')} ${t.sign(moon.sign)} (${t.nakshatra(moon.nakshatra)} ${moon.pada})',
    ];
    return Container(
      key: const ValueKey('summary'),
      color: context.tokens.panel,
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
      child: Wrap(
        spacing: Space.l,
        runSpacing: Space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?pills,
          for (final p in parts) Text(p, style: tt.bodySmall),
          RunningDashaLine(f.natal),
        ],
      ),
    );
  }

  /// The native ⇄ transit pills: the birth moment, a swap, the transit chart at the time cursor.
  Widget _pills(L l, OpenChart natal, bool transit) {
    void toNatal() => _focus(ws.open.indexOf(natal));
    return Row(
      key: const ValueKey('pills'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ChoiceChip(
            label: FittedBox(fit: BoxFit.scaleDown, child: Text(dateTime(naive(natal.rec.birthLocal)))),
            selected: !transit,
            showCheckmark: false,
            onSelected: (_) => toNatal(),
          ),
        ),
        IconButton(
          tooltip: l.mobileSwapCharts,
          onPressed: transit ? toNatal : ws.openTransit,
          icon: const Icon(Icons.swap_horiz),
        ),
        ChoiceChip(
          // large text: the globe alone, so the birth moment keeps its room
          label: _bigText(context) ? const Icon(Icons.public, size: 18) : Text(l.transit),
          avatar: _bigText(context) ? null : const Icon(Icons.public, size: 16),
          tooltip: l.transit,
          selected: transit,
          showCheckmark: false,
          onSelected: (_) => ws.openTransit(),
        ),
      ],
    );
  }

  /// Card [i] of the Chart tab. No ▾ to swap a card for another view on a phone: every view is one tap away in More.
  Widget _card(L l, Focused f, int i) => Padding(
    padding: const EdgeInsets.only(top: Space.s),
    child: switch (cards[i]) {
      ViewId.chart => _s.shows(ProOnly.vargaPages) ? ChartPager(f, pinned: _pinned, onPin: _setPinned) : _d1(f),
      ViewId.running => _runningCard(l, f),
      final v => _framedPane(l, v, f, height: 520),
    },
  );

  /// सामान्य: the birth chart alone.
  Widget _d1(Focused f) => ChartPager(f, d1Only: true);

  /// The Chart tab's dasha card: the running maha, antar and pratyantar in full names, no period list scrolling
  /// inside the page; "All periods" opens the Dasha tab. Each line wraps whole at large text.
  Widget _runningCard(L l, Focused f) {
    final d = f.natal.view?.dasha ?? const [];
    if (d.isEmpty) return DashaPanel(f); // its error or out-of-cycle state
    final t = Terms.of(context);
    final tt = Theme.of(context).textTheme;
    final tok = context.tokens;
    const levels = ['maha', 'antar', 'pratyantar'];
    final styles = [tt.titleMedium!, tt.titleSmall!, tt.bodyMedium!];
    return PanelFrame(
      key: const ValueKey('runningCard'),
      title: t.dasha('vimshottari'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, p) in d.take(3).indexed)
              InkWell(
                onTap: f.onSelect == null
                    ? null
                    : () => f.onSelect!((planet: null, house: null, dasha: i, varga: null)),
                child: Container(
                  constraints: BoxConstraints(minHeight: tok.control),
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: Space.s,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        t.planet(p.lord),
                        style: styles[i].copyWith(color: planetColor(context, p.lord), fontWeight: FontWeight.w600),
                      ),
                      Text(t.dashaLevel(levels[i]), style: tt.labelSmall),
                      Text(
                        l.shellUntil(dmy(atChart(f.engine, f.natal.rec, p.endJd).local)),
                        style: tt.bodySmall!.copyWith(color: tok.muted),
                      ),
                    ],
                  ),
                ),
              ),
            if (_s.shows(ViewId.dasha))
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => _goTab(PhoneTab.dasha), child: Text('${l.uxDAllPeriods} ›')),
              ),
          ],
        ),
      ),
    );
  }

  /// A view as one panel: its own, or framed with its title; a view that is not a panel gets [height] in a list.
  Widget _framedPane(L l, ViewId v, Focused f, {double? height}) {
    final p = pane(l, v, f, ws.db);
    if (_framedViews.contains(v)) return p;
    return PanelFrame(
      title: viewTitle(l, v),
      padding: EdgeInsets.zero,
      child: height == null ? p : SizedBox(height: height, child: p),
    );
  }

  /// A swipe on a chart cycles the vargas.
  Widget _swipe(Focused f, Widget chart) => GestureDetector(
    onHorizontalDragEnd: (d) {
      final v = d.primaryVelocity ?? 0;
      if (v.abs() > 300) vargaCycle(f, f.chart.focusVarga, (n) => f.chart.focusVarga = n)(v < 0 ? 1 : -1);
    },
    child: chart,
  );

  /// Tablet Chart tab: the summary, D1 and D9 side by side, the tables in tabs below.
  /// In landscape the tables stand beside the charts instead: below them they would get two rows (the header
  /// is the app bar plus the summary line). The charts take their own height (a square of the
  /// width, the caption under it), centred in landscape, so no blank opens under them. KP is not a tab: its
  /// own sub-tabs would make a third tab level; it is under More.
  Widget _tabletChart(BuildContext context, Focused f) {
    final l = L.of(context);
    final tabs = [
      for (final v in const [ViewId.positions, ViewId.running, ViewId.facts, ViewId.transitPositions])
        if (_s.shows(v)) v,
    ];
    final d9 = _s.shows(ViewId.varga);
    final land = MediaQuery.orientationOf(context) == Orientation.landscape;
    final charts = Padding(
      padding: EdgeInsets.fromLTRB(Space.m, Space.m, land ? 0 : Space.m, land ? Space.m : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: d9 ? _swipe(f, ChartPanel(f)) : ChartPanel(f, d1Only: true)),
          if (d9) ...[const SizedBox(width: Space.m), Expanded(child: VargaPanel(f))],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summary(context, f),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => Flex(
              direction: land ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (land)
                  SizedBox(
                    width: c.maxWidth * 0.58,
                    child: Center(child: SingleChildScrollView(child: charts)),
                  )
                else // the tables keep at least 38 % of the height
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: c.maxHeight * 0.62),
                    child: SingleChildScrollView(child: charts),
                  ),
                Expanded(
                  child: DefaultTabController(
                    length: tabs.length,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          tabs: [for (final v in tabs) Tab(text: viewTitle(l, v))],
                        ),
                        Expanded(
                          child: TabBarView(
                            physics: const NeverScrollableScrollPhysics(), // a sideways drag scrolls the table
                            children: [
                              for (final v in tabs)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.m),
                                  child: _framedPane(l, v, f),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A view on its own page; it rebuilds with the workspace, so it follows the time cursor.
  Widget _view(BuildContext context, Focused f, int i) {
    final l = L.of(context);
    final (title, build) = i == readingsView
        ? (
            l.navReadings,
            (Focused f) => Material(
              color: context.tokens.panel,
              child: Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: phalView(f),
              ),
            ),
          )
        : views(l, ws.db)[i];
    // KP over the Now chart is the standalone horary: "Horary (now, <city>)", not the Now chart's KP
    final standalone = i == ViewId.kp.index && f.rec.kind == 'now';
    final city = placeTextOf(Terms.of(context), f.natal.rec).split(',').first;
    return Scaffold(
      appBar: AppBar(
        // a client's view names the client ("के.पी. · Suresh Patidar"), as the chart page does; a Now-chart view its
        // city ("पंचांग · भोपाल")
        title: Text(
          standalone
              ? l.chart11HoraryTitle(city)
              : '$title · ${f.natal.rec.kind == 'now' ? city : chartName(l, f.natal.rec)}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: _framed(
          l,
          f,
          build(f),
          // the readings' running dasha and transits are at the time cursor
          f.chart.parent != null || _cursorViews.contains(i) || i == readingsView,
          // KP shows its own fixed ayanamsa, houses and node: the chart's chips above it would contradict them
          strip: i != ViewId.kp.index,
          tall: MediaQuery.orientationOf(context) == Orientation.landscape,
        ),
      ),
    );
  }

  /// The settings line, the view, the time pill under it if [cursor]. With large text, or on a short
  /// landscape page ([tall]), that chrome would leave the view too little room: then the page scrolls and the view
  /// keeps a usable height (in landscape the dasha hero and all nine periods).
  Widget _framed(L l, Focused f, Widget view, bool cursor, {bool strip = true, bool tall = false, bool list = false}) =>
      LayoutBuilder(
        builder: (context, c) {
          // सामान्य: no settings line, no time pill
          final pill = cursor && _s.shows(ProOnly.timeCursor);
          final top = strip && _s.shows(ProOnly.calculation) ? _strip(l, f) : null;
          // [list]: the view scrolls by itself; a box would cut it short. सामान्य has no chrome to make room for
          final page = list || (_s.basic || !_bigText(context)) && !tall
              ? Column(
                  children: [
                    ?top,
                    Expanded(child: view),
                  ],
                )
              : ListView(
                  children: [
                    ?top,
                    SizedBox(height: math.max(c.maxHeight * 0.8, tall ? 680 : 360), child: view),
                  ],
                );
          if (!pill) return page;
          // typing (the horary number, a question): the pill would float over the fields above the keyboard. The raw
          // inset (a Scaffold body sees 0); the tree keeps its shape so the field keeps its focus
          final typing = (WidgetsBinding.instance.platformDispatcher.implicitView?.viewInsets.bottom ?? 0) > 0;
          // the pill docked under the page, its room kept from the first frame: it never covers a chart or a heading
          return Column(
            children: [
              Expanded(child: page),
              // a bar of its own, ruled off from the page: over prose of the page's colour it looked afloat
              if (!typing)
                DecoratedBox(
                  key: const ValueKey('pillDock'),
                  decoration: BoxDecoration(
                    color: context.tokens.sunken,
                    border: Border(top: BorderSide(color: context.tokens.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Space.l, Space.xs, Space.l, Space.xs),
                    child: Align(alignment: Alignment.centerRight, child: _timePill(context, c.maxWidth - 2 * Space.l)),
                  ),
                ),
            ],
          );
        },
      );

  /// The More tab: every view not on the bottom bar and the chart's tools as icon tiles in four groups (analysis,
  /// KP, tools, client), one obvious way to each (home keeps only its few).
  Widget _more(L l) {
    final vs = views(l, ws.db);
    final tt = Theme.of(context).textTheme;
    final c = ws.current;
    final natal = c == null ? null : ws.focused(c).natal.rec;
    (String, IconData, String, VoidCallback)? v(ViewId id, IconData icon, [String? label]) =>
        _s.shows(id) ? (id.name, icon, label ?? vs[id.index].$1, () => openView(id.index)) : null;
    final groups = [
      (
        l.home2GroupAnalysis,
        [
          ('readings', Icons.menu_book_outlined, l.navReadings, () => openView(readingsView)),
          ?v(ViewId.yogas, Icons.auto_awesome_outlined),
          ?v(ViewId.vargas, Icons.grid_on),
          ?v(ViewId.positions, Icons.list_alt),
          ?v(ViewId.strength, Icons.bar_chart),
          ?v(ViewId.ashtakavarga, Icons.apps),
          ?v(ViewId.jaimini, Icons.hub_outlined),
          ?v(ViewId.dasha, Icons.timeline, '${vs[ViewId.dasha.index].$1} · ${l.shellPeriods}'),
        ],
      ),
      (
        l.kp,
        [
          ?v(ViewId.kp, Icons.account_tree_outlined),
          if (_s.shows(ProOnly.horary)) ('horary', Icons.help_outline, l.homeHorary, _horaryNow),
        ],
      ),
      (
        l.home2GroupTools,
        [
          ?v(ViewId.match, Icons.favorite_border, l.homeMatch),
          ?v(ViewId.panchang, Icons.wb_sunny_outlined),
          if (_s.shows(ProOnly.transitChart)) ('transitChart', Icons.public, l.home2TransitChart, ws.openTransit),
        ],
      ),
      (
        // सामान्य: no client wording
        _s.shows(ProOnly.clients) ? l.home2Clients : l.modeGroupMine,
        [
          if (c != null) ('report', Icons.picture_as_pdf_outlined, l.flowReport, () => _report(ws.focused(c))),
          ?v(ViewId.facts, Icons.badge_outlined),
          if (natal?.kind == 'natal' && _s.shows(ProOnly.clients))
            (
              'client',
              Icons.contact_phone_outlined,
              l.sendClient,
              () => showClientDetails(context, natal!, ws.db, onResend: () => _report(ws.focused(c!), resend: true)),
            ),
          ('clients', Icons.people_alt_outlined, _s.shows(ProOnly.clients) ? l.pol1AllClients : l.hsMineTitle,
              ws.openDatabase),
          ('settings', Icons.settings_outlined, l.settings, ws.openSettings),
        ],
      ),
    ];
    return ListView(
      key: const ValueKey('moreGrid'),
      padding: const EdgeInsets.only(bottom: Space.xl),
      children: [
        for (final (title, tiles) in groups)
          if (tiles.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.s),
              child: Semantics(header: true, child: Text(title, style: tt.titleSmall)),
            ),
            FeatureGrid(tiles),
          ],
      ],
    );
  }

  // ------------------------------------------------------------------ parts

  /// [resend]: the client's last report again, straight to the send sheet.
  void _report(Focused f, {bool resend = false}) => Navigator.of(ws.context).push(
    MaterialPageRoute(
      builder: (_) =>
          ReportBuilder(chart: f.natal.rec, engine: ws.engine, settings: ws.widget.settings, resend: resend),
    ),
  );

  /// A value alone reads as one: "Mean", "Whole sign" (the option labels are written for mid-sentence).
  static String _cap(String v) => v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);

  static String _styleName(L l, ChartStyle s) => switch (s) {
    ChartStyle.north => l.styleNorth,
    ChartStyle.south => l.styleSouth,
    ChartStyle.east => l.styleEast,
  };

  /// Display (home and chart ⋮): text size, theme and language, each one row of choices that act at once; the sheet
  /// stays open to compare. The rest of the look (contrast theme, chart labels) is in Settings.
  void _displaySheet(L _) {
    final s = ws.widget.settings;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => ListenableBuilder(
        listenable: s,
        builder: (c, _) {
          final l = L.of(c), tt = Theme.of(c).textTheme;
          Widget row<T>(String label, Map<T, String> options, T? value, ValueChanged<T> pick) => Padding(
            padding: const EdgeInsets.only(top: Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, style: tt.labelLarge),
                const SizedBox(height: Space.s),
                SegmentedButton<T>(
                  showSelectedIcon: false,
                  emptySelectionAllowed: true,
                  segments: [
                    for (final MapEntry(:key, :value) in options.entries)
                      ButtonSegment(value: key, label: Text(value, maxLines: 1, softWrap: false)),
                  ],
                  selected: {?value},
                  onSelectionChanged: (v) => v.isEmpty ? null : pick(v.first),
                ),
              ],
            ),
          );
          final hindi = Localizations.localeOf(c).languageCode == 'hi';
          return SafeArea(
            child: SingleChildScrollView(
              key: const ValueKey('displaySheet'),
              padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text(l.pol1Display, style: tt.titleLarge)),
                  Padding(
                    padding: const EdgeInsets.only(top: Space.l),
                    child: Text(l.chart11TextSize, style: tt.labelLarge),
                  ),
                  const SizedBox(height: Space.s),
                  TextSizeChoice(settings: s),
                  row(l.theme, {
                    AppTheme.system: l.themeSystem,
                    AppTheme.light: l.themeLight,
                    AppTheme.dark: l.themeDark,
                  }, s.theme == AppTheme.contrast ? null : s.theme, (v) => s.theme = v),
                  // each language in its own script: findable by someone who cannot read the other
                  row(l.language, {'hi': 'हिन्दी', 'en': 'English'}, hindi ? 'hi' : 'en', (v) => s.language = v),
                  if (!hindi)
                    row(l.names, {for (final n in Names.values) n: Terms(names: n).planet('jupiter')}, s.names, (v) => s.names = v),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// A ⋮ menu; null between items draws a divider between groups.
  Widget _menu(List<(String, VoidCallback)?> items) => PopupMenuButton<VoidCallback>(
    key: const ValueKey('overflowMenu'),
    onSelected: (a) => a(),
    itemBuilder: (_) => [
      for (final i in items)
        if (i case (final t, final a)) PopupMenuItem(value: a, child: Text(t)) else const PopupMenuDivider(),
    ],
  );

  /// App bar title: the chart's name; tap to switch between open charts or go to all charts.
  Widget _switcher(L l, Focused f) => PopupMenuButton<int>(
    tooltip: l.switchChart,
    onSelected: (i) => i < 0 ? ws.openDatabase() : _focus(i),
    itemBuilder: (_) => [
      for (final (i, o) in ws.open.indexed)
        PopupMenuItem(value: i, child: Text(o.parent == null ? chartName(l, o.rec) : '↳ ${chartName(l, o.rec)}')),
      PopupMenuItem(value: -1, child: Text(l.allCharts)),
    ],
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(chartName(l, f.rec), overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    ),
  );

  /// A view page's line over the view: whose chart (birth, place) and the settings as the chart header's compact chip
  /// ("⚙ Lahiri ▾", ● when changed for this chart); a tap opens them all in a sheet.
  Widget _strip(L l, Focused f) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final o = f.profile.options;
    final base = profileById(f.profile.id).options;
    final changed = const ['ayanamsa', 'node', 'houses', 'year'].any((k) => base[k] != o[k]);
    final text = [for (final k in const ['ayanamsa', 'node', 'houses']) _cap(optionLabel(l, o[k]!))].join(' · ');
    final aya = _cap(optionLabel(l, o['ayanamsa']!));
    final natal = f.natal.rec;
    return Material(
      color: tok.sunken,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.s, 0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                natal.kind == 'now' ? placeTextOf(Terms.of(context), natal) : _born(natal),
                key: const ValueKey('stripWho'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall,
              ),
            ),
            Semantics(
              button: true,
              label: '${l.settingsLine}: $text',
              excludeSemantics: true,
              child: Tooltip(
                message: text,
                child: ActionChip(
                  key: const ValueKey('settingsChip'),
                  avatar: Icon(Icons.tune, size: 16, color: tok.muted),
                  label: Text('${changed ? '● ' : ''}$aya ▾'),
                  labelStyle: tt.labelMedium!.copyWith(color: changed ? tok.fg(Tone.warn) : tok.text),
                  onPressed: () => _settingsSheet(l, f),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Every calculation setting of the chart, one row each; a tap opens its picker (the workspace's, with Undo).
  void _settingsSheet(L l, Focused f) {
    final o = f.profile.options;
    final base = profileById(f.profile.id).options;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(l.settingsLine, style: Theme.of(ctx).textTheme.titleMedium)),
            for (final (a, label, key) in [
              (Act.ayanamsa, l.ayanamsa, 'ayanamsa'),
              (Act.node, l.node, 'node'),
              (Act.houses, l.houses, 'houses'),
              (Act.dashaYear, l.frameYear, 'year'),
            ])
              ListTile(
                title: Text(label),
                subtitle: Text(
                  '${base[key] != o[key] ? '● ' : ''}${key == 'year' ? yearLabel(l, o[key]!) : _cap(optionLabel(l, o[key]!))}',
                ),
                trailing: const Icon(Icons.arrow_drop_down),
                onTap: () {
                  Navigator.pop(ctx);
                  ws.pickOption(a);
                },
              ),
            ListTile(
              title: Text(l.profile),
              subtitle: Text(profileName(l, f.profile)),
              trailing: const Icon(Icons.arrow_drop_down),
              onTap: () {
                Navigator.pop(ctx);
                ws.pickProfile();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// The time cursor as a floating pill: ‹ the moment and its step › ; a tap on the moment
  /// opens [_timeSheet]. The moment shrinks rather than break inside the date.
  Widget _timePill(BuildContext context, double maxWidth) {
    // "Now" while it follows the clock (its minute ticks here, no rebuild); moved, it says so and offers Now
    return ValueListenableBuilder(
      valueListenable: liveCursor,
      builder: (context, live, _) => _pill(context, maxWidth, live),
    );
  }

  Widget _pill(BuildContext context, double maxWidth, DateTime? live) {
    final l = L.of(context);
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final at = zoned(atHome(live ?? ws.cursor));
    // the Now button (moved only): its label at the text size, at least a control wide
    final nowW = live != null
        ? 0.0
        : math.max(
            t.control,
            (TextPainter(
                  text: TextSpan(text: l.now, style: tt.labelLarge),
                  textDirection: TextDirection.ltr,
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout()).width +
                2 * Space.s,
          );
    return Material(
      color: t.panel,
      shape: StadiumBorder(side: BorderSide(color: live == null ? t.fg(Tone.warn) : t.lineStrong)),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(tooltip: l.stepBack, onPressed: () => ws.moveCursor(-1), icon: const Icon(Icons.chevron_left)),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.max(0, maxWidth - 3 * t.control - nowW - 2)),
            child: Semantics(
              button: true,
              label: '${l.timeCursor}, ${live == null ? l.v102vFrozen : l.now}',
              child: InkWell(
                key: const ValueKey('timePill'),
                onTap: () => _timeSheet(context),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: t.control),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(at, maxLines: 1, style: tabular.copyWith(color: t.text)),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${live == null ? l.v102vFrozen : l.now} · ${l.step} ${stepName(l, Terms.of(context), ws.step)} ▾',
                          style: tt.labelSmall!.copyWith(color: live == null ? t.fg(Tone.warn) : t.accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(tooltip: l.stepForward, onPressed: () => ws.moveCursor(1), icon: const Icon(Icons.chevron_right)),
          IconButton(
            tooltip: ws.playing ? l.timePause : l.timePlay,
            onPressed: ws.togglePlay,
            icon: Icon(ws.playing ? Icons.pause : Icons.play_arrow),
          ),
          // moved: one tap back to now (and following the clock again)
          if (live == null)
            Tooltip(
              message: l.shellJumpToNow,
              child: TextButton(
                key: const ValueKey('pillNow'),
                onPressed: () => ws.act(Act.cursorNow),
                style: TextButton.styleFrom(
                  minimumSize: Size(t.control, t.control),
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                ),
                child: Text(l.now),
              ),
            ),
        ],
      ),
    );
  }

  /// The pill's sheet (Time Nomad): the moment, the step (1 min, 1 hour, 1 day, 1 month, 1 year; "More…" for the
  /// rest as on the desktop time bar), a scrub slider in steps, big steps and Now, then Live and Go to date.
  void _timeSheet(BuildContext context) {
    var k = 0; // steps scrubbed since the sheet opened
    const mainSteps = [0, 1, 2, 3, 4]; // 1min, 1h, 1d, 1mo, 1y in [timeSteps]
    final otherSteps = stepOrder.where((i) => !mainSteps.contains(i)).toList();
    var more = false;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, again) {
          final l = L.of(ctx);
          final tt = Theme.of(ctx).textTheme;
          void run(VoidCallback a) {
            a();
            again(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.timeCursor, style: tt.labelMedium),
                  Text(zoned(atHome(ws.cursor)), style: tt.titleLarge!.merge(tabular)),
                  const SizedBox(height: Space.l),
                  Text(l.step, style: tt.labelMedium),
                  const SizedBox(height: Space.s),
                  // the five steps used daily; the rest (seconds, a week, the events) behind "More…"
                  Wrap(
                    key: const ValueKey('timeSteps'),
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      for (final i in [...mainSteps, if (more) ...otherSteps])
                        if (ws.rectifying == null || timeSteps[i] != 'dasha')
                          ChoiceChip(
                            label: Text(stepName(l, Terms.of(ctx), i)),
                            selected: ws.step == i,
                            onSelected: (_) => run(() => ws.update(() => ws.step = i)),
                          ),
                      if (!more)
                        ActionChip(
                          key: const ValueKey('timeStepsMore'),
                          // a step from the rest stays visible as the chip's name
                          label: Text(mainSteps.contains(ws.step) ? l.uxvEventMore : '${stepName(l, Terms.of(ctx), ws.step)} ▾'),
                          side: mainSteps.contains(ws.step) ? null : BorderSide(color: ctx.tokens.accent),
                          onPressed: () => again(() => more = true),
                        ),
                    ],
                  ),
                  Slider(
                    value: k.toDouble(),
                    min: -60,
                    max: 60,
                    divisions: 120,
                    semanticFormatterCallback: (_) => zoned(atHome(ws.cursor)),
                    onChanged: (v) => run(() {
                      final d = v.round() - k;
                      for (var i = 0; i < d.abs(); i++) {
                        ws.moveCursor(d.sign);
                      }
                      k = v.round();
                    }),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: l.bigStepBack,
                        onPressed: () => run(() => ws.moveCursor(-1, big: true)),
                        icon: const Icon(Icons.keyboard_double_arrow_left),
                      ),
                      IconButton(
                        tooltip: l.stepBack,
                        onPressed: () => run(() => ws.moveCursor(-1)),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      OutlinedButton(onPressed: () => run(() => ws.act(Act.cursorNow)), child: Text(l.now)),
                      IconButton(
                        tooltip: l.stepForward,
                        onPressed: () => run(() => ws.moveCursor(1)),
                        icon: const Icon(Icons.chevron_right),
                      ),
                      IconButton(
                        tooltip: l.bigStepForward,
                        onPressed: () => run(() => ws.moveCursor(1, big: true)),
                        icon: const Icon(Icons.keyboard_double_arrow_right),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.s,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (ws.rectifying == null)
                        FilterChip(label: Text(l.timeLive), selected: ws.live, onSelected: (_) => run(ws.toggleLive)),
                      TextButton.icon(
                        onPressed: () async {
                          await ws.goToDate();
                          if (ctx.mounted) again(() {});
                        },
                        icon: const Icon(Icons.event),
                        label: Text(l.timeGoToDate),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The Dasha tab: it opens with the running period as the second visible row, and that row is never under the
/// time pill (docked under the page). As a [page] (large text, landscape) it scrolls as one: the panel grows by
/// whatever its own lists would scroll, so nothing scrolls inside the page.
class _DashaTab extends StatefulWidget {
  const _DashaTab(this.f, {required this.panel, required this.page});
  final Focused f;

  /// The panel's, so the shell's Back can take it up a level.
  final GlobalKey<DashaPanelState> panel;
  final bool page;

  @override
  State<_DashaTab> createState() => _DashaTabState();
}

class _DashaTabState extends State<_DashaTab> {
  double _extra = 0;
  int _passes = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
  }

  void _fit() {
    final root = widget.panel.currentContext;
    if (!mounted || root == null) return;
    if (widget.page && _passes++ < 3) {
      var more = 0.0;
      void scrolls(Element e) {
        if (e is StatefulElement && e.state is ScrollableState) {
          final p = (e.state as ScrollableState).position;
          if (p.axis == Axis.vertical && p.hasContentDimensions) more += p.maxScrollExtent;
        }
        e.visitChildren(scrolls);
      }

      root.visitChildElements(scrolls);
      if (more > 0.5) {
        setState(() => _extra += more);
        WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
        return;
      }
    }
    // the running row: its ▸ or "now" in the period table (narrow, the "now" column is hidden)
    final now = {L.of(context).now, '▸'};
    Element? row;
    void find(Element e) {
      if (row != null) return;
      final w = e.widget;
      if (w is NowMark || w is Text && now.contains(w.data)) {
        row = e;
      } else {
        e.visitChildren(find);
      }
    }

    void table(Element e) => e.widget is DenseTable ? find(e) : e.visitChildren(table);
    // a frame later: DenseTable's own reveal jump and the panel's growth must settle first, or the row moves after
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.panel.currentContext == null) return;
      row = null;
      widget.panel.currentContext!.visitChildElements(table);
      if (row != null) Scrollable.ensureVisible(row!, alignment: 0.25);
    });
  }

  @override
  Widget build(BuildContext context) {
    final panel = DashaPanel(widget.f, key: widget.panel);
    return LayoutBuilder(
      builder: (context, c) => widget.page
          ? ListView(
              children: [SizedBox(height: c.maxHeight + _extra, child: panel)],
            )
          : panel,
    );
  }
}

/// A pinned sliver of a fixed [extent] (the planet strip).
class _Pinned extends SliverPersistentHeaderDelegate {
  _Pinned(this.extent, this.child);
  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => SizedBox.expand(child: child);

  @override
  bool shouldRebuild(_Pinned old) => true;
}

/// [child] (one sideways scroller, on [bg], default `sunken`) with a fade and › at its right edge while more of it is
/// off screen.
class _MoreRight extends StatefulWidget {
  const _MoreRight(this.child, {this.bg});
  final Widget child;
  final Color? bg;

  @override
  State<_MoreRight> createState() => _MoreRightState();
}

class _MoreRightState extends State<_MoreRight> {
  bool _more = false;
  ScrollPosition? _position; // the scroller's, so a tap on › can scroll it

  bool _on(ScrollMetrics m, BuildContext? from) {
    if (m.axis != Axis.horizontal) return false;
    _position = from == null ? _position : Scrollable.maybeOf(from)?.position ?? _position;
    final more = m.extentAfter > 1;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  /// Most of a screen further right.
  void _next() {
    final p = _position;
    if (p == null) return;
    p.animateTo(
      math.min(p.pixels + p.viewportDimension * .7, p.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tok = context.tokens;
    final bg = widget.bg ?? tok.sunken;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _on(n.metrics, n.context),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) => _on(n.metrics, n.context),
        // the › beside the scroller, never over a chip; a fade at the scroller's edge so the cut chip reads as "more"
        child: Row(
          children: [
            Expanded(
              child: Stack(
                children: [
                  widget.child,
                  if (_more)
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: 24,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(gradient: LinearGradient(colors: [bg.withValues(alpha: 0), bg])),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_more)
              ColoredBox(
                key: const ValueKey('moreRight'),
                color: bg,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                  onPressed: _next,
                  icon: Icon(Icons.chevron_right, size: 20, color: tok.accent),
                  constraints: const BoxConstraints.tightFor(width: 32),
                  padding: EdgeInsets.zero,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
