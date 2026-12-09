import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/profiles.dart';
import '../shell/command_palette.dart' show KeyCap;
import '../shell/format.dart' hide dms;
import '../shell/panels.dart' show Focused, OpenChart;
import '../shell/shortcuts.dart';
import '../ui/ui.dart';
import 'form_row.dart';

const _monthNames = ['january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', 'september',
  'october', 'november', 'december'];

/// "jan", "Sept", "August" -> 1..12; 0 if not a month.
int _month(String w) {
  final s = w.toLowerCase();
  return s.length < 3 ? 0 : _monthNames.indexWhere((m) => m.startsWith(s)) + 1;
}

/// "1984-03-12", "1984/03/12", "12-03-1984", "12/03/1984", "12.03.1984", "12 Mar 1984", "12-mar-1984",
/// "March 12, 1984" -> date (numeric day-month order is Indian: day first); null if not a real date.
DateTime? parseDate(String s) {
  final t = s.trim().replaceAll(',', ' ');
  final ymd = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$').firstMatch(t);
  final dmy = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$').firstMatch(t);
  final dMonY = RegExp(r'^(\d{1,2})[\s\-/.]+([a-z]+)\.?[\s\-/.]+(\d{4})$', caseSensitive: false).firstMatch(t);
  final monDY = RegExp(r'^([a-z]+)\.?\s+(\d{1,2})(?:st|nd|rd|th)?\s+(\d{4})$', caseSensitive: false).firstMatch(t);
  final (y, m, d) = ymd != null
      ? (int.parse(ymd[1]!), int.parse(ymd[2]!), int.parse(ymd[3]!))
      : dmy != null
          ? (int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!))
          : dMonY != null
              ? (int.parse(dMonY[3]!), _month(dMonY[2]!), int.parse(dMonY[1]!))
              : monDY != null
                  ? (int.parse(monDY[3]!), _month(monDY[1]!), int.parse(monDY[2]!))
                  : (0, 0, 0);
  final r = DateTime.utc(y, m, d);
  return y > 0 && m > 0 && r.month == m && r.day == d ? r : null;
}

/// "06:40", "06:40:15", "6.40", "6:40 pm", "12:05am", "6 pm" -> (h, m, s) on the 24 h clock; null if invalid.
(int, int, int)? parseTime(String s) {
  final m = RegExp(r'^(\d{1,2})(?:[:.](\d{2})(?:[:.](\d{2}))?)?\s*(?:([ap])\.?\s*m?\.?)?$', caseSensitive: false)
      .firstMatch(s.trim());
  if (m == null || (m[2] == null && m[4] == null)) return null; // a bare hour only with am/pm
  var h = int.parse(m[1]!);
  final mi = int.parse(m[2] ?? '0'), sec = int.parse(m[3] ?? '0');
  final ap = m[4]?.toLowerCase();
  if (ap != null) {
    if (h < 1 || h > 12) return null;
    h = h % 12 + (ap == 'p' ? 12 : 0);
  }
  return h < 24 && mi < 60 && sec < 60 ? (h, mi, sec) : null;
}

/// Quick entry (research 3.5): "Ramesh Kumar 12 Mar 1984 6:40 pm Pune" -> (name, date, time, place); name and place
/// may be empty. Null unless a date directly followed by a time is found.
(String, DateTime, (int, int, int), String)? parseQuickLine(String s) {
  final w = s.trim().split(RegExp(r'\s+'));
  for (var j = 0; j < w.length; j++) {
    for (var i = j + 1; i <= w.length && i <= j + 4; i++) {
      final date = parseDate(w.sublist(j, i).join(' '));
      if (date == null) continue;
      for (final k in [2, 1]) {
        final t = i + k <= w.length ? parseTime(w.sublist(i, i + k).join(' ')) : null;
        if (t != null) return (w.sublist(0, j).join(' '), date, t, w.sublist(i + k).join(' '));
      }
    }
  }
  return null;
}

const accuracies = ['AA', 'A', 'B', 'C', 'DD'];

/// The weekday of a date in the UI language ("Saturday", "शनिवार").
String weekday(Terms t, DateTime d) => t.vara(const ['soma', 'mangala', 'budha', 'guru', 'sukra', 'sani', 'ravi'][d.weekday - 1]);

/// New / edit birth data as a full-screen page (phone, and the chart database). Returns the chart to save, or null.
/// The desktop workspace docks the same form in its rail instead.
Future<ChartRecord?> showBirthEntry(BuildContext context, Engine engine,
        {ChartRecord? initial, required String profileId, bool now = false, Place? suggestPlace}) =>
    Navigator.of(context).push<ChartRecord>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BirthEntry(engine: engine, initial: initial, profileId: profileId, now: now, suggestPlace: suggestPlace),
    ));

class BirthEntry extends StatefulWidget {
  const BirthEntry({super.key, required this.engine, this.initial, required this.profileId, this.now = false,
      this.docked = false, this.onChanged, this.onSave, this.onCancel, this.suggestPlace});
  final Engine engine;

  /// The chart to edit; a Now chart (kind 'now') starts a new chart from its moment and place.
  final ChartRecord? initial;
  final String profileId;
  final bool now;

  /// Docked in the workspace rail: narrow, and the workspace behind is the live preview.
  final bool docked;

  /// Every change that gives a complete chart (null while incomplete): the workspace recomputes its panels.
  final ValueChanged<ChartRecord?>? onChanged;

  /// Save and Cancel; without them the form closes its page with the chart or null.
  final ValueChanged<ChartRecord>? onSave;
  final VoidCallback? onCancel;

  /// Offered as a one-tap chip for a new chart when no place was used yet this session (the home place). Nothing is
  /// pre-filled silently.
  final Place? suggestPlace;

  @override
  State<BirthEntry> createState() => _BirthEntryState();
}

class _BirthEntryState extends State<BirthEntry> {
  final _name = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _unc = TextEditingController();
  final _place = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  final _offset = TextEditingController();
  final _folder = TextEditingController();
  final _tags = TextEditingController();
  final _notes = TextEditingController();
  final _nameFocus = FocusNode();
  String? _sex, _accuracy;
  String _kind = 'natal';
  late String _profile = widget.profileId;
  List<Place> _hits = [];
  int _hit = 0;
  Place? _picked;
  bool _manual = false, _more = false;
  ToUt? _ut;
  String? _utError;
  int? _choice; // index into _readings
  Map<String, Object?>? _wantChoice; // the saved reading, to preselect when editing
  final _quick = TextEditingController();
  bool _quickBad = false, _tried = false;

  /// The place of the last chart saved in this session: offered as a chip on the next new chart (research 3.5).
  static Place? _lastPlace;

  Engine get e => widget.engine;

  /// A new chart keeps one id while it is typed, so the panels behind follow it.
  final _newId = newId();

  /// The chart being edited, if any (a Now chart is a template for a new one).
  ChartRecord? get _old => widget.initial?.kind == 'now' ? null : widget.initial;

  @override
  void initState() {
    super.initState();
    _manual = !e.atlasReady;
    final c = widget.initial;
    if (c != null) {
      _name.text = c.kind == 'now' ? '' : c.name;
      _sex = c.sex;
      _kind = c.kind == 'now' ? 'horary' : c.kind;
      _date.text = dmy(naive(c.birthLocal));
      _time.text = hhmm(naive(c.birthLocal), seconds: naive(c.birthLocal).second != 0);
      _accuracy = c.accuracy;
      _unc.text = c.uncertaintyMin?.toString() ?? '';
      _profile = c.profileId;
      _folder.text = c.folder ?? '';
      _tags.text = c.tags.join(', ');
      _notes.text = c.notes ?? '';
      _wantChoice = c.tzChoice;
      final src = c.tzChoice?['source_rule'] as String? ?? '';
      if (src.startsWith('manual')) {
        _manual = true;
        _lat.text = '${c.lat}';
        _lon.text = '${c.lon}';
        _offset.text = src == 'manual:LMT' ? 'LMT' : offset(c.utcOffsetS);
        _place.text = c.placeName;
      } else {
        _picked = Place(id: c.placeId ?? 0, name: c.placeName.split(',').first, admin1: c.admin1, country: c.country,
            lat: c.lat, lon: c.lon, population: 0, tz: c.tzZone);
        _place.text = c.placeName;
      }
      _resolve();
    }
    if (widget.now) _setNow();
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    super.dispose();
  }

  /// Current moment as the clock at the chosen place reads it (device clock if no place yet).
  void _setNow() {
    var t = DateTime.now();
    final p = _placeOrNull();
    if (p != null && !_manual) {
      try {
        t = fromNaive(e.toLocal(naiveSeconds(DateTime.now().toUtc()), p).local.toInt());
      } catch (_) {}
    }
    _date.text = dmy(t);
    _time.text = hhmm(t);
    _kind = 'horary';
    if (_name.text.isEmpty) _name.text = 'Horary ${dateTime(t)}'; // stored data, set in initState
    _resolve();
  }

  Place? _placeOrNull() {
    if (!_manual) return _picked;
    final lat = double.tryParse(_lat.text), lon = double.tryParse(_lon.text);
    if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) return null;
    return Place(id: 0, name: _place.text.trim().isEmpty ? '$lat, $lon' : _place.text.trim(), lat: lat, lon: lon,
        population: 0, tz: 'Etc/UTC');
  }

  DateTime? get _local {
    final d = parseDate(_date.text), t = parseTime(_time.text);
    return d == null || t == null ? null : DateTime.utc(d.year, d.month, d.day, t.$1, t.$2, t.$3);
  }

  List<Reading> get _readings => [?_ut?.chosen, ...?_ut?.alternatives];

  /// The engine's reading of the typed clock time at the place: zone, offset, warnings, alternatives.
  void _resolve() {
    final p = _placeOrNull(), t = _local;
    setState(() {
      _ut = null;
      _utError = null;
      _choice = null;
      if (p == null || t == null) return;
      try {
        final manual = _manual ? _offset.text.trim() : null;
        if (manual != null && manual.isEmpty) return;
        _ut = e.toUt(naiveSeconds(t), p, manual: manual);
        final rs = _readings;
        final want = _wantChoice;
        final i = want == null
            ? -1
            : rs.indexWhere((r) => r.offset.toInt() == want['offset'] && r.sourceRule == want['source_rule']);
        // the engine's recommended reading is preselected, except when the clock time is ambiguous or never existed
        _choice = i >= 0 ? i : (_ut!.chosen != null ? 0 : null);
      } catch (err) {
        _utError = '$err';
      }
    });
    _emit();
  }

  /// Tells the workspace the chart as typed so far, after this frame (it rebuilds its panels from it).
  void _emit() {
    if (widget.onChanged == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged!(_record(L.of(context)));
    });
  }

  void _search(String q) {
    setState(() {
      _picked = null;
      _hit = 0;
      try {
        _hits = q.trim().length < 2 ? [] : e.search(q);
      } catch (err) {
        _hits = [];
        _utError = '$err';
      }
    });
    _resolve();
  }

  void _pick(Place p) {
    _picked = p;
    _place.text = placeLabel(p, hindi: Terms.of(context).hindi); // shown; the record keeps [_placeLabel]
    _hits = [];
    _resolve();
  }

  String _placeLabel(Place p) => [p.name, ?p.admin1, ?p.country].join(', ');

  /// Fills name, date, time and place from one typed or pasted line; the top atlas hit is picked.
  void _quickFill(String s) {
    final q = parseQuickLine(s);
    setState(() => _quickBad = q == null);
    if (q == null) return;
    final (name, d, (h, m, sec), place) = q;
    if (name.isNotEmpty) _name.text = name;
    _date.text = dmy(d);
    _time.text = '${two(h)}:${two(m)}${sec == 0 ? '' : ':${two(sec)}'}';
    if (place.isNotEmpty) {
      _place.text = place;
      if (!_manual) {
        _search(place);
        if (_hits.isNotEmpty) _pick(_hits.first);
      }
    }
    _resolve();
  }

  String? _uncError(L l) {
    final u = _unc.text.trim();
    final n = int.tryParse(u);
    return u.isEmpty || (n != null && n >= 0 && n <= 1440) ? null : l.flowUncertaintyInvalid;
  }

  /// What still blocks saving, by field label.
  List<String> _missing(L l) => [
        if (_name.text.trim().isEmpty) l.name,
        if (_local == null) l.dateTime,
        if (_placeOrNull() == null) l.place,
        if (_choice == null) l.timeZone,
        if (_uncError(l) != null) l.uncertaintyMin,
      ];

  /// The chart as typed: null until date, time, place and the zone reading are complete (the name may be empty).
  ChartRecord? _record(L l) {
    final p = _placeOrNull(), t = _local, c = _choice;
    if (p == null || t == null || c == null) return null;
    final r = _readings[c];
    final old = _old;
    return ChartRecord(
      id: old?.id ?? _newId,
      created: old?.created,
      kind: _kind,
      name: _name.text.trim().isEmpty ? l.frameUntitled : _name.text.trim(),
      sex: _sex,
      birthLocal: '${ymd(t)}T${two(t.hour)}:${two(t.minute)}:${two(t.second)}',
      placeName: _manual ? p.name : _placeLabel(p),
      placeId: p.id == 0 ? null : p.id,
      lat: p.lat,
      lon: p.lon,
      country: p.country,
      admin1: p.admin1,
      tzZone: _manual ? 'manual' : p.tz,
      tzChoice: {'label': r.zoneName, 'source_rule': r.sourceRule, 'offset': r.offset.toInt()},
      utcOffsetS: r.offset.toInt(),
      jdUt: r.jdUt,
      accuracy: _accuracy,
      uncertaintyMin: int.tryParse(_unc.text),
      profileId: _profile,
      overrides: old?.overrides ?? {},
      folder: _folder.text.trim().isEmpty ? null : _folder.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      opened: old?.opened,
      tags: _tags.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
    );
  }

  void _save() {
    final l = L.of(context);
    if (_missing(l).isNotEmpty) {
      setState(() => _tried = true);
      return;
    }
    final out = _record(l)!;
    if (!_manual) _lastPlace = _placeOrNull();
    widget.onSave != null ? widget.onSave!(out) : Navigator.of(context).pop(out);
  }

  void _cancel() => widget.onCancel != null ? widget.onCancel!() : Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final docked = widget.docked;
    final missing = _tried ? _missing(l) : const <String>[];
    // hints are examples, never values: "e.g." and italic
    final hintStyle = tt.bodyMedium!.copyWith(color: tok.muted.withValues(alpha: 0.7), fontStyle: FontStyle.italic);
    String eg(String s) => l.frameEg(s);
    // the full-screen form gives an example as helper text under the field, where it wraps rather than being cut
    //; errors wrap too
    Widget field(TextEditingController c,
            {String? hint, ValueChanged<String>? onChanged, String? error, Widget? prefix, int? maxLines = 1,
            FocusNode? focus}) =>
        TextField(
          controller: c,
          focusNode: focus,
          autofocus: docked && focus != null, // spec F2: ⌘N lands on Name
          maxLines: maxLines,
          decoration: InputDecoration(hintText: docked ? hint : null, helperText: docked ? null : hint,
              helperMaxLines: 3, hintStyle: hintStyle, errorText: error, errorMaxLines: 3, prefixIcon: prefix,
              isDense: docked),
          onChanged: onChanged,
        );
    Widget row(String label, Widget child) => FormRow(label, child, labelWidth: docked ? 64 : 136, stackBelow: docked ? 0 : 480);
    String? req(bool bad) => _tried && bad ? l.flowRequired : null;
    final dateBad = _date.text.isNotEmpty && parseDate(_date.text) == null;
    final timeBad = _time.text.isNotEmpty && parseTime(_time.text) == null;
    final acc = {'': l.notGiven, 'AA': l.flowAccAA, 'A': l.flowAccA, 'B': l.flowAccB, 'C': l.flowAccC, 'DD': l.flowAccDD};
    final d = parseDate(_date.text);
    final suggest = _lastPlace ?? widget.suggestPlace;

    final fields = <Widget>[
      if (_old == null)
        row(
          docked ? l.frameQuick : l.flowQuickEntry,
          TextField(
            controller: _quick,
            decoration: InputDecoration(
              hintText: docked ? l.frameQuickHint : null,
              helperText: docked ? null : l.frameQuickHint,
              helperMaxLines: 3,
              hintStyle: hintStyle,
              isDense: docked,
              errorText: _quickBad ? l.flowQuickBad : null,
              errorMaxLines: 3,
              prefixIcon: const Icon(Icons.bolt, size: 18),
            ),
            onSubmitted: _quickFill,
          ),
        ),
      row(l.name, field(_name, focus: _nameFocus, error: req(_name.text.trim().isEmpty), onChanged: (_) {
        if (_tried) setState(() {});
        _emit();
      })),
      row(
        l.sex,
        Wrap(spacing: Space.s, children: [
          for (final (v, label) in [('m', l.male), ('f', l.female), (null, l.notGiven)])
            ChoiceChip(
              label: Text(label),
              selected: _sex == v,
              showCheckmark: false,
              onSelected: (_) => setState(() => _sex = v),
            ),
        ]),
      ),
      row(
        l.date,
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: docked ? 112 : 200,
            child: field(_date,
                hint: docked ? 'DD/MM/YYYY' : eg(l.flowDateHint), // a format, not a value
                error: dateBad ? l.flowBadDate : req(_date.text.isEmpty),
                onChanged: (_) => _resolve()),
          ),
          if (d != null) Text(weekday(Terms.of(context), d), style: tt.bodySmall!.copyWith(color: tok.muted)),
        ]),
      ),
      row(
        docked ? l.frameTime : l.localTime,
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: docked ? 112 : 200,
            child: field(_time,
                hint: docked ? 'hh:mm' : eg(l.flowTimeHint),
                error: timeBad ? l.flowBadTime : req(_time.text.isEmpty),
                onChanged: (_) => _resolve()),
          ),
          OutlinedButton.icon(onPressed: () => setState(_setNow), icon: const Icon(Icons.schedule, size: 16), label: Text(l.now)),
        ]),
      ),
      if (!_manual) _placeSearch(l, row, hintStyle, docked) else _manualPlace(l, row, field, eg),
      if (_old == null && suggest != null && _placeOrNull() == null && !_manual)
        Padding(
          padding: EdgeInsets.only(left: docked ? 64 : 136, bottom: Space.s),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              avatar: const Icon(Icons.place_outlined, size: 16),
              label: Text(_lastPlace != null
                  ? l.frameSameAsLast(placeLabel(suggest, hindi: Terms.of(context).hindi))
                  : '${l.frameHomePlace}: ${placeLabel(suggest, hindi: Terms.of(context).hindi)}'),
              onPressed: () => setState(() => _pick(suggest)),
            ),
          ),
        ),
      if (e.atlasReady && (_manual || _placeOrNull() == null)) // once a place is picked the link is noise
        Padding(
          padding: EdgeInsets.only(left: docked ? 56 : 136),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() {
                _manual = !_manual;
                _resolve();
              }),
              child: Text(_manual ? l.searchAtlas : l.placeNotInList),
            ),
          ),
        ),
      if (!docked) SectionHeader(l.timeZone),
      _tzPanel(l),
      _diff(l),
      if (!docked) _preview(l),
      if (_rounded)
        Padding(
          padding: const EdgeInsets.only(top: Space.m),
          child: Notice('${l.rectification}: ${l.rectificationPending}', tone: Tone.neutral),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => setState(() => _more = !_more),
          child: Text('${_more ? '▾' : '▸'} ${l.frameMore}'),
        ),
      ),
      if (_more) ...[
        row(
          l.accuracy,
          Wrap(spacing: Space.l, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OptionChip<String>(
              label: '',
              value: _accuracy ?? '',
              items: acc,
              onChanged: (v) => setState(() => _accuracy = v.isEmpty ? null : v),
            ),
            InlineField(l.uncertaintyMin, field(_unc, error: _uncError(l), onChanged: (_) => setState(() {})), width: 90),
          ]),
        ),
        row(
          l.profile,
          Align(
            alignment: Alignment.centerLeft,
            child: OptionChip<String>(
              label: '',
              value: _profile,
              items: {for (final p in builtinProfiles) p.id: p.name},
              onChanged: (v) {
                setState(() => _profile = v);
                _emit();
              },
            ),
          ),
        ),
        row(l.folder, field(_folder)),
        row(l.tags, field(_tags, hint: eg(l.tagsHint))),
        row(l.notes, field(_notes, maxLines: 3)),
      ],
    ];

    // the key in a muted cap beside the button, not inside its label
    final save = Row(mainAxisSize: MainAxisSize.min, children: [
      FilledButton(onPressed: _save, child: Text(docked && _old == null ? l.frameSaveOpen : l.save)),
      KeyCap(cmdLabel('S')),
    ]);
    final buttons = Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
      TextButton(onPressed: _cancel, child: Text(l.cancel)),
      const SizedBox(width: Space.s),
      save,
    ]);

    // the missing-fields notice beside the buttons on a wide page, in full above them when narrow (docked, phone)
    final footer = missing.isEmpty
        ? Align(alignment: AlignmentDirectional.centerEnd, heightFactor: 1, child: buttons)
        : !docked && MediaQuery.sizeOf(context).width >= 600
        ? Row(children: [
            Expanded(child: Notice(l.missingFields(missing.join(', ')), tone: Tone.bad)),
            const SizedBox(width: Space.m),
            buttons,
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Notice(l.missingFields(missing.join(', ')), tone: Tone.bad),
            const SizedBox(height: Space.s),
            buttons,
          ]);

    final keys = {cmd(LogicalKeyboardKey.keyS): _save, const SingleActivator(LogicalKeyboardKey.escape): _cancel};
    if (docked) {
      return CallbackShortcuts(
        bindings: keys,
        child: FocusTraversalGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.s),
              child: Row(children: [
                Expanded(child: Text((_old == null ? l.frameNewLive : l.frameEditLive).toUpperCase(), style: tt.labelMedium)),
                if (_kind != 'natal') StatusTag(_kind, tone: Tone.accent),
                KeyCap(keyLabel(Act.escape)),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: Space.l), children: fields),
            ),
            Container(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: tok.line))),
              padding: const EdgeInsets.all(Space.m),
              child: footer,
            ),
          ]),
        ),
      );
    }
    return CallbackShortcuts(
      bindings: keys,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_old == null ? l.newChart : l.editChart),
          leading: IconButton(tooltip: l.cancel, icon: const Icon(Icons.close), onPressed: _cancel),
          actions: [if (_kind != 'natal') StatusTag(l.shellKind(_kind), tone: Tone.accent), const SizedBox(width: Space.l)],
        ),
        body: ListView(padding: const EdgeInsets.all(Space.xl), children: fields),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(color: tok.sunken, border: Border(top: BorderSide(color: tok.line))),
          padding: const EdgeInsets.all(Space.m),
          child: SafeArea(top: false, child: footer),
        ),
      ),
    );
  }

  Widget _placeSearch(L l, Widget Function(String, Widget) row, TextStyle hintStyle, bool docked) => row(
        l.place,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  setState(() => _hit = (_hit + 1).clamp(0, _hits.isEmpty ? 0 : _hits.length - 1)),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () => setState(() => _hit = (_hit - 1).clamp(0, 999)),
            },
            child: TextField(
              controller: _place,
              decoration: InputDecoration(
                hintText: l.placeHint,
                hintStyle: hintStyle,
                isDense: docked,
                prefixIcon: const Icon(Icons.place_outlined, size: 18),
                errorMaxLines: 3,
                errorText: _place.text.trim().length >= 2 && _hits.isEmpty && _placeOrNull() == null
                    ? l.noMatches // typed, nothing found: the coordinates link is right below
                    : _tried && _placeOrNull() == null
                        ? l.flowRequired
                        : null,
              ),
              onChanged: _search,
              onSubmitted: (_) => _hits.isEmpty ? null : _pick(_hits[_hit]),
            ),
          ),
          if (_hits.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: Space.xs),
              decoration: BoxDecoration(border: Border.all(color: context.tokens.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (i, p) in _hits.indexed)
                  Material(
                    color: i == _hit ? context.tokens.selection : context.tokens.panel,
                    child: InkWell(
                      onTap: () => setState(() => _pick(p)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(placeLabel(p, hindi: Terms.of(context).hindi) + (p.matched != null && p.matched != p.name ? '  (${p.matched})' : ''),
                              style: Theme.of(context).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600)),
                          Text('${_latLon(p.lat, p.lon)} · ${p.tz}${p.population > 0 ? ' · ${grouped(p.population)}' : ''}',
                              style: Theme.of(context).textTheme.labelSmall),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          if (_picked != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text('${_latLon(_picked!.lat, _picked!.lon)}  ·  ${_picked!.tz}',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
        ]),
      );

  Widget _manualPlace(L l, Widget Function(String, Widget) row,
          Widget Function(TextEditingController, {String? hint, ValueChanged<String>? onChanged}) field,
          String Function(String) eg) =>
      Column(children: [
        row(l.placeName, field(_place, onChanged: (_) => _resolve())),
        row(l.latitude, field(_lat, hint: eg('18.52 (N +, S −)'), onChanged: (_) => _resolve())),
        row(l.longitude, field(_lon, hint: eg('73.86 (E +, W −)'), onChanged: (_) => _resolve())),
        row(l.utcOffset, field(_offset, hint: eg('+05:30 / LMT'), onChanged: (_) => _resolve())),
      ]);

  /// The engine's reading of the clock time: warnings as notices, then the reading (or the choice between readings).
  Widget _tzPanel(L l) {
    final ut = _ut;
    final rs = _readings;
    final must = ut != null && ut.chosen == null;
    final tt = Theme.of(context).textTheme;
    Widget gap(Widget w) => Padding(padding: const EdgeInsets.only(bottom: Space.s), child: w);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_utError != null) gap(Notice(_utError!, tone: Tone.bad)),
      if (ut == null && _utError == null) gap(Text(l.tzWaiting, style: tt.bodySmall!.copyWith(color: context.tokens.muted))),
      if (ut != null) ...[
        for (final w in ut.warnings) gap(Notice(zoneWarning(l, w))),
        if (rs.length > 1 || must) gap(Notice('${must ? l.chooseReading : l.flowTzAlternatives} ${l.flowTzChoiceHelp}')),
        if (rs.length == 1 && !must)
          gap(Wrap(spacing: Space.m, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(_readingText(l, rs.first), style: tt.bodySmall),
            if (ut.warnings.isEmpty) StatusTag(l.noWarnings, tone: Tone.good),
          ]))
        else
          RadioGroup<int>(
            groupValue: _choice,
            onChanged: (v) {
              setState(() => _choice = v);
              _emit();
            },
            child: Column(children: [
              for (final (i, r) in rs.indexed)
                RadioListTile<int>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: i,
                  title: Wrap(spacing: Space.m, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(_readingText(l, r), style: tt.bodySmall),
                    if (i == 0 && !must) StatusTag(l.recommended, tone: Tone.accent),
                  ]),
                  subtitle: Text(l.shellZoneRule(r.sourceRule.startsWith('iana:LMT') ? 'lmt' : r.sourceRule.split(':').first)),
                ),
            ]),
          ),
      ],
    ]);
  }

  String _readingText(L l, Reading r) =>
      '${zoneText(r.zoneName, r.offset.toInt())}   →   ${dateTime(utcFromJd(r.jdUt))} UT';

  /// Lagna sign, Moon nakshatra and pada, running dasha of a chart, for the diff line.
  List<String>? _facts(Terms t, ChartRecord r) {
    final v = Focused(OpenChart(r), e, DateTime.now().toUtc()).view;
    if (v == null) return null;
    final moon = v.planets[1];
    return [
      t.signAbbr(v.asc.sign),
      '${t.nakshatra(moon.nakshatra)} ${moon.pada}',
      v.dasha.map((d) => t.planetAbbr(d.lord)).join('–'),
    ];
  }

  /// Spec F2: on edit, before saving, what the change does: "Lagna Li→Sc · Moon Rohini 2→3 · Dasha Me–Su→Me–Mo".
  Widget _diff(L l) {
    final old = _old, now = _record(l);
    if (old == null || now == null) return const SizedBox.shrink();
    final t = Terms.of(context);
    final a = _facts(t, old), b = _facts(t, now);
    if (a == null || b == null) return const SizedBox.shrink();
    final names = [t.planet('lagna'), t.planet('moon'), l.dasha];
    final changes = [for (var i = 0; i < 3; i++) if (a[i] != b[i]) '${names[i]} ${a[i]}→${b[i]}'];
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Notice(changes.isEmpty ? l.frameNoChanges : l.frameChanges(changes.join(' · ')),
          tone: changes.isEmpty ? Tone.neutral : Tone.warn),
    );
  }

  /// Live preview of lagna, Moon and running dasha for the chosen reading (the full-screen form; docked, the
  /// workspace behind is the preview).
  Widget _preview(L l) {
    final c = _choice, p = _placeOrNull();
    if (c == null || p == null) return const SizedBox.shrink();
    final t = Terms.of(context);
    final prof = profileById(_profile);
    try {
      final v = e.compute(_readings[c].jdUt, p.lat, p.lon,
          ayanamsa: prof.ayanamsa, trueNode: prof.trueNode, nowJd: jdFromUtc(DateTime.now().toUtc()), year: prof.year);
      final moon = v.planets[1];
      return Container(
        margin: const EdgeInsets.only(top: Space.s),
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(color: context.tokens.sunken, borderRadius: BorderRadius.circular(Radii.control)),
        child: KeyValueList([
          (t.planet('lagna'), signDms(t, v.asc.lon, seconds: false)),
          (t.planet('moon'), '${t.sign(moon.sign)} · ${t.nakshatra(moon.nakshatra)} ${moon.pada}'),
          (l.dasha, v.dasha.map((d) => t.planetAbbr(d.lord)).join('–')),
        ]),
      );
    } catch (err) {
      return ErrorState(err);
    }
  }

  bool get _rounded {
    final t = _local;
    return t != null && (t.minute % 15 == 0 && t.second == 0 || const ['B', 'C', 'DD'].contains(_accuracy));
  }
}

/// 21/07/1990: how dates are typed in India.

String _latLon(double lat, double lon) =>
    '${dmsDeg(lat.abs()).split("'").first}\'${lat >= 0 ? 'N' : 'S'} ${dmsDeg(lon.abs()).split("'").first}\'${lon >= 0 ? 'E' : 'W'}';
