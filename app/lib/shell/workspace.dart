import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../charts/kundli_chart.dart' show ChartHit, ChartStyle;
import '../clients/client_actions.dart' show ClientAvatar;
import '../data/db.dart';
import '../data/engine.dart';
import '../entry/birth_entry_dialog.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_shell.dart'; // phone layout
import '../settings/app_settings.dart';
import '../settings/data_safety.dart';
import '../settings/practice.dart';
import '../settings/profiles.dart';
import '../settings/settings_screen.dart';
import '../ui/ui.dart';
import 'chart_database.dart';
import '../import/import_screen.dart'; // daily-flow hook
import '../reports/report_builder.dart'; // daily-flow hook
import 'command_palette.dart';
import 'compare.dart';
import '../onboarding/first_run.dart' show HomePlaceDialog;
import 'format.dart' show two;
import '../views/explain/explain_host.dart' show explainView;
import 'hosted.dart';
import 'inspector.dart';
import 'layout.dart';
import 'panels.dart';
import 'present.dart';
import 'shortcuts.dart';
import 'time_bar.dart';

export 'layout.dart' show Preset, ViewId, presetLabel;

/// Phone below this width; desktop multi-pane at or above [wideWidth]; tablet list-detail in between.
const phoneWidth = 600.0, wideWidth = 1100.0;

/// A view: its title and how to build it for the focused chart; it fills the box it is given.
typedef View = (String, Widget Function(Focused));

/// The Classic tabs, in ViewId order: every view of a chart, one per tab.
List<View> views(L l, ChartDb db) => [
  (
    l.chart,
    (f) => PaneGrid(
      cols: defaultLayout(Preset.classic),
      pane: (v) => pane(l, v, f, db),
      title: (v) => viewTitle(l, v),
      changed: ({save = true}) {},
    ),
  ),
  (l.positions, (f) => PositionsPanel(f)),
  (l.dasha, (f) => _box(dashaView(f))),
  (l.transit, (f) => _box(transitView(f))),
  (l.birthFacts, (f) => FactsPanel(f)),
  (l.vargas, (f) => _box(vargasView(f))),
  (l.strength, (f) => _box(strengthView(f))),
  (l.ashtakavarga, (f) => _box(ashtakavargaView(f))),
  (l.kp, (f) => _box(kpView(f, db))),
  (l.jaimini, (f) => _box(jaiminiView(f))),
  (l.yogas, (f) => _box(yogasView(f))),
  (l.matchmaking, (f) => _box(MatchPane(f, db))),
  (l.panchang, (f) => _box(panchangView(f, simple: modeIn(db) == AppMode.basic))),
];

String viewTitle(L l, ViewId v) => switch (v) {
  ViewId.chart => l.chart,
  ViewId.positions => l.positions,
  ViewId.dasha => l.dasha,
  ViewId.transit => l.transit,
  ViewId.facts => l.birthFacts,
  ViewId.vargas => l.vargas,
  ViewId.strength => l.strength,
  ViewId.ashtakavarga => l.ashtakavarga,
  ViewId.kp => l.kp,
  ViewId.jaimini => l.jaimini,
  ViewId.yogas => l.yogas,
  ViewId.match => l.matchmaking,
  ViewId.panchang => l.panchang,
  ViewId.varga => l.varga,
  ViewId.running => l.shellRunningDasha,
  ViewId.transitPositions => l.shellTransitPositions,
  ViewId.compare => l.shellCompare,
  ViewId.transitChart => l.timeNatalTransit,
  ViewId.explain => l.undTitle,
};

/// A finished view (lib/views) in a pane: the panel surface and frame; the view carries its own title.
Widget _box(Widget view) => Builder(
  builder: (context) => Material(
    color: context.tokens.panel,
    shape: Border.all(color: context.tokens.line),
    clipBehavior: Clip.hardEdge,
    child: view,
  ),
);

/// A pane's content. [compare] builds the Compare pane (it needs the other open charts).
Widget pane(L l, ViewId v, Focused f, ChartDb db, {Widget Function()? compare}) => switch (v) {
  ViewId.chart => ChartPanel(f, d1Only: !modeShows(modeIn(db), ProOnly.vargaPages)),
  ViewId.varga => VargaPanel(f),
  ViewId.running => DashaPanel(f),
  ViewId.transitPositions => TransitPanel(f),
  ViewId.transitChart => TransitChartPanel(f),
  ViewId.compare => compare?.call() ?? const SizedBox.shrink(),
  ViewId.explain => _box(explainView(f)),
  _ => views(l, db)[v.index].$2(f),
};

/// The settings each chart shows and one key changes, with the values a key cycles through.
const _options = {
  Act.ayanamsa: ('ayanamsa', ['lahiri', 'kp_new', 'kp_old', 'raman']),
  Act.node: ('node', ['mean', 'true']),
  Act.houses: ('houses', ['whole_sign', 'placidus', 'sripati']),
  Act.dashaYear: ('year', ['saura', 'sidereal_year', 'sidereal', 'savana']),
};

/// Where the desktop Now chart opens until a home place is chosen (⚙; it says so with "set home"): Ujjain, the
/// traditional prime meridian.
const defaultHome = Place(
  id: 1253914,
  name: 'Ujjain',
  admin1: 'Madhya Pradesh',
  country: 'IN',
  lat: 23.18239,
  lon: 75.77643,
  population: 0,
  tz: 'Asia/Kolkata',
);

/// A chart's name as shown: the Now chart says so ("Now · Jaipur"); a horary chart named in English when it was saved
/// ("Horary 58: …") in the UI language, its stored name unchanged.
String chartName(L l, ChartRecord r) => switch (r.kind) {
  'now' => l.frameNowAt(r.placeFor(hindi: l.localeName == 'hi').split(',').first), // the place in the UI language
  'transit' => '${l.transit}: ${r.name}',
  'horary' => horaryName(l, r.name),
  _ => r.name,
};

/// "Horary 58: Vivah kab hoga" -> "प्रश्न 58: Vivah kab hoga", "Horary 10-12-2026 14:47" -> "प्रश्न 10-12-2026 14:47"
/// in Hindi; other names as they are.
String horaryName(L l, String name) {
  final n = RegExp(r'^Horary (\d+)(?=:|$)').firstMatch(name);
  if (n != null) return l.v102vHoraryName(int.parse(n[1]!)) + name.substring(n.end);
  return name.startsWith('Horary ') ? '${l.kpHorary} ${name.substring(7)}' : name;
}

/// 26°55′N 75°47′E
String latLonDm(double lat, double lon) {
  String dm(double v, String pos, String neg) =>
      '${v.abs().floor()}°${two((v.abs() * 60 % 60).floor())}′${v < 0 ? neg : pos}';
  return '${dm(lat, 'N', 'S')} ${dm(lon, 'E', 'W')}';
}

class Workspace extends StatefulWidget {
  const Workspace({super.key, required this.db, required this.engine, required this.settings, required this.dbPath});
  final ChartDb db;
  final Engine engine;
  final AppSettings settings;
  final String dbPath;

  @override
  State<Workspace> createState() => WorkspaceState();
}

class WorkspaceState extends State<Workspace> with TimeCursor {
  final open = <OpenChart>[];
  int focus = 0;
  Preset preset = Preset.natal;
  int tab = 0; // Classic tab, or phone bottom-bar tab
  bool inspector = false, present = false, editing = false;

  /// The rail as ⌘B left it; null follows the window.
  bool? railOpen;
  bool _railShown(double width) => railOpen ?? width >= 1400;
  Selection? selected;
  final _layouts = <Preset, List<PaneCol>>{};

  /// The birth form docked in the rail: the chart it changes live, and the record Cancel goes back to
  /// (null for a new chart, which Cancel closes).
  ({OpenChart target, ChartRecord? original, ChartRecord? template})? form;

  /// The docked form has a complete chart: the panels behind are no longer greyed.
  bool formValid = false;

  /// The chips' anchors: a setting's key opens its picker under its chip.
  final _keys = FocusNode(debugLabel: 'workspace keys');
  final _anchors = {
    for (final a in [..._options.keys, Act.profile]) a: GlobalKey(),
  };

  /// The header's "More" chip: the chips that do not fit on line 2, and their pickers' anchor.
  final _moreKey = GlobalKey();

  @override
  ChartDb get db => widget.db;
  Engine get engine => widget.engine;
  @override
  OpenChart? get current => open.isEmpty ? null : open[focus];
  /// The home place; until one is chosen, [defaultHome] (the desktop Now chart shows it with "set home"; the phone
  /// asks at the moment of need). Never a saved chart's place: today's times would follow the last client typed.
  Place get home => widget.settings.homePlace ?? defaultHome;

  /// A chart's birthplace as an atlas place (the atlas entry when it has one, with its Hindi name).
  static Place placeOf(ChartRecord r) =>
      (r.placeId == null ? null : ChartDb.resolvePlace?.call(r.placeId!)) ??
      Place(id: r.placeId ?? 0, name: r.placeName.split(',').first, admin1: r.admin1, country: r.country,
          lat: r.lat, lon: r.lon, population: 0, tz: r.tzZone);

  /// The panes of a layout preset as the user left them.
  List<PaneCol> layout(Preset p) => _layouts[p] ??= loadLayout(db, p);

  @override
  void initState() {
    super.initState();
    openNow(); // never an empty start
    // a relaunch goes back to the chart last looked at, not the Now chart
    if (db.list(recent: true).firstOrNull case final last?) openChart(last);
    FocusManager.instance.addListener(_keepKeys);
    _basic = widget.settings.basic;
    widget.settings.addListener(_modeChanged);
  }

  bool _basic = false;

  /// Switched to सामान्य: its hidden controls cannot undo what they started, so the time bar is reset and the
  /// transit charts derived in the rail are closed.
  void _modeChanged() {
    final basic = widget.settings.basic;
    if (basic && !_basic) {
      final c = current?.parent ?? current;
      resetTime();
      setState(() {
        open.removeWhere((o) => o.parent != null);
        focus = c == null ? 0 : open.indexOf(c);
      });
    }
    _basic = basic;
  }

  /// A focused field went away (its tab closed) or was left: focus fell back to the route, under no key map; give
  /// the keys back to the workspace.
  void _keepKeys() {
    final p = FocusManager.instance.primaryFocus;
    if (p == null || (p is FocusScopeNode && _keys.ancestors.contains(p))) _keys.requestFocus();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepKeys);
    widget.settings.removeListener(_modeChanged);
    _keys.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ actions

  void openChart(ChartRecord c) {
    db.markOpened(c.id);
    _recent = null;
    setState(() {
      final i = open.indexWhere((o) => o.rec.id == c.id);
      if (i >= 0) {
        open[i].rec = c;
        focus = i;
      } else {
        open.add(OpenChart(c)..style = widget.settings.chartStyle); // daily-flow hook: default style
        focus = open.length - 1;
      }
      selected = null;
    });
    _saveSession();
  }

  /// The chart of the time cursor's moment at [p] (kind 'now', never saved): it follows the time bar.
  ChartRecord nowRecord(Place p, {Map<String, Object?> overrides = const {}}) {
    var off = 0;
    var zone = p.tz;
    try {
      final t = engine.toLocal(naiveSeconds(cursor), p);
      (off, zone) = (t.offset.toInt(), t.zoneName); // "Asia/Kolkata (IST)": the header says IST, as for natal charts
    } catch (_) {} // no zone data: UT
    return ChartRecord(
      id: 'now',
      kind: 'now',
      name: p.name,
      // to the minute, named like a saved chart's zone
      birthLocal: '${cursor.add(Duration(seconds: off)).toIso8601String().substring(0, 16)}:00',
      placeName: [p.name, ?p.admin1, ?p.country].join(', '),
      placeId: p.id == 0 ? null : p.id,
      lat: p.lat,
      lon: p.lon,
      country: p.country,
      admin1: p.admin1,
      tzZone: p.tz,
      tzChoice: {'label': zone, 'source_rule': 'iana:${p.tz}', 'offset': off},
      utcOffsetS: off,
      jdUt: jdFromUtc(cursor),
      profileId: widget.settings.profileId,
      overrides: overrides,
    );
  }

  static Place _placeOf(ChartRecord r) => Place(
    id: r.placeId ?? 0,
    name: r.name,
    admin1: r.admin1,
    country: r.country,
    lat: r.lat,
    lon: r.lon,
    population: 0,
    tz: r.tzZone,
  );

  /// The chart for now at the home place (or [at]: a horary over a client's chart), at once; F2 turns it into a saved
  /// chart.
  void openNow({Place? at}) {
    final i = open.indexWhere((o) => o.rec.kind == 'now');
    void go() {
      cursor = DateTime.now().toUtc();
      if (i >= 0) {
        open[i].rec = nowRecord(at ?? home, overrides: open[i].rec.overrides); // not where a horary left it
        focus = i;
      } else {
        open.insert(0, OpenChart(nowRecord(at ?? home))..style = widget.settings.chartStyle);
        focus = 0;
      }
      selected = null;
    }

    mounted ? setState(go) : go();
  }

  /// The natal charts open now, for F8 after a restart.
  void _saveSession() => db.setSetting(
    'session',
    [
      for (final o in open)
        if (o.parent == null && o.rec.kind != 'now') o.rec.id,
    ].join(','),
  );

  /// A chart for [utc] at the home place: the Now chart, moved there.
  void castAt(DateTime utc) {
    openNow();
    setState(() => cursor = utc.toUtc());
  }

  /// Saves a chart's profile and settings, unless it is the Now chart (it lives only in the window): only
  /// those two onto the stored record, so a stale open copy never writes back over edits made in the database or an
  /// import, nor un-trashes a chart.
  void _persist(ChartRecord r) {
    final stored = r.kind == 'now' ? null : db.get(r.id);
    if (stored == null) return;
    db.save(ChartRecord.fromJson(stored.toJson()..['profile_id'] = r.profileId)..overrides = r.overrides);
    _recent = null;
  }

  /// Open natal charts as the database has them now (after the database screen, an import or Settings wrote to it).
  void _reload() {
    for (final o in open) {
      final r = o.rec.kind == 'now' || o.parent != null ? null : db.get(o.rec.id);
      if (r != null && form?.target != o && rectifying?.chart != o) o.rec = r; // unsaved edits stay
    }
    _recent = null;
  }

  /// The rail's Recent list, read once per change.
  List<ChartRecord>? _recent;
  bool _onTop = true;

  void reopenSession() {
    final ids = (db.setting('session') ?? '').split(',');
    for (final c in db.list().where((c) => ids.contains(c.id))) {
      openChart(c);
    }
  }

  /// Transit chart derived from the focused natal chart: its place, the time cursor's moment; nested under it.
  void openTransit() {
    final p = current?.parent ?? current;
    if (p == null) return;
    final r = p.rec;
    final rec = ChartRecord(
      id: '${r.id}#transit',
      kind: 'transit',
      name: r.name,
      birthLocal: r.birthLocal,
      placeName: r.placeName,
      lat: r.lat,
      lon: r.lon,
      tzZone: r.tzZone,
      utcOffsetS: r.utcOffsetS,
      jdUt: r.jdUt,
      profileId: r.profileId,
    );
    setState(() {
      final have = open.indexWhere((o) => o.rec.id == rec.id);
      if (have >= 0) {
        focus = have;
        return;
      }
      var at = open.indexOf(p) + 1;
      while (at < open.length && open[at].parent == p) {
        at++;
      }
      open.insert(at, OpenChart(rec, parent: p)..style = p.style);
      focus = at;
    });
  }

  void closeChart() {
    final c = current;
    if (c == null) return;
    if (form?.target == c) form = null;
    setState(() {
      open.removeWhere((o) => o == c || o.parent == c);
      focus = focus.clamp(0, open.isEmpty ? 0 : open.length - 1);
      selected = null;
    });
    if (open.isEmpty) openNow(); // never the empty void
    _saveSession();
  }

  /// ⌘N: a new "Untitled" chart, its form docked in the rail; the panels show the Now chart greyed until the form
  /// is complete, then follow every change. Phone: the full-screen form. [from]: a Now chart's moment and
  /// place as the starting values (F2 on the Now chart). [prefill]: shared text for the phone form's quick entry.
  /// [name]: the phone form's name (a home search with no match).
  Future<void> newChart({bool now = false, ChartRecord? from, String? prefill, String? name}) async {
    if (isPhone(context)) {
      final c = await showBirthEntry(
        context,
        engine,
        profileId: widget.settings.profileId,
        now: now,
        initial: from,
        suggestPlace: widget.settings.homePlace,
        db: db,
        prefill: prefill,
        name: name,
      );
      if (c == null) return;
      db.save(c);
      openChart(c);
      return;
    }
    if (now) return openNow();
    if (form != null) _formCancelled(); // one form at a time: the other chart goes back to its saved values
    final l = L.of(context);
    final draft = OpenChart(
      ChartRecord.fromJson(
        nowRecord(home).toJson()
          ..['id'] = newId()
          ..['kind'] = 'natal'
          ..['name'] = l.frameUntitled,
      ),
    )..style = widget.settings.chartStyle;
    setState(() {
      open.add(draft);
      focus = open.length - 1;
      form = (target: draft, original: null, template: from);
      formValid = false;
      selected = null;
    });
  }

  /// F2: the birth form docked in the rail for the focused chart; the panels follow it live, with a diff line.
  Future<void> editChart() async {
    final c = current?.parent ?? current;
    if (c == null) return;
    if (c.rec.kind == 'now') return newChart(from: c.rec);
    if (isPhone(context)) {
      final e = await showBirthEntry(context, engine, initial: c.rec, profileId: widget.settings.profileId,
          contacts: widget.settings.shows(ProOnly.clients));
      if (e == null) return;
      db.save(e);
      setState(() => c.rec = e);
      return;
    }
    if (form != null) _formCancelled();
    if (!open.contains(c)) return;
    setState(() {
      focus = open.indexOf(c);
      form = (target: c, original: c.rec, template: null);
      formValid = true;
    });
  }

  void _formChanged(ChartRecord? r) {
    final f = form;
    if (f == null) return;
    setState(() {
      formValid = r != null;
      if (r != null) f.target.rec = r;
    });
  }

  void _formSaved(ChartRecord r) {
    final f = form!;
    db.save(r);
    db.markOpened(r.id);
    _recent = null;
    setState(() {
      f.target.rec = r;
      for (final o in open.where((o) => o.parent == f.target)) {
        o.rec = ChartRecord.fromJson(
          o.rec.toJson()
            ..['place_name'] = r.placeName
            ..['place_name_hi'] = r.placeNameHi
            ..['place_id'] = r.placeId
            ..['lat'] = r.lat
            ..['lon'] = r.lon,
        );
      }
      form = null;
    });
    _keys.requestFocus();
    _saveSession();
  }

  void _formCancelled() {
    final f = form!;
    setState(() {
      form = null;
      if (f.original != null) {
        f.target.rec = f.original!;
      } else {
        open.remove(f.target);
        focus = focus.clamp(0, open.isEmpty ? 0 : open.length - 1);
      }
    });
    if (open.isEmpty) openNow();
    _keys.requestFocus();
  }

  Future<void> openDatabase() async {
    final c = await Navigator.of(context).push<ChartRecord>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ChartDatabase(db: db, engine: engine, profileId: widget.settings.profileId),
      ),
    );
    if (c != null) openChart(c);
  }

  void openSettings() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SettingsScreen(
        settings: widget.settings,
        dbPath: widget.dbPath,
        engine: engine,
      ), // daily-flow: engine for import
    ),
  );

  // daily-flow hook: report; [resend]: the client's last report again, straight to the send sheet
  void openReport({bool resend = false}) {
    final c = current?.parent ?? current;
    if (c == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportBuilder(chart: c.rec, engine: engine, settings: widget.settings, resend: resend),
      ),
    );
  }

  /// Choose the home place: today's panchang on the phone home and the Now chart use it.
  Future<void> pickHome() async {
    final p = await showDialog<Place>(
      context: context,
      builder: (_) => HomePlaceDialog(engine: engine, current: widget.settings.homePlace),
    );
    if (p == null) return;
    widget.settings.homePlace = p;
    setState(() {
      for (final o in open.where((o) => o.rec.kind == 'now')) {
        o.rec = nowRecord(p, overrides: o.rec.overrides);
      }
    });
  }

  /// Change the profile of the focused chart (and its derived charts); its own setting changes are dropped.
  Future<void> pickProfile() async {
    final c = current?.parent ?? current;
    if (c == null || form != null) return;
    final id = await _choose(Act.profile, L.of(context).profile, {
      for (final p in builtinProfiles) p.id: profileName(L.of(context), p),
    }, c.rec.profileId);
    if (id == null || id == c.rec.profileId) return;
    final e = ChartRecord.fromJson(c.rec.toJson()..['profile_id'] = id)..overrides = {};
    _persist(e);
    setState(() {
      c.rec = e;
      for (final o in open.where((o) => o.parent == c)) {
        o.rec = ChartRecord.fromJson(o.rec.toJson()..['profile_id'] = id);
      }
    });
  }

  /// A choice from [items], [current] ticked: a menu under the setting's chip on desktop, a sheet on the phone.
  Future<String?> _choose(Act a, String title, Map<String, String> items, String current) {
    Widget item(MapEntry<String, String> e) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 24, child: e.key == current ? const Icon(Icons.check, size: 16) : null),
        Text(e.value),
      ],
    );
    // a chip moved into "More" anchors its picker there
    final box = (_anchors[a]?.currentContext ?? _moreKey.currentContext)?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) {
      return showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(title, style: Theme.of(ctx).textTheme.titleMedium)),
              for (final e in items.entries) ListTile(title: item(e), onTap: () => Navigator.pop(ctx, e.key)),
            ],
          ),
        ),
      );
    }
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final at = box.localToGlobal(Offset(0, box.size.height + Space.xs), ancestor: overlay);
    return showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(at & box.size, Offset.zero & overlay.size),
      initialValue: current,
      items: [
        for (final e in items.entries) PopupMenuItem(value: e.key, height: context.tokens.control, child: item(e)),
      ],
    );
  }

  /// One setting of the focused chart, for this chart only and saved with it.
  void setOption(Act a, String value) {
    final c = current?.parent ?? current;
    if (c == null || form != null) return;
    final (key, _) = _options[a]!;
    final base = profileById(c.rec.profileId).options[key];
    setState(() => c.rec.overrides = {...c.rec.overrides, key: value}..removeWhere((k, x) => k == key && x == '$base'));
    _persist(c.rec);
  }

  /// A setting's key or chip: never changed blind. The picker shows the current value; a change
  /// says what it did, with Undo.
  Future<void> pickOption(Act a) async {
    final c = current?.parent ?? current;
    // never while the birth form is docked: it would save the half-edited chart
    if (c == null || form != null || _locked.containsKey(a)) return;
    final l = L.of(context);
    final (key, values) = _options[a]!;
    final name = actLabel(l, a).replaceAll('…', '');
    final now = '${focused(c).profile.options[key]}';
    final v = await _choose(a, name, {for (final v in values) v: optionLabel(l, v)}, now);
    if (v == null || v == now || !mounted) return;
    final before = c.rec.overrides;
    setOption(a, v);
    final m = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    // a few seconds, and gone on leaving this screen (dropUndo): an Undo seen elsewhere would change this chart blind
    final bar = _undo = m.showSnackBar(
      SnackBar(
        content: Text(l.frameSetFor(name, optionLabel(l, v))),
        duration: const Duration(seconds: 6),
        persist: false,
        action: SnackBarAction(
          label: l.frameUndo,
          onPressed: () {
            if ((current?.parent ?? current) != c) return; // only the chart it was made for, while on screen
            setState(() => c.rec.overrides = before);
            _persist(c.rec);
          },
        ),
      ),
    );
    bar.closed.whenComplete(() => _undo == bar ? _undo = null : null);
  }

  /// The Undo snackbar of the last setting change, while it is up.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undo;

  /// Navigation: the setting's Undo belongs to the screen it was made on.
  void dropUndo() => _undo?.close();

  /// The KP workbench is on screen: it always uses KP New, Placidus and the mean node.
  /// On the phone and tablet: the KP page is open.
  bool get _kpShown =>
      preset == Preset.kp ||
      (preset == Preset.classic && tab == ViewId.kp.index) ||
      mobile.currentState?.view == ViewId.kp.index;
  // KP's own: Placidus, and KP New until changed in the view (its ⚙); the node follows the chart's profile
  static const _kpFixed = {Act.ayanamsa: 'kp_new', Act.houses: 'placidus'};

  static String _styleName(L l, ChartStyle s) => switch (s) {
    ChartStyle.north => l.styleNorth,
    ChartStyle.south => l.styleSouth,
    ChartStyle.east => l.styleEast,
  };

  /// A varga key or command: the varga panel (the D9 panel) shows D[n]; the Lagna chart never changes.
  /// A layout without a varga panel shows it in its chart panel.
  void showVarga(int n) {
    final c = current;
    if (c == null) return;
    final grid = isPhone(context) || preset == Preset.classic ? defaultLayout(Preset.classic) : layout(preset);
    final hasVarga = grid.any((col) => col.views.contains(ViewId.varga));
    setState(() => hasVarga ? c.varga = n : c.focusVarga = n);
  }

  int? _digit;
  DateTime _digitAt = DateTime(0);

  /// A digit key: the varga of that D-number (0 = D10), or of the two digits typed together ("1 6" = D16).
  void vargaDigit(int d) {
    final t = DateTime.now();
    final pair = _digit != null && t.difference(_digitAt) < const Duration(milliseconds: 900) ? _digit! * 10 + d : 0;
    final n = vargaKeys.contains(pair)
        ? pair
        : d == 0
        ? 10
        : d;
    _digit = d;
    _digitAt = t;
    if (vargaKeys.contains(n)) showVarga(n);
  }

  void setPreset(Preset p) => setState(() {
    preset = p;
    editing = false;
  });

  /// [a] acts in the current mode: सामान्य has no hidden layouts, calculation choices, time cursor or pane editing.
  bool actShown(Act a) {
    final s = widget.settings;
    return switch (a) {
      Act.presetNatal || Act.presetVargas || Act.presetDasha || Act.presetKp || Act.presetJaimini ||
      Act.presetTransit || Act.presetMatch || Act.presetClassic || Act.presetCompare =>
        s.shows(Preset.values[a.index - Act.presetNatal.index]),
      Act.ayanamsa || Act.node || Act.houses || Act.dashaYear || Act.profile => s.shows(ProOnly.calculation),
      Act.stepBack || Act.stepFwd || Act.bigStepBack || Act.bigStepFwd || Act.stepSmaller || Act.stepLarger ||
      Act.cursorNow || Act.play || Act.live || Act.goToDate || Act.rectify => s.shows(ProOnly.timeCursor),
      Act.editLayout => s.shows(ProOnly.layouts),
      _ => true,
    };
  }

  void act(Act a) {
    final s = widget.settings;
    if (!actShown(a)) return;
    switch (a) {
      case Act.palette:
        showCommandPalette(context, commands());
      case Act.newChart:
        newChart();
      case Act.nowChart:
        openNow();
      case Act.openDb:
        openDatabase();
      case Act.editChart:
        editChart();
      case Act.closeChart:
        closeChart();
      case Act.nextChart || Act.prevChart:
        if (open.isNotEmpty) {
          setState(() {
            focus = (focus + (a == Act.nextChart ? 1 : -1)) % open.length;
            selected = null;
          });
        }
      case Act.report:
        openReport();
      case Act.reopenSession:
        reopenSession();
      case Act.presetNatal ||
          Act.presetVargas ||
          Act.presetDasha ||
          Act.presetKp ||
          Act.presetJaimini ||
          Act.presetTransit ||
          Act.presetMatch ||
          Act.presetClassic ||
          Act.presetCompare:
        setPreset(Preset.values[a.index - Act.presetNatal.index]);
      case Act.cycleStyle || Act.styleNorth || Act.styleSouth || Act.styleEast:
        final c = current;
        if (c != null) {
          const styles = [ChartStyle.north, ChartStyle.south, ChartStyle.east];
          setState(
            () => c.style = a == Act.cycleStyle
                ? styles[(styles.indexOf(c.style) + 1) % 3]
                : styles[a.index - Act.styleNorth.index],
          );
        }
      case Act.ayanamsa || Act.node || Act.houses || Act.dashaYear:
        pickOption(a);
      case Act.profile:
        pickProfile();
      case Act.inspector:
        setState(() => inspector = !inspector);
      case Act.present:
        if (current != null) setState(() => present = !present);
      case Act.editLayout:
        if (preset != Preset.classic) setState(() => editing = !editing);
      case Act.escape:
        if (form != null) return _formCancelled();
        setState(
          () => present
              ? present = false
              : editing
              ? editing = false
              : inspector = false,
        );
      case Act.settings:
        openSettings();
      case Act.zoomIn:
        s.zoom += 0.1;
      case Act.zoomOut:
        s.zoom -= 0.1;
      case Act.zoomReset:
        s.zoom = 1.0;
      case Act.help:
        showKeys();
      case Act.toggleLanguage:
        s.language = Localizations.localeOf(context).languageCode == 'hi' ? 'en' : 'hi';
      case Act.toggleNames:
        s.names = s.names == Names.english ? Names.sanskrit : Names.english;
      case Act.theme:
        s.theme = AppTheme.values[(AppTheme.values.indexOf(s.theme) + 1) % AppTheme.values.length];
      case Act.toggleRail:
        setState(() => railOpen = !_railShown(MediaQuery.sizeOf(context).width));
      default:
        timeAct(a); // the time bar's keys (time_bar.dart)
    }
  }

  void showKeys() {
    final l = L.of(context);
    final t = Terms.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.keyboard),
        content: SizedBox(
          width: 520,
          height: 520,
          child: DenseTable(
            columns: [Col(l.shellAction), Col(l.shellKey)],
            rows: [
              for (final a in Act.values) DenseRow([actLabel(l, a), keyLabel(a)]),
              for (final n in vargaKeys) DenseRow(['${l.varga}: D$n ${t.varga(n)}', vargaKeyLabel(n)]),
              for (var i = 0; i < classicViews; i++)
                DenseRow(['${l.view}: ${viewTitle(l, ViewId.values[i])}', viewKeyLabel(i)]),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
      ),
    );
  }

  /// Everything the palette can reach: actions, views, layouts, vargas, options, and every chart in the database.
  List<Command> commands() {
    final l = L.of(context);
    final s = widget.settings;
    final phone = isPhone(context);
    const en = Terms(), sa = Terms(names: Names.sanskrit), hi = Terms(hindi: true);
    // every command also answers to its English and Hindi wording, whatever the UI language
    final le = lookupL(const Locale('en')), lh = lookupL(const Locale('hi'));
    String also(ViewId v) =>
        '${viewTitle(le, v)} ${viewTitle(lh, v)}'
        '${v == ViewId.dasha ? ' ${en.dasha('vimshottari')} ${sa.dasha('vimshottari')} ${hi.dasha('vimshottari')}' : ''}';
    // palette sections; every other act is a view's
    CommandGroup group(Act a) => switch (a) {
      Act.newChart || Act.nowChart || Act.openDb || Act.editChart || Act.closeChart || Act.nextChart || Act.prevChart ||
      Act.report || Act.reopenSession => CommandGroup.charts,
      Act.stepBack || Act.stepFwd || Act.bigStepBack || Act.bigStepFwd || Act.stepSmaller || Act.stepLarger ||
      Act.cursorNow || Act.play || Act.live || Act.goToDate || Act.rectify => CommandGroup.time,
      Act.ayanamsa || Act.node || Act.houses || Act.dashaYear || Act.profile || Act.settings || Act.zoomIn ||
      Act.zoomOut || Act.zoomReset || Act.help || Act.toggleLanguage || Act.toggleNames || Act.theme =>
        CommandGroup.settings,
      _ => CommandGroup.views,
    };
    const charts = CommandGroup.charts, settings = CommandGroup.settings;
    return [
      for (final a in Act.values.where((a) => a != Act.palette && a != Act.escape && actShown(a)))
        Command(actLabel(l, a), () => act(a),
            keys: keyLabel(a), alias: '${actLabel(le, a)} ${actLabel(lh, a)}', group: group(a)),
      if (current != null && s.shows(ProOnly.transitChart)) Command(l.openTransitChart, openTransit, group: charts),
      if (current != null)
        Command(l.sendResend, () => openReport(resend: true), alias: '${le.sendResend} ${lh.sendResend}', group: charts),
      Command(l.frameSetHome, pickHome, group: settings),
      // daily-flow hook: import
      if (s.shows(ProOnly.clients))
        Command(l.flowImportCharts, () => openImport(context, db, engine, s.profileId), group: charts),
      Command(l.dataBackup, () => backupDatabase(context, db), alias: '${le.dataBackup} ${lh.dataBackup}', group: charts),
      Command(l.dataRestore, () async {
        if (await restoreDatabase(context, db)) s.reloaded();
      }, alias: '${le.dataRestore} ${lh.dataRestore}', group: charts),
      Command(l.dataExportCsv, () => exportCsvFile(context, db.list()),
          alias: '${le.dataExportCsv} ${lh.dataExportCsv} csv', group: charts),
      for (final n in s.shows(ProOnly.vargaPages) ? vargaKeys : const <int>[])
        Command(
          '${l.varga}: D$n ${Terms.of(context).varga(n)}',
          () => showVarga(n),
          keys: vargaKeyLabel(n),
          alias: '${en.varga(n)} ${sa.varga(n)} ${hi.varga(n)}',
        ),
      for (final a in _options.keys.where(actShown))
        for (final v in _options[a]!.$2)
          Command(
            '${actLabel(l, a).replaceAll('…', '')}: ${optionLabel(l, v)}',
            () => setOption(a, v),
            alias: '${actLabel(le, a)} ${optionLabel(le, v)} ${actLabel(lh, a)} ${optionLabel(lh, v)} $v',
            group: settings,
          ),
      for (final i in [for (var i = 0; i < classicViews; i++) i, ViewId.explain.index])
        if (s.shows(ViewId.values[i]))
          Command(
            '${l.view}: ${viewTitle(l, ViewId.values[i])}',
            () => phone ? openViewPage(i) : showView(i),
            keys: i < classicViews ? viewKeyLabel(i) : '',
            alias: '${le.view} ${lh.view} ${also(ViewId.values[i])}',
          ),
      if (s.shows(ViewId.kp))
        ...topicCommands(l,
            kp: () => phone ? openViewPage(ViewId.kp.index) : setPreset(Preset.kp),
            dasha: () => phone ? openViewPage(ViewId.dasha.index) : setPreset(Preset.dasha)),
      if (preset != Preset.classic && s.shows(ProOnly.layouts))
        Command('${l.layout}: ${l.shellResetLayout}', resetLayout),
      for (final p in s.shows(ProOnly.calculation) ? builtinProfiles : const <Profile>[])
        Command(
          '${l.defaultProfile}: ${profileName(l, p)}',
          () => s.profileId = p.id,
          alias: '${le.defaultProfile} ${profileName(le, p)} ${lh.defaultProfile} ${profileName(lh, p)}',
          group: settings,
        ),
      for (final th in AppTheme.values)
        Command('${l.theme}: ${_themeName(l, th)}', () => s.theme = th, group: settings),
      for (final m in AppMode.values)
        Command('${l.modeTitle}: ${modeName(l, m)}', () => switchMode(context, s, m),
            alias: '${le.modeTitle} ${modeName(le, m)} ${lh.modeTitle} ${modeName(lh, m)}', group: settings),
      Command('${l.language}: English', () => s.language = 'en', group: settings),
      Command('${l.language}: हिन्दी (Hindi)', () => s.language = 'hi', group: settings),
      for (final c in db.list())
        Command('${l.open}: ${c.name}  ${dmy(naive(c.birthLocal))}  ${placeTextOf(Terms.of(context), c)}',
            () => openChart(c), alias: c.placeName, group: charts),
    ];
  }

  String _themeName(L l, AppTheme t) => switch (t) {
    AppTheme.light => l.themeLight,
    AppTheme.dark => l.themeDark,
    AppTheme.contrast => l.themeContrast,
    AppTheme.system => l.themeSystem,
  };

  void resetLayout() => setState(() {
    saveLayout(db, preset, null);
    _layouts.remove(preset);
  });

  /// Desktop: the view's tab in the Classic layout.
  void showView(int i) => !widget.settings.shows(ViewId.values[i]) ? null : setState(() {
    preset = Preset.classic;
    tab = i;
  });

  final mobile = GlobalKey<MobileShellState>();

  /// Phone: a view as its own page (lib/mobile); it follows the time cursor.
  void openViewPage(int i) => mobile.currentState?.openView(i);

  /// For lib/mobile: change the workspace's state.
  void update(VoidCallback fn) => setState(fn);

  /// The focused chart as the panels and views see it, wired back to the time cursor, the selection and the Inspector.
  @override
  Focused focused(OpenChart c) {
    if (c.rec.kind == 'now' && c.rec.jdUt != jdFromUtc(cursor)) {
      c.rec = nowRecord(_placeOf(c.rec), overrides: c.rec.overrides);
    }
    return Focused(
      c,
      engine,
      cursor,
      onCursor: (t) => setState(() => cursor = t.toUtc()),
      onHit: (f, h) => _hit(h), // the mobile shell shows the Inspector as a sheet
      selected: selected,
      onSelect: select,
      onChanged: () => setState(() {}),
    );
  }

  /// Select a planet, house or dasha period: highlighted in the panels and shown in the Inspector.
  void select(Selection s) => setState(() {
    selected = s;
    inspector = true;
  });

  void _hit(ChartHit h) {
    final p = planetOfAbbr(h.body?.abbr);
    select((planet: p, house: p == null ? h.house : null, dasha: null, varga: h.varga));
  }

  // ------------------------------------------------------------------ layout

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final c = current;
    // switched to सामान्य on a layout it hides: its natal layout
    if (!widget.settings.shows(preset)) preset = Preset.natal;
    if (!widget.settings.shows(ProOnly.layouts)) editing = false;
    // rebuilt when a screen over the workspace closes, so the rail lists what it changed (import,
    // database)
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (onTop && !_onTop) _reload();
    _onTop = onTop;
    return _menuBar(
      WorkspaceKeys(
        focusNode: _keys,
        onAct: act,
        onView: (i) => isPhone(context) ? openViewPage(i) : showView(i),
        onVarga: vargaDigit,
        child: systemBars(
          context,
          present && c != null
              ? PresentView(focused(c), settings: widget.settings, onExit: () => setState(() => present = false))
              : isPhone(context)
              ? MobileShell(key: mobile, ws: this)
              : _desktop(context, w >= wideWidth),
        ),
      ),
    );
  }

  /// macOS: the native menu bar with the main commands and their keys. Keys without a modifier
  /// stay out of it: the menu would take them from text fields.
  Widget _menuBar(Widget child) {
    if (defaultTargetPlatform != TargetPlatform.macOS) return child;
    final l = L.of(context);
    PlatformMenuItem item(Act a, [String? label]) {
      final k = defaultKeys()[a]!.whereType<SingleActivator>().where(
        (k) => k.meta || k.trigger == LogicalKeyboardKey.f11,
      );
      return PlatformMenuItem(label: label ?? actLabel(l, a), shortcut: k.firstOrNull, onSelected: () => act(a));
    }

    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: l.appTitle,
          menus: [
            PlatformMenuItemGroup(
              members: [
                if (PlatformProvidedMenuItem.hasMenu(PlatformProvidedMenuItemType.about))
                  const PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.about),
              ],
            ),
            PlatformMenuItemGroup(members: [item(Act.settings, '${l.settings}…')]),
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.hide),
                PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.hideOtherApplications),
                PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.showAllApplications),
              ],
            ),
            const PlatformMenuItemGroup(members: [PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.quit)]),
          ],
        ),
        PlatformMenu(
          label: l.chart,
          menus: [
            PlatformMenuItemGroup(members: [item(Act.newChart), item(Act.nowChart), item(Act.openDb)]),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: l.flowImportCharts,
                  onSelected: () => openImport(context, db, engine, widget.settings.profileId),
                ),
                item(Act.report),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                item(Act.editChart),
                PlatformMenuItem(label: l.openTransitChart, onSelected: openTransit),
                for (final a in [..._options.keys, Act.profile].where(actShown)) item(a),
                item(Act.closeChart),
              ],
            ),
          ],
        ),
        PlatformMenu(
          label: l.view,
          menus: [
            PlatformMenuItemGroup(
              members: [
                for (var i = 0; i < Preset.values.length; i++)
                  if (actShown(Act.values[Act.presetNatal.index + i]))
                    item(Act.values[Act.presetNatal.index + i], presetLabel(l, Preset.values[i])),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                item(Act.palette),
                item(Act.inspector),
                item(Act.toggleRail),
                item(Act.editLayout),
                item(Act.present),
              ],
            ),
            PlatformMenuItemGroup(members: [item(Act.zoomIn), item(Act.zoomOut), item(Act.zoomReset)]),
            PlatformMenuItemGroup(members: [item(Act.toggleLanguage), item(Act.toggleNames), item(Act.theme)]),
          ],
        ),
        const PlatformMenu(
          label: 'Window',
          menus: [
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.minimizeWindow),
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.zoomWindow),
            PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.toggleFullScreen),
          ],
        ),
        PlatformMenu(label: '?', menus: [item(Act.help)]),
      ],
      child: child,
    );
  }

  Widget _desktop(BuildContext context, bool wide) {
    final l = L.of(context);
    final tok = context.tokens;
    final c = current!;
    final f = focused(c);
    final preview = form != null && form!.original == null;
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _toolbar(l),
        // The Inspector pushes the grid from 1600 px and overlays it below, so the grid never squeezes until text clips
        //; never tabs the grid
        Expanded(
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: preset == Preset.classic ? _classic(l, f) : _grid(l, f)),
                  if (inspector && MediaQuery.sizeOf(context).width >= 1600)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.m, right: Space.m, bottom: Space.m),
                      child: SizedBox(
                        width: 320,
                        child: Inspector(f, basic: widget.settings.basic, onClose: () => setState(() => inspector = false)),
                      ),
                    ),
                ],
              ),
              if (inspector && MediaQuery.sizeOf(context).width < 1600)
                Positioned(
                  top: Space.m,
                  right: Space.m,
                  bottom: Space.m,
                  width: 360,
                  // flat, one strong hairline
                  child: Material(
                    shape: Border.all(color: tok.lineStrong),
                    child: Inspector(f, basic: widget.settings.basic, onClose: () => setState(() => inspector = false)),
                  ),
                ),
            ],
          ),
        ),
        if (widget.settings.shows(ProOnly.timeCursor)) timeBar(l),
      ],
    );
    // the Now chart behind a new form is greyed until the form gives a complete chart
    if (preview && !formValid) content = Opacity(opacity: 0.45, child: IgnorePointer(child: content));
    return Scaffold(
      backgroundColor: tok.canvas,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: form != null
                  ? 300
                  : !_railShown(MediaQuery.sizeOf(context).width)
                  ? 48
                  : wide
                  ? 248
                  : 220,
              child: _rail(l),
            ),
            VerticalDivider(width: 1, color: tok.line),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(l, f, preview: preview),
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(L l, Focused f) => PaneGrid(
    key: ValueKey(preset),
    // सामान्य: a fixed layout, no pickers
    cols: widget.settings.shows(ProOnly.layouts) ? layout(preset) : basicLayout(preset),
    fixed: !widget.settings.shows(ProOnly.layouts),
    editing: editing,
    title: (v) => viewTitle(l, v),
    pane: (v) => pane(
      l,
      v,
      f,
      db,
      compare: () => ComparePane(
        f,
        others: [
          for (final o in open)
            if (o != f.chart && o.rec.kind != 'now') o,
        ],
        focus: focused,
      ),
    ),
    changed: ({save = true}) {
      if (save) saveLayout(db, preset, layout(preset));
      setState(() {});
    },
  );

  /// Classic preset: a fixed column of two charts (Rasi and a chosen varga) that stays
  /// across the tabs, every other view in a tab beside it. The column is as wide as two square charts stacked in the
  /// height allow, so the chart panels are never stretched empty.
  Widget _classic(L l, Focused f) {
    // tab k is ViewId ids[k] (the charts are in the column); सामान्य lists only its views
    // and कुंडली समझें last, in both modes (a pane, not one of the Alt+letter views)
    final ids = [
      for (var i = 1; i < classicViews; i++) if (widget.settings.shows(ViewId.values[i])) i,
      ViewId.explain.index,
    ];
    final all = views(l, db);
    final vs = [
      for (final i in ids)
        i < classicViews ? all[i] : (viewTitle(l, ViewId.explain), (Focused f) => pane(l, ViewId.explain, f, db)),
    ];
    final d9 = widget.settings.shows(ViewId.varga);
    return LayoutBuilder(
      builder: (context, box) {
        // each chart panel: its title, the chart, then the legend and caption (Rasi) or the purpose (the varga is picked
        // with the title's ▾ and ‹ ›: the D-chips would take the chart's room)
        final h = context.tokens.header;
        final side = ((box.maxHeight - 3 * Space.m - 6 * h) / 2).clamp(160.0, box.maxWidth * .42);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.m, Space.m, 0, Space.m),
              child: SizedBox(
                width: side + 2 * Space.m,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  // as tall as their charts need; a taller window leaves canvas below, never an empty panel
                  children: [
                    Flexible(child: SizedBox(height: side + 4 * h, child: ChartPanel(f, d1Only: !d9))),
                    if (d9) ...[
                      const SizedBox(height: Space.m),
                      Flexible(child: SizedBox(height: side + 2 * h, child: VargaPanel(f, chips: false))),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              child: DefaultTabController(
                key: ValueKey(tab),
                length: vs.length,
                initialIndex: math.max(0, ids.indexOf(tab)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [for (final v in vs) Tab(text: v.$1)],
                      onTap: (i) => setState(() => tab = ids[i]),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          for (final v in vs) Padding(padding: const EdgeInsets.all(Space.m), child: v.$2(f)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ------------------------------------------------------------------ chrome

  /// A labelled button; its name and key in the tooltip (no key caps in the chrome, except the
  /// search pill's [cap]).
  Widget _button(
    IconData icon,
    String label,
    Act? a,
    VoidCallback? on, {
    bool selected = false,
    bool iconOnly = false,
    bool cap = false,
    String? tip,
  }) => Tooltip(
    message: tip ?? (a == null ? label : keyTip(label, a)),
    child: OutlinedButton(
      onPressed: on,
      style: iconOnly
          ? null
          : OutlinedButton.styleFrom(
              backgroundColor: selected ? context.tokens.selection : null,
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              visualDensity: VisualDensity.compact,
            ),
      child: iconOnly
          ? Icon(icon, size: 16, semanticLabel: label)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16),
                if (label.isNotEmpty) ...[const SizedBox(width: Space.s), Text(label)],
                if (cap && a != null) KeyCap(keyLabel(a)),
              ],
            ),
    ),
  );

  /// The rail: brand and search; birth data of the focused chart (✎ F2); open charts with derived ones nested;
  /// recent charts; the database and settings. While a form is open the rail holds the form (300 px).
  Widget _rail(L l) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final f = form;
    if (f != null) {
      // a Material, not a ColoredBox: the form's list tiles draw their ink on it
      return Material(
        color: tok.panel,
        child: BirthEntry(
          key: ObjectKey(f.target),
          engine: engine,
          initial: f.original ?? f.template,
          profileId: widget.settings.profileId,
          docked: true,
          suggestPlace: widget.settings.homePlace,
          db: db,
          contacts: widget.settings.shows(ProOnly.clients),
          onChanged: _formChanged,
          onSave: _formSaved,
          onCancel: _formCancelled,
        ),
      );
    }
    Widget head(String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.s, Space.xs),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(text.toUpperCase(), style: tt.labelMedium)),
          ),
          ?trailing,
        ],
      ),
    );
    if (!_railShown(MediaQuery.sizeOf(context).width)) return _railIcons(l);
    // recently opened first, then filled up with the latest saved
    final seen = {for (final o in open) o.rec.id};
    final recent = (_recent ??= [...db.list(recent: true), ...db.list()]).where((c) => seen.add(c.id)).take(8).toList();
    final natal = current?.parent ?? current;
    return ColoredBox(
      color: tok.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.m, Space.m),
            child: Row(
              children: [
                // the practice mark (the practice owns the app; the app name without one)
                Expanded(child: Align(alignment: Alignment.centerLeft, child: PracticeMark(widget.settings, nameLines: 2))),
                _button(
                  Icons.search,
                  l.frameSearch,
                  Act.palette,
                  () => act(Act.palette),
                  cap: true,
                  iconOnly: widget.settings.practiceName.isNotEmpty, // room for the practice's name
                  tip: keyTip(l.commandPalette, Act.palette),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tok.line),
          Expanded(
            child: ListView(
              children: [
                if (natal != null) ...[
                  head(
                    l.frameBirthData,
                    trailing: Tooltip(
                      message: keyTip(l.editChart, Act.editChart),
                      child: TextButton.icon(
                        onPressed: editChart,
                        icon: const Icon(Icons.edit_outlined, size: 14),
                        label: Text(l.edit),
                      ),
                    ),
                  ),
                  _birthData(l, natal.rec),
                ],
                head(
                  l.openCharts,
                  trailing: IconButton(
                    tooltip: keyTip(l.newChart, Act.newChart),
                    visualDensity: VisualDensity.compact,
                    onPressed: newChart,
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ),
                for (final (i, o) in open.indexed) _chartItem(l, i, o),
                if (recent.isNotEmpty) head(l.frameRecent),
                for (final r in recent)
                  InkWell(
                    hoverColor: tok.hover,
                    onTap: () => openChart(r),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, style: tt.bodyMedium),
                          Text(_shortDate(r.birthLocal), style: tt.labelSmall),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: tok.line),
          if (widget.settings.nameIn(context) case final n when n.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.m, 0),
              child: Text(
                [n, widget.settings.titleIn(context)].where((x) => x.isNotEmpty).join(' · '),
                style: tt.labelSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.xs),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Tooltip(
                  message: keyTip(l.chartDatabase, Act.openDb),
                  child: TextButton.icon(
                    onPressed: openDatabase,
                    icon: const Icon(Icons.folder_open_outlined, size: 16),
                    label: Text(l.chartDatabase),
                  ),
                ),
                TextButton(
                  onPressed: openSettings,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.settings_outlined, size: 16),
                      const SizedBox(width: Space.s),
                      Text(l.settings),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The rail collapsed to 48 px: ⌘B, search, new chart, edit, the open charts by initials, the
  /// database and settings; each with its name and key in a tooltip.
  Widget _railIcons(L l) {
    final tok = context.tokens;
    Widget btn(IconData i, String tip, VoidCallback on, [Act? a]) => IconButton(
      tooltip: a == null ? tip : keyTip(tip, a),
      onPressed: on,
      icon: Icon(i, size: 20),
      visualDensity: VisualDensity.compact,
    );
    return Material(
      color: tok.canvas,
      child: Column(
        children: [
          const SizedBox(height: Space.s),
          if (widget.settings.nameIn(context) case final n when n.isNotEmpty)
            Tooltip(
              message: n,
              child: Padding(padding: const EdgeInsets.all(Space.s), child: PracticeLogo(widget.settings, size: 28)),
            ),
          btn(Icons.menu, l.shellToggleRail, () => act(Act.toggleRail), Act.toggleRail),
          btn(Icons.search, l.commandPalette, () => act(Act.palette), Act.palette),
          btn(Icons.add, l.newChart, newChart, Act.newChart),
          btn(Icons.edit_outlined, l.editChart, editChart, Act.editChart),
          Divider(height: Space.l, indent: Space.m, endIndent: Space.m, color: tok.line),
          Expanded(
            child: ListView(
              children: [
                for (final (i, o) in open.indexed)
                  Tooltip(
                    message: o.parent != null ? o.rec.name : chartName(l, o.rec),
                    child: InkWell(
                      onTap: () => setState(() {
                        focus = i;
                        selected = null;
                      }),
                      // a 32 px avatar with the initials; an icon for the Now and derived charts
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: i == focus
                            ? BoxDecoration(
                                border: Border(left: BorderSide(color: tok.accent, width: 3)),
                              )
                            : null,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: i == focus ? tok.selection : tok.sunken,
                          foregroundColor: i == focus ? tok.accent : tok.muted,
                          child: o.parent != null || o.rec.kind == 'now'
                              ? Icon(o.parent != null ? Icons.public : Icons.schedule, size: 16)
                              : Text(
                                  initials(o.rec.name),
                                  style: Theme.of(context).textTheme.labelMedium!.copyWith(
                                    color: i == focus ? tok.accent : tok.text,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: tok.line),
          btn(Icons.folder_open_outlined, l.chartDatabase, openDatabase, Act.openDb),
          btn(Icons.settings_outlined, l.settings, openSettings),
          const SizedBox(height: Space.s),
        ],
      ),
    );
  }

  /// "AV" for Asha Verma: the client avatar's initials (first and last word).
  static String initials(String name) => ClientAvatar.initials(name); // one rule app-wide

  /// 21/07/1990 (the rail's short date; R4 owns the app-wide date format).
  static String _shortDate(String local) => dmy(naive(local));

  /// The focused chart's birth data, read-only: edit with F2.
  Widget _birthData(L l, ChartRecord r) {
    final tt = Theme.of(context).textTheme;
    final t = Terms.of(context);
    final d = naive(r.birthLocal); // lenient: imports may lack the seconds or carry a zone
    final sex = switch (r.sex) {
      'm' => l.male,
      'f' => l.female,
      _ => null,
    };
    final lines = [
      '${dmy(d)} · ${weekday(t, d)}',
      '${hhmm(d, seconds: d.second != 0)} ${zoneAbbr('${r.tzChoice?['label'] ?? r.tzZone}', r.utcOffsetS)}',
      placeTextOf(t, r),
      [latLonDm(r.lat, r.lon), if (r.accuracy != null) '${l.accuracy} ${accuracyText(l, r)}'].join(' · '),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text([chartName(l, r), ?sex].join(' · '), style: tt.titleSmall),
          for (final s in lines) Text(s, style: tt.bodySmall),
          if (r.kind == 'now' && widget.settings.homePlace == null)
            TextButton(onPressed: pickHome, child: Text(l.frameSetHome)),
        ],
      ),
    );
  }

  /// One open chart in the rail: name, date and running dasha; a derived chart nested under its natal chart.
  Widget _chartItem(L l, int i, OpenChart o) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final derived = o.parent != null;
    final on = i == focus;
    final d = derived ? null : focused(o).view?.dasha;
    final dasha = d == null ? null : dashaChain([for (final p in d) p.lord], Terms.of(context));
    return Padding(
      padding: EdgeInsets.only(left: derived ? Space.xxl : Space.s, right: Space.s, bottom: Space.xs),
      child: Material(
        color: on ? tok.panel : tok.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          side: on ? BorderSide(color: tok.line) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: tok.hover,
          onTap: () => setState(() {
            focus = i;
            selected = null;
          }),
          child: Container(
            decoration: on
                ? BoxDecoration(
                    border: Border(left: BorderSide(color: tok.accent, width: 3)),
                  )
                : null,
            padding: EdgeInsets.only(left: on ? Space.m - 3 : Space.m, top: Space.s, bottom: Space.s),
            child: Row(
              children: [
                if (derived)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.s),
                    child: Text('↳', semanticsLabel: l.derivedChart, style: tt.bodyMedium),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chartName(l, o.rec),
                        style: tt.labelLarge!.copyWith(fontWeight: on ? FontWeight.w600 : FontWeight.normal),
                      ),
                      Text(
                        derived
                            ? l.followsCursor
                            : [_shortDate(o.rec.birthLocal), if (dasha?.isNotEmpty ?? false) dasha].join(' · '),
                        style: tt.labelSmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: keyTip(l.closeChart, Act.closeChart),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close, size: 14, color: tok.muted),
                  onPressed: () => setState(() {
                    focus = i;
                    closeChart();
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A header chip: the setting's value only, its name, key and [lock] reason in the tooltip and
  /// Semantics. [lock]: a view on screen computes with a fixed value of this setting (KP; the Lahiri views, which
  /// say so here instead of in a banner).
  Widget _chip(StripItem i, {String? lock}) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      side: BorderSide(color: t.lineStrong),
      borderRadius: BorderRadius.circular(Radii.control),
    );
    return Tooltip(
      message: [
        i.label,
        if (i.modified) L.of(context).frameChangedHere,
        ?lock,
        if (i.shortcut?.isNotEmpty ?? false) i.shortcut!,
      ].join('  ·  '),
      child: Semantics(
        label: i.label,
        child: Material(
          key: i.anchor,
          color: t.panel,
          shape: shape,
          child: InkWell(
            onTap: i.onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: t.touch ? 48 : 24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i.modified)
                      Padding(
                        padding: const EdgeInsets.only(right: Space.s),
                        child: Text('●', style: tt.labelSmall!.copyWith(color: t.fg(Tone.warn))),
                      ),
                    if (lock != null)
                      Padding(
                        padding: const EdgeInsets.only(right: Space.s),
                        child: Icon(Icons.lock_outline, size: 12, color: t.muted),
                      ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: i.value,
                            style: tt.bodySmall!.copyWith(color: t.text, fontWeight: FontWeight.w600),
                          ),
                          if (i.onTap != null) TextSpan(text: ' ▾', style: tt.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The views that count houses by whole sign whatever the chart's house system (they follow its ayanamsa and node).
  static const _wholeSignViews = {ViewId.vargas, ViewId.strength, ViewId.ashtakavarga, ViewId.jaimini, ViewId.yogas};
  static const _wholeSignFixed = {Act.houses: 'whole_sign'};

  /// The views on screen: the preset's panes; in Classic its chart column and the open tab.
  Set<ViewId> get _onScreen => preset == Preset.classic
      ? {ViewId.chart, if (tab > 0 && tab < ViewId.values.length) ViewId.values[tab]}
      : {for (final c in layout(preset)) ...c.views};

  /// Settings the whole screen ([on]) fixes: their chips show the fixed value, locked, and their keys do nothing.
  Map<Act, String> _lockedBy(Set<ViewId> on, bool kp) => kp
      ? _kpFixed
      : on.isNotEmpty && on.every(_wholeSignViews.contains)
      ? _wholeSignFixed
      : const {};
  Map<Act, String> get _locked => _lockedBy(_onScreen, _kpShown);

  /// The settings chips: value, one key each, a dot when changed for this chart.
  /// [phone]: one sideways-scrolling line, choices in a sheet; [shown]: the views on the phone's screen.
  /// Desktop: one line; the chips that do not fit go into a "More" chip. The chips follow the
  /// view: on KP they show KP's values and profile, locked; beside a whole-sign view the houses chip
  /// carries a lock when its value is not whole sign.
  Widget settingsChips(Focused f, {bool phone = false, Set<ViewId>? shown, Widget? lead}) {
    final l = L.of(context);
    final p = f.profile;
    final base = profileById(p.id).options;
    final on = shown ?? (phone ? const <ViewId>{} : _onScreen);
    final kpOn = shown?.contains(ViewId.kp) ?? _kpShown;
    final locked = _lockedBy(on, kpOn);
    final wholeSign = !kpOn && on.any(_wholeSignViews.contains);
    final why = kpOn ? l.shellKpFixed : l.uxBWholeSignViews;
    // a value alone must read as one: "Mean ☊", "Whole sign" (the captions keep "mean ☊ · whole sign")
    String cap(String v) => v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);
    (StripItem, String?) item(Act a, String label, String key, [String extra = '']) {
      final v = p.options[key]!, fixed = locked[a], ignored = wholeSign ? _wholeSignFixed[a] : null;
      if (fixed != null) {
        // never the chart's ayanamsa degrees beside the fixed one's name
        final x = key == 'ayanamsa' ? '' : extra;
        return (StripItem(label, '${cap(optionLabel(l, fixed))}$x', anchor: phone ? null : _anchors[a]), why);
      }
      return (
        StripItem(
          label,
          // the year as a word ("Saura"), its day count in the picker
          '${key == 'year' ? yearLabel(l, v) : cap(optionLabel(l, v))}$extra',
          modified: base[key] != v,
          shortcut: keyLabel(a),
          onTap: form != null ? null : () => pickOption(a),
          anchor: phone ? null : _anchors[a],
        ),
        ignored != null && '$v' != ignored ? why : null,
      );
    }

    final items = [
      item(Act.ayanamsa, l.ayanamsa, 'ayanamsa', f.view == null ? '' : ' ${dms(f.view!.ayanamsa, seconds: false)}'),
      item(Act.node, l.node, 'node', ' ☊'),
      item(Act.houses, l.houses, 'houses'),
      item(Act.dashaYear, l.frameYear, 'year'),
      // the chart style is a display option: in ⚙ and its keys, not a calculation chip
      kpOn
          ? (StripItem(l.profile, profileName(l, profileById('kp')), anchor: phone ? null : _anchors[Act.profile]), why)
          : (
              StripItem(
                l.profile,
                profileName(l, p),
                shortcut: keyLabel(Act.profile),
                onTap: form != null ? null : pickProfile,
                anchor: phone ? null : _anchors[Act.profile],
              ),
              null,
            ),
    ];
    Widget strip(List<(StripItem, String?)> chips) {
      final children = [?lead, for (final (i, lock) in chips) _chip(i, lock: lock)];
      return Semantics(
        container: true,
        label: l.settingsLine,
        child: phone
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                child: Row(spacing: Space.s, children: children),
              )
            : Wrap(
                spacing: Space.s,
                runSpacing: Space.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: children,
              ),
      );
    }

    if (phone) return strip(items);
    return LayoutBuilder(
      builder: (context, c) {
        final tt = Theme.of(context).textTheme;
        final scaler = MediaQuery.textScalerOf(context);
        double width(InlineSpan s) =>
            (TextPainter(text: s, textDirection: TextDirection.ltr, textScaler: scaler)..layout()).width;
        // a chip as _chip draws it: padding, the dot, the lock, "value ▾", and the gap after it
        double chip((StripItem, String?) x) =>
            width(
              TextSpan(
                children: [
                  TextSpan(
                    text: x.$1.value,
                    style: tt.bodySmall!.copyWith(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' ▾', style: tt.labelSmall),
                ],
              ),
            ) +
            2 * Space.m +
            (x.$1.modified ? 16 : 0) +
            (x.$2 != null ? 16 : 0) +
            Space.s +
            2;
        var room =
            c.maxWidth -
            (lead == null
                ? 0
                : width(TextSpan(text: RunningDashaLine.text(context, f), style: tt.labelLarge)) + Space.s);
        final more = (StripItem(l.more, '${l.more} +${items.length}'), null);
        final shown = <(StripItem, String?)>[];
        for (final (k, i) in items.indexed) {
          if (chip(i) + (k < items.length - 1 ? chip(more) : 0) > room) break;
          room -= chip(i);
          shown.add(i);
        }
        final rest = items.sublist(shown.length);
        return strip([
          ...shown,
          if (rest.isNotEmpty)
            (
              StripItem(
                l.more,
                '${l.more} +${rest.length}',
                anchor: _moreKey,
                onTap: () async {
                  final k = await _choose(Act.profile, l.more, {
                    for (final (k, (i, _)) in rest.indexed) '$k': '${i.label} ${i.value}',
                  }, '');
                  if (k != null) rest[int.parse(k)].$1.onTap?.call();
                },
              ),
              null,
            ),
        ]);
      },
    );
  }

  /// Chart header. Line 1: name, sex and accuracy, and the birth line when the rail does not show it.
  /// Line 2: the running dasha and the settings chips. Right: Edit, Transit, Report, Present, ⚙.
  /// Below 860 px of window height all of it is one row, the birth line in the name's tooltip (room for the
  /// panels' bottom row).
  Widget _header(L l, Focused f, {bool preview = false}) {
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final r = f.natal.rec;
    final derived = f.chart.parent != null;
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 860;
    final sex = switch (r.sex) {
      'm' => l.male,
      'f' => l.female,
      _ => null,
    };
    final line = derived
        ? [l.followsCursor, zoned(atHome(cursor)), placeTextOf(Terms.of(context), r)]
        : [birthText(r, weekday: Terms.of(context)), placeTextOf(Terms.of(context), r), latLonDm(r.lat, r.lon)];
    final birthInRail = !derived && _railShown(size.width);
    final name = Tooltip(
      message: [...line, if (!derived && r.accuracy != null) '${l.accuracy} ${accuracyText(l, r)}'].join('  ·  '),
      child: Text(chartName(l, f.rec), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
    );
    final dashaLine = f.natal.view?.dasha.isNotEmpty ?? false ? RunningDashaLine(f.natal) : null;
    // सामान्य: the running dasha in words, no calculation chips
    final chips = widget.settings.shows(ProOnly.calculation)
        ? settingsChips(f, lead: dashaLine)
        : Align(alignment: AlignmentDirectional.centerStart, child: dashaLine);
    Widget buttons(bool icons) => Row(
      spacing: Space.s,
      children: [
        _button(Icons.edit_outlined, l.edit, Act.editChart, editChart, iconOnly: icons),
        if (widget.settings.shows(ProOnly.transitChart))
          _button(Icons.public, l.transit, null, openTransit, iconOnly: icons, tip: l.openTransitChart),
        // the report is the deliverable for every client: filled and labelled, also where the others are icons
        Tooltip(
          message: keyTip(l.flowReport, Act.report),
          child: FilledButton.tonalIcon(
            key: const ValueKey('reportAction'),
            onPressed: openReport,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: Text(l.flowReport),
          ),
        ),
        _button(Icons.slideshow_outlined, l.shellPresent, Act.present, () => act(Act.present), iconOnly: icons),
        _settingsMenu(l),
      ],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.m, Space.s),
      decoration: BoxDecoration(
        color: tok.panel,
        border: Border(bottom: BorderSide(color: tok.line)),
      ),
      child: compact
          ? Row(
              spacing: Space.m,
              children: [
                Flexible(
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220), child: name),
                ),
                if (preview) StatusTag(l.framePreview, tone: Tone.warn),
                Expanded(flex: 4, child: chips),
                buttons(true),
              ],
            )
          // two lines at most: line 1 never wraps (the birth line ellipsizes), line 2
          // overflows into "More"
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final narrow = box.maxWidth < 760; // tablet portrait with the form docked: icons
                    return Row(
                      spacing: Space.m,
                      children: [
                        Expanded(
                          child: Row(
                            spacing: Space.m,
                            children: [
                              Flexible(
                                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 280), child: name),
                              ),
                              // narrow (tablet portrait, form docked): sex and grade stay in the rail, so line 1
                              // never overflows
                              if (sex != null && !derived && !narrow)
                                Text(sex, style: tt.bodySmall!.copyWith(color: tok.muted)),
                              if (!birthInRail)
                                Flexible(
                                  child: Text(
                                    line.join('  ·  '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.bodySmall!.copyWith(color: tok.muted),
                                  ),
                                ),
                              if (!derived && r.accuracy != null && !narrow)
                                Tooltip(
                                  message: l.shellGradeHint,
                                  child: StatusTag(
                                    '${l.accuracy} ${accuracyText(l, r)}',
                                    tone: switch (r.accuracy) {
                                      'AA' || 'A' => Tone.good,
                                      'B' => Tone.neutral,
                                      _ => Tone.warn,
                                    },
                                  ),
                                ),
                              if (preview) StatusTag(l.framePreview, tone: Tone.warn),
                            ],
                          ),
                        ),
                        buttons(narrow),
                      ],
                    );
                  },
                ),
                const SizedBox(height: Space.xs),
                chips,
              ],
            ),
    );
  }

  /// ⚙: language, names, theme and the home place, out of the rail; Settings for everything else.
  Widget _settingsMenu(L l) {
    final s = widget.settings;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    Widget check(bool on) => SizedBox(width: 20, child: on ? const Icon(Icons.check, size: 16) : null);
    MenuItemButton choice(String label, bool on, VoidCallback set, [Act? a]) => MenuItemButton(
      leadingIcon: check(on),
      trailingIcon: a == null ? null : KeyCap(keyLabel(a)),
      onPressed: set,
      child: Text(label),
    );
    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.xs),
      child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.labelMedium),
    );
    return MenuAnchor(
      menuChildren: [
        group(l.modeTitle),
        for (final m in AppMode.values) choice(modeName(l, m), s.mode == m, () => switchMode(context, s, m)),
        group(l.language),
        choice('English', !hindi, () => s.language = 'en', Act.toggleLanguage),
        choice('हिन्दी', hindi, () => s.language = 'hi'),
        if (!hindi) ...[
          group(l.names),
          for (final n in Names.values)
            choice(
              Terms(names: n).planet('jupiter'),
              s.names == n,
              () => s.names = n,
              n == Names.english ? Act.toggleNames : null,
            ),
        ],
        // the chart style is a display option, not a header chip
        group(l.chartStyle),
        for (final st in ChartStyle.values)
          choice(
            _styleName(l, st),
            current?.style == st,
            () => setState(() => current?.style = st),
            Act.values[Act.styleNorth.index + st.index],
          ),
        group(l.theme),
        for (final th in AppTheme.values)
          choice(_themeName(l, th), s.theme == th, () => s.theme = th, th == AppTheme.light ? Act.theme : null),
        const Divider(height: Space.m),
        MenuItemButton(
          leadingIcon: const Icon(Icons.home_outlined, size: 16),
          onPressed: pickHome,
          child: Text(l.frameSetHome),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.keyboard_outlined, size: 16),
          trailingIcon: KeyCap(keyLabel(Act.help)),
          onPressed: showKeys,
          child: Text(l.keyboard),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.settings_outlined, size: 16),
          trailingIcon: KeyCap(keyLabel(Act.settings)),
          onPressed: openSettings,
          child: Text('${l.settings}…'),
        ),
      ],
      builder: (_, m, _) =>
          _button(Icons.settings_outlined, l.frameDisplay, null, () => m.isOpen ? m.close() : m.open(), iconOnly: true),
    );
  }

  /// Layout presets; Layout and Inspector as labelled buttons.
  Widget _toolbar(L l) {
    final tok = context.tokens;
    final presets = Preset.values.where(widget.settings.shows).toList();
    return Container(
      decoration: BoxDecoration(
        color: tok.panel,
        border: Border(bottom: BorderSide(color: tok.line)),
      ),
      padding: const EdgeInsets.only(right: Space.m),
      child: Row(
        children: [
          Expanded(
            child: DefaultTabController(
              key: ValueKey((preset, presets.length)),
              length: presets.length,
              initialIndex: math.max(0, presets.indexOf(preset)),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerHeight: 0,
                onTap: (i) => setPreset(presets[i]),
                tabs: [
                  for (final p in presets)
                    Tooltip(
                      message: keyTip(presetLabel(l, p), Act.values[Act.presetNatal.index + p.index]),
                      child: Tab(text: presetLabel(l, p), height: 36),
                    ),
                ],
              ),
            ),
          ),
          if (editing) ...[
            PopupMenuButton<ViewId>(
              tooltip: l.shellAddPane,
              onSelected: (v) => setState(() {
                layout(preset).add(PaneCol([v], 3));
                saveLayout(db, preset, layout(preset));
              }),
              itemBuilder: (_) => [
                for (final v in ViewId.values)
                  PopupMenuItem(value: v, height: tok.control, child: Text(viewTitle(l, v))),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.m),
                child: Row(
                  children: [
                    const Icon(Icons.add, size: 18),
                    const SizedBox(width: Space.s),
                    Text(l.shellAddPane),
                  ],
                ),
              ),
            ),
            TextButton(onPressed: resetLayout, child: Text(l.shellResetLayout)),
            FilledButton(onPressed: () => setState(() => editing = false), child: Text(l.shellDone)),
            const SizedBox(width: Space.s),
          ] else if (preset != Preset.classic && widget.settings.shows(ProOnly.layouts))
            _button(Icons.dashboard_customize_outlined, l.frameLayoutButton, Act.editLayout, () => act(Act.editLayout)),
          const SizedBox(width: Space.s),
          _button(Icons.info_outline, l.shellInspector, Act.inspector, () => act(Act.inspector), selected: inspector),
        ],
      ),
    );
  }
}
