import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../settings/app_settings.dart' show AppSettings, ProOnly, modeIn, modeShows;
import '../settings/profiles.dart';
import '../shell/command_palette.dart' show KeyCap;
import '../shell/format.dart' hide dms;
import '../shell/panels.dart' show Focused, OpenChart;
import '../shell/shortcuts.dart';
import '../ui/ui.dart';
import 'form_row.dart';
import 'quick_parse.dart';

export 'quick_parse.dart' show parseQuickLine, quickTimeUnsure;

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

const accuracies = ['AA', 'A', 'B', 'C', 'DD'];

/// The weekday of a date in the UI language ("Saturday", "शनिवार").
String weekday(Terms t, DateTime d) => t.vara(const ['soma', 'mangala', 'budha', 'guru', 'sukra', 'sani', 'ravi'][d.weekday - 1]);

/// New / edit birth data as a full-screen page (phone, and the chart database). Returns the chart to save, or null.
/// The desktop workspace docks the same form in its rail instead.
/// [db]: checked for the same person entered before (a new chart; "Open existing" returns the saved chart), and its
/// home place offered as a chip. [requireSex]: the gender must be given (a matchmaking partner).
Future<ChartRecord?> showBirthEntry(BuildContext context, Engine engine,
        {ChartRecord? initial, required String profileId, bool now = false, Place? suggestPlace, ChartDb? db,
        bool requireSex = false, String? prefill, String? name, bool? contacts}) =>
    Navigator.of(context).push<ChartRecord>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BirthEntry(engine: engine, initial: initial, profileId: profileId, now: now,
          suggestPlace: suggestPlace, db: db, requireSex: requireSex, prefill: prefill, name: name,
          contacts: contacts ?? (db == null || modeShows(modeIn(db), ProOnly.clients))),
    ));

class BirthEntry extends StatefulWidget {
  const BirthEntry({super.key, required this.engine, this.initial, required this.profileId, this.now = false,
      this.docked = false, this.onChanged, this.onSave, this.onCancel, this.suggestPlace, this.db,
      this.requireSex = false, this.prefill, this.name, this.contacts = true});
  final Engine engine;

  /// The client's phone and e-mail fields (not in सामान्य). Hidden fields keep what is saved: a save never clears them.
  final bool contacts;

  /// A new chart's name to start with (a client searched for and not found).
  final String? name;

  /// Text shared to the app (a WhatsApp message): put through quick entry on opening, for review.
  final String? prefill;

  /// The chart database: duplicate check on saving a new chart, and the home place chip.
  final ChartDb? db;

  /// Saving needs the gender (matchmaking picks bride and groom by it).
  final bool requireSex;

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

/// A message shared while a new chart's form is open on the phone: that form closes for a fresh one, asking first
/// when it holds the user's own changes. False: the user kept the open form (the message is dropped).
Future<bool> closeOpenNewChart() async => _BirthEntryState._openNew?._closeForShare() ?? Future.value(true);

class _BirthEntryState extends State<BirthEntry> {
  /// The new chart's full-screen form on screen, if any.
  static _BirthEntryState? _openNew;

  /// The form right after a shared message filled it: only changes after that are the user's.
  String? _shared;
  final _name = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _unc = TextEditingController();
  final _place = TextEditingController();
  /// The place's Hindi name (saved as place_name_hi): a real one, typed or confirmed here; empty shows the English.
  final _placeHi = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  final _offset = TextEditingController();
  final _folder = TextEditingController();
  final _tags = TextEditingController();
  final _notes = TextEditingController();
  // the client's mobile (no country code: India) and e-mail, for sending reports
  final _phone = TextEditingController();
  final _email = TextEditingController();
  // the Hindi name field, folded while it only repeats the place's real Hindi name
  bool _hiOpen = false;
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

  /// The time quick entry filled without morning/evening in the message: asked to be checked while it is unchanged.
  String? _unsureTime;

  /// Birth details found on the clipboard, offered as a chip. Read once, only when a new chart's form opens.
  String? _clip;

  /// The fields a failed save scrolls to, and the place field the suggestions open under.
  final _nameKey = GlobalKey(), _dateKey = GlobalKey(), _timeKey = GlobalKey(), _placeKey = GlobalKey();

  /// The form as opened: anything else asks before it is thrown away.
  String? _start;
  String get _snapshot => [
        for (final c in [_quick, _name, _date, _time, _unc, _place, _placeHi, _lat, _lon, _offset, _folder, _tags, _notes,
          _phone, _email]) c.text,
        _sex, _kind, _accuracy, _profile, _picked?.id, _manual,
      ].join('\u0000');
  bool get _dirty => _start != null && _snapshot != _start;

  /// The place of the last chart saved in this session: offered as a chip on the next new chart.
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
      _phone.text = c.phone ?? '';
      _email.text = c.email ?? '';
      _wantChoice = c.tzChoice;
      final src = c.tzChoice?['source_rule'] as String? ?? '';
      if (src.startsWith('manual')) {
        _manual = true;
        _lat.text = '${c.lat}';
        _lon.text = '${c.lon}';
        _offset.text = src == 'manual:LMT' ? 'LMT' : offset(c.utcOffsetS);
        _place.text = c.placeName;
        _placeHi.text = c.placeNameHi ?? '';
      } else {
        // the atlas entry when the id is known (its Hindi name), else the place as stored; shown in the UI language
        // once the context is there (didChangeDependencies)
        Place? atlas;
        try {
          atlas = c.placeId == null ? null : e.resolve(c.placeId!);
        } catch (_) {}
        // never move a saved birth place because the atlas changed
        if (atlas != null && ((atlas.lat - c.lat).abs() > 1e-4 || (atlas.lon - c.lon).abs() > 1e-4)) atlas = null;
        _picked = atlas ??
            Place(id: c.placeId ?? 0, name: c.placeName.split(',').first, admin1: c.admin1, country: c.country,
                lat: c.lat, lon: c.lon, population: 0, tz: c.tzZone);
        _place.text = c.placeName;
        _placeHi.text = c.placeNameHi?.isNotEmpty == true ? c.placeNameHi! : (atlas == null ? '' : hindiLabelOf(atlas) ?? '');
      }
      _resolve();
    }
    if (c == null && widget.name != null) _name.text = widget.name!.trim();
    if (widget.now) _setNow();
    if (c == null && !widget.docked) _openNew = this;
    if (widget.prefill case final s?) {
      _quick.text = s;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _quickFill(s);
        _shared = _snapshot;
      });
    } else if (c == null && !widget.now && defaultTargetPlatform == TargetPlatform.android) {
      _readClipboard();
    }
  }

  Future<void> _readClipboard() async {
    try {
      final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (t != null && mounted && parseQuickLine(t) != null) setState(() => _clip = t);
    } catch (_) {} // no clipboard: no chip
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_start != null) return;
    final c = widget.initial;
    if (c != null && !_manual) _place.text = c.placeFor(hindi: Terms.of(context).hindi);
    _start = _snapshot;
  }

  @override
  void dispose() {
    if (_openNew == this) _openNew = null;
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
    _placeHi.text = hindiLabelOf(p) ?? ''; // a real name only; a guess is offered beside the field
    _hiOpen = false;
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
    _unsureTime = quickTimeUnsure(s) ? _time.text : null;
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

  bool get _phoneBad => _phone.text.trim().isNotEmpty && normalisePhone(_phone.text) == null;
  bool get _emailBad => _email.text.trim().isNotEmpty && normaliseEmail(_email.text) == null;

  /// What still blocks saving, by field label.
  List<String> _missing(L l) => [
        if (_name.text.trim().isEmpty) l.name,
        if (_local == null) l.dateTime,
        if (_placeOrNull() == null) l.place,
        if (_choice == null) l.timeZone,
        if (_uncError(l) != null) l.uncertaintyMin,
        if (widget.requireSex && _sex == null) l.sex,
        if (_phoneBad) l.sendPhone,
        if (_emailBad) l.sendEmail,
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
      placeNameHi: _placeHi.text.trim().isEmpty ? null : _placeHi.text.trim(),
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
      tags: _tagList,
      phone: normalisePhone(_phone.text),
      email: normaliseEmail(_email.text),
    );
  }

  List<String> get _tagList => _tags.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  /// The values already in use, as chips under a field: a tap fills it in (folders, tags).
  Widget _suggest(Iterable<String> values, ValueChanged<String> use) {
    final vs = values.take(8).toList();
    if (vs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.xs),
      child: Wrap(spacing: Space.s, runSpacing: Space.xs, children: [
        for (final v in vs)
          ActionChip(
            label: Text(v == 'Horary' ? L.of(context).kpHorary : v),
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => use(v)),
          ),
      ]),
    );
  }

  /// A place typed but not picked: the one match, or the one whose name is exactly what was typed, is taken;
  /// otherwise the matches stay open under the field.
  void _pickTyped() {
    final typed = _place.text.trim();
    if (_manual || _picked != null || typed.length < 2) return;
    if (_hits.isEmpty) _search(typed);
    final exact = _hits.where((p) => p.name.toLowerCase() == typed.toLowerCase() || p.nameHi == typed).toList();
    if (_hits.length == 1) {
      _pick(_hits.first);
    } else if (exact.length == 1) {
      _pick(exact.first);
    }
  }

  Future<void> _save() async {
    final l = L.of(context);
    _pickTyped();
    if (_missing(l).isNotEmpty) {
      setState(() => _tried = true);
      // the first field to fix comes into view; everything typed stays
      final first = [
        if (_name.text.trim().isEmpty) _nameKey,
        if (parseDate(_date.text) == null) _dateKey,
        if (parseTime(_time.text) == null) _timeKey,
        if (_placeOrNull() == null) _placeKey,
      ].firstOrNull;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = first?.currentContext;
        if (c != null && c.mounted) Scrollable.ensureVisible(c, alignment: 0.1, duration: const Duration(milliseconds: 200));
      });
      return;
    }
    var out = _record(l)!;
    final db = widget.db;
    if (db != null && _old == null && out.kind == 'natal') {
      final same = db.similarTo(out);
      if (same.isNotEmpty) {
        final pick = await _askDuplicate(l, same, out);
        if (pick == null || !mounted) return;
        out = pick;
      }
    }
    if (!_manual) _lastPlace = _placeOrNull();
    // a Hindi name the user gave an atlas place is remembered for later charts there (its GeoNames name is not)
    if (_picked case final p? when !_manual && p.id != 0 && db != null) {
      final hi = _placeHi.text.trim();
      if (hi != (hindiLabelOf(p) ?? '')) db.rememberPlaceHindi(p.id, hi == geoHindiLabelOf(p) ? '' : hi);
    }
    widget.onSave != null ? widget.onSave!(out) : Navigator.of(context).pop(out);
  }

  /// The charts that look like this one: open one of them (returned), save this one anyway ([out]), or keep editing
  /// (null).
  Future<ChartRecord?> _askDuplicate(L l, List<ChartRecord> same, ChartRecord out) {
    final t = Terms.of(context);
    return showDialog<ChartRecord>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.entryDupTitle),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.entryDupHelp, style: Theme.of(c).textTheme.bodySmall),
            const SizedBox(height: Space.m),
            for (final d in same)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(d.name),
                subtitle: Text('${dateTime(naive(d.birthLocal))} · ${placeTextOf(t, d)}'),
                // opening the chart already there is the likely wish: the filled button
                trailing: FilledButton(onPressed: () => Navigator.pop(c, d), child: Text(l.entryOpenExisting)),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.entryKeepEditing)),
          TextButton(onPressed: () => Navigator.pop(c, out), child: Text(l.entrySaveAnyway)),
        ],
      ),
    );
  }

  Future<bool> _closeForShare() async {
    if (!mounted) return true;
    if (_snapshot != (_shared ?? _start)) {
      final l = L.of(context);
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.v111ReplaceForm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
              child: Text(l.v111Replace),
            ),
            FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(l.entryKeepEditing)),
          ],
        ),
      );
      if (go != true) return false;
    }
    if (!mounted) return true;
    final nav = Navigator.of(context), route = ModalRoute.of(context);
    nav.popUntil((r) => r == route);
    nav.pop();
    return true;
  }

  /// Leaving: a changed form asks first (Keep editing / Discard).
  Future<void> _cancel() async {
    if (_dirty) {
      final l = L.of(context);
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.entryDiscardTitle),
          actions: [
            // the safe choice is the filled one; discarding is red text
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error),
              child: Text(l.entryDiscard),
            ),
            FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(l.entryKeepEditing)),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    widget.onCancel != null ? widget.onCancel!() : Navigator.pop(context);
  }

  /// The calendar, for those who would rather not type the date.
  Future<void> _pickDate() async {
    final first = DateTime(1800), last = DateTime(DateTime.now().year + 50);
    final typed = parseDate(_date.text);
    final at = typed != null && typed.isAfter(first) && typed.isBefore(last) ? typed : DateTime(1990);
    final d = await showDatePicker(context: context, initialDate: at, firstDate: first, lastDate: last,
        initialDatePickerMode: typed == null ? DatePickerMode.year : DatePickerMode.day);
    if (d == null) return;
    _date.text = dmy(d);
    _resolve();
  }

  /// The clock, for those who would rather not type the time.
  Future<void> _pickTime() async {
    final t = parseTime(_time.text);
    final r = await showTimePicker(context: context,
        initialTime: t == null ? const TimeOfDay(hour: 12, minute: 0) : TimeOfDay(hour: t.$1, minute: t.$2),
        // Hindi: a 24-hour clock, as the time is typed, not Flutter's English AM/PM toggle
        builder: (c, child) => Terms.of(context).hindi
            ? MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!)
            : child!);
    if (r == null) return;
    _time.text = '${two(r.hour)}:${two(r.minute)}';
    _resolve();
  }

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
    // a client's details: no autofill (it would offer the astrologer's own name and number); Next moves on, a
    // multi-line note gets a new line
    Widget field(TextEditingController c,
            {String? hint, ValueChanged<String>? onChanged, String? error, Widget? prefix, int? maxLines = 1,
            FocusNode? focus, TextInputType? keyboard, TextCapitalization caps = TextCapitalization.none,
            Widget? suffix, List<TextInputFormatter>? formatters, String? helper}) =>
        TextField(
          controller: c,
          focusNode: focus,
          autofocus: docked && focus != null, // ⌘N lands on Name
          maxLines: maxLines,
          keyboardType: maxLines == 1 ? keyboard : TextInputType.multiline,
          textInputAction: maxLines == 1 ? TextInputAction.next : TextInputAction.newline,
          textCapitalization: caps,
          inputFormatters: formatters,
          decoration: InputDecoration(hintText: docked ? hint : null, helperText: docked ? null : helper ?? hint,
              helperMaxLines: 3, hintStyle: hintStyle, errorText: error, errorMaxLines: 3, prefixIcon: prefix,
              suffixIcon: suffix, isDense: docked),
          onChanged: onChanged,
        );
    Widget row(String label, Widget child) => FormRow(label, child, labelWidth: docked ? 64 : 136, stackBelow: docked ? 0 : 480);
    String? req(bool bad) => _tried && bad ? l.flowRequired : null;
    final dateBad = _date.text.isNotEmpty && parseDate(_date.text) == null;
    final timeBad = _time.text.isNotEmpty && parseTime(_time.text) == null;
    final acc = {'': l.notGiven, 'AA': l.flowAccAA, 'A': l.flowAccA, 'B': l.flowAccB, 'C': l.flowAccC, 'DD': l.flowAccDD};
    final d = parseDate(_date.text);
    final home = widget.suggestPlace ?? (widget.db == null ? null : AppSettings.homePlaceIn(widget.db!));
    // the chips line up under the fields; on a phone the labels sit above the fields, so the chips start at the edge
    final indent = docked ? 64.0 : (MediaQuery.sizeOf(context).width - 2 * Space.xl < 480 ? 0.0 : 136.0);
    final hindi = Terms.of(context).hindi;

    final fields = <Widget>[
      // the typed one-line entry: docked (desktop) only; a phone fills from a share or the clipboard chip
      if (_old == null && docked)
        row(
          l.frameQuick,
          TextField(
            controller: _quick,
            decoration: InputDecoration(
              hintText: l.frameQuickHint,
              hintStyle: hintStyle,
              isDense: true,
              errorText: _quickBad ? l.flowQuickBad : null,
              errorMaxLines: 3,
              prefixIcon: const Icon(Icons.bolt, size: 18),
            ),
            onSubmitted: _quickFill,
          ),
        ),
      // a shared or pasted message that could not be read (the docked field shows it under itself)
      if (_quickBad && !docked)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Text(l.flowQuickBad, style: tt.bodySmall!.copyWith(color: Theme.of(context).colorScheme.error)),
        ),
      if (_clip case final clip? when _old == null)
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: Space.s),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              key: const ValueKey('clipFill'),
              avatar: const Icon(Icons.content_paste, size: 16),
              label: Text('${l.homeClipFill}: ${clip.trim().replaceAll(RegExp(r'\s+'), ' ')}',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              onPressed: () {
                _quick.text = clip;
                setState(() => _clip = null);
                _quickFill(clip);
              },
            ),
          ),
        ),
      KeyedSubtree(
        key: _nameKey,
        child: row(l.name, field(_name, focus: _nameFocus, error: req(_name.text.trim().isEmpty),
            keyboard: TextInputType.name, caps: TextCapitalization.words, onChanged: (_) {
          if (_tried) setState(() {});
          _emit();
        })),
      ),
      // optional, for sending the report on WhatsApp; a horary chart has no client of its own
      if (_kind == 'natal' && widget.contacts)
        row(l.sendPhone, field(_phone, hint: l.sendPhoneHint, keyboard: TextInputType.phone,
            error: _phoneBad ? l.sendPhoneBad : null, onChanged: (_) => setState(() {}))),
      // unset until chosen (a tap on the chosen one clears it again): matchmaking needs it, so it is never guessed
      row(
        l.sex,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<String>(
            key: const ValueKey('sex'),
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [for (final (v, label) in [('m', l.male), ('f', l.female)]) ButtonSegment(value: v, label: Text(label))],
            selected: {?_sex},
            onSelectionChanged: (v) => setState(() => _sex = v.firstOrNull),
          ),
          if (widget.requireSex && _sex == null)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(l.entrySexForMatch,
                  style: tt.bodySmall!.copyWith(color: _tried ? Theme.of(context).colorScheme.error : tok.muted)),
            ),
        ]),
      ),
      KeyedSubtree(
        key: _dateKey,
        child: row(
          l.date,
          docked
              ? Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  SizedBox(
                    width: 112,
                    child: field(_date,
                        hint: 'DD/MM/YYYY', // a format, not a value
                        error: dateBad ? l.flowBadDate : req(_date.text.isEmpty),
                        keyboard: TextInputType.datetime,
                        formatters: const [DateDashes()],
                        onChanged: (_) => _resolve()),
                  ),
                  if (d != null) Text(weekday(Terms.of(context), d), style: tt.bodySmall!.copyWith(color: tok.muted)),
                ])
              : field(_date,
                  hint: eg(l.flowDateHint),
                  helper: d == null ? null : weekday(Terms.of(context), d),
                  error: dateBad ? l.flowBadDate : req(_date.text.isEmpty),
                  keyboard: TextInputType.datetime, // digits with - / : on a phone
                  formatters: const [DateDashes()], // 12031984 → 12-03-1984
                  suffix: IconButton(
                    tooltip: l.entryPickDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    onPressed: _pickDate,
                  ),
                  onChanged: (_) => _resolve()),
        ),
      ),
      KeyedSubtree(
        key: _timeKey,
        child: row(
          docked ? l.frameTime : l.localTime,
          docked
              ? Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  SizedBox(
                    width: 112,
                    child: field(_time,
                        hint: 'hh:mm',
                        error: timeBad ? l.flowBadTime : req(_time.text.isEmpty),
                        keyboard: TextInputType.datetime,
                        formatters: const [TimeColons()],
                        onChanged: (_) => _resolve()),
                  ),
                  OutlinedButton.icon(
                      onPressed: () => setState(_setNow), icon: const Icon(Icons.schedule, size: 16), label: Text(l.now)),
                ])
              : field(_time,
                  hint: eg(l.flowTimeHint),
                  error: timeBad ? l.flowBadTime : req(_time.text.isEmpty),
                  keyboard: TextInputType.datetime,
                  formatters: const [TimeColons()], // 0545 → 05:45, as the date dashes itself
                  suffix: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(tooltip: l.entryPickTime, icon: const Icon(Icons.access_time), onPressed: _pickTime),
                    TextButton(key: const ValueKey('timeNow'), onPressed: () => setState(_setNow), child: Text(l.now)),
                    const SizedBox(width: Space.xs),
                  ]),
                  onChanged: (_) => _resolve()),
        ),
      ),
      if (_unsureTime != null && _unsureTime == _time.text)
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: Space.s),
          child: Notice(l.v111AmPmCheck, key: const ValueKey('ampmCheck')),
        ),
      KeyedSubtree(
        key: _placeKey,
        child: !_manual ? _placeSearch(l, row, hintStyle, docked) : _manualPlace(l, row, field, eg),
      ),
      if (_placeOrNull() != null) _placeHindi(l, row),
      // one tap for the last place used and the home place (nothing is filled in unasked)
      if (_old == null && _placeOrNull() == null && !_manual)
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: Space.s),
          child: Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            for (final (p, label) in [
              if (_lastPlace case final p?) (p, l.frameSameAsLast(placeLabel(p, hindi: hindi))),
              if (home != null && home.id != _lastPlace?.id) (home, '${l.frameHomePlace}: ${placeLabel(home, hindi: hindi)}'),
            ])
              ActionChip(
                avatar: const Icon(Icons.place_outlined, size: 16),
                label: Text(label, overflow: TextOverflow.ellipsis),
                onPressed: () => setState(() => _pick(p)),
              ),
          ]),
        ),
      if (e.atlasReady && (_manual || _placeOrNull() == null)) // once a place is picked the link is noise
        Padding(
          padding: EdgeInsets.only(left: docked ? 56 : indent),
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
      // optional, for sending the report by e-mail
      if (_kind == 'natal' && widget.contacts)
        row(l.sendEmail, field(_email, keyboard: TextInputType.emailAddress,
            error: _emailBad ? l.sendEmailBad : null, onChanged: (_) => setState(() {}))),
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
            InlineField(l.uncertaintyMin,
                field(_unc, keyboard: TextInputType.number, error: _uncError(l), onChanged: (_) => setState(() {})),
                width: 90),
          ]),
        ),
        row(
          l.profile,
          Align(
            alignment: Alignment.centerLeft,
            child: OptionChip<String>(
              label: '',
              value: _profile,
              items: {for (final p in builtinProfiles) p.id: profileName(l, p)},
              onChanged: (v) {
                setState(() => _profile = v);
                _emit();
              },
            ),
          ),
        ),
        row(l.folder, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          field(_folder, caps: TextCapitalization.sentences, onChanged: (_) => setState(() {})),
          _suggest([...?widget.db?.folders()].where((f) => f != _folder.text.trim()), (f) => _folder.text = f),
        ])),
        row(l.tags, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          field(_tags, hint: eg(l.tagsHint), onChanged: (_) => setState(() {})),
          _suggest(
            [...?widget.db?.tags()].where((t) => !_tagList.contains(t)),
            (t) => _tags.text = [..._tagList, t].join(', '),
          ),
        ])),
        row(l.notes, field(_notes, maxLines: 3, caps: TextCapitalization.sentences)),
      ],
    ];

    // the key in a muted cap beside the button, not inside its label
    final save = Row(mainAxisSize: MainAxisSize.min, children: [
      FilledButton(onPressed: _save, child: Text(docked && _old == null ? l.frameSaveOpen : l.save)),
      KeyCap(cmdLabel('S')),
    ]);
    final buttons = !docked
        ? SizedBox(
            width: double.infinity,
            child: FilledButton(key: const ValueKey('entrySave'), onPressed: _save, child: Text(l.save)),
          )
        : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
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
            SizedBox(width: 200, child: buttons),
          ])
        // min: in the page's bottom bar a full-height column took the whole screen and hid the form
        : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
    // Back (the phone's reflex to hide the keyboard) on a changed form asks first; always through [_cancel], as not
    // every keystroke rebuilds this
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: CallbackShortcuts(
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
            child: SafeArea(child: footer),
          ),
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
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.search,
              // on a phone the keyboard covers the lower half: scrolling to the caret keeps room for about four
              // matches under the field, so they show above the keyboard
              scrollPadding: EdgeInsets.fromLTRB(20, 20, 20, docked ? 20 : 260),
              decoration: InputDecoration(
                hintText: l.placeHint,
                hintStyle: hintStyle,
                isDense: docked,
                prefixIcon: const Icon(Icons.place_outlined, size: 18),
                errorMaxLines: 3,
                errorText: _place.text.trim().length >= 2 && _hits.isEmpty && _placeOrNull() == null
                    ? l.noMatches // typed, nothing found: the coordinates link is right below
                    : _tried && _placeOrNull() == null
                        ? (_hits.isNotEmpty ? l.entryPickPlace : l.flowRequired)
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

  /// The place's Hindi name under the picker; when empty, a Devanagari reading of the atlas name to take in one tap.
  /// Folded to "Change the Hindi name" while it holds the place's real Hindi name (the place field shows it already).
  Widget _placeHindi(L l, Widget Function(String, Widget) row) {
    final real = _manual || _picked == null ? null : hindiLabelOf(_picked!);
    if (!_hiOpen && real != null && _placeHi.text.trim() == real) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(onPressed: () => setState(() => _hiOpen = true), child: Text(l.sendPlaceHindiEdit)),
      );
    }
    final guess = _manual || _picked == null ? null : hindiGuessOf(_picked!);
    return row(
      l.v102dPlaceHindi,
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _placeHi,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(helperText: _placeHi.text.trim().isEmpty ? l.v102dPlaceHindiHelp : null),
          onChanged: (_) => setState(() {}),
        ),
        if (guess != null && _placeHi.text.trim().isEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _placeHi.text = guess),
              child: Text(l.v102dPlaceHindiSuggest(guess)),
            ),
          ),
      ]),
    );
  }

  Widget _manualPlace(L l, Widget Function(String, Widget) row,
          Widget Function(TextEditingController, {String? hint, ValueChanged<String>? onChanged, TextInputType? keyboard})
              field,
          String Function(String) eg) =>
      Column(children: [
        row(l.placeName, field(_place, onChanged: (_) => _resolve())),
        row(l.latitude, field(_lat, hint: eg('18.52 (N +, S −)'), keyboard: _signedDecimal, onChanged: (_) => _resolve())),
        row(l.longitude, field(_lon, hint: eg('73.86 (E +, W −)'), keyboard: _signedDecimal, onChanged: (_) => _resolve())),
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

  /// On edit, before saving, what the change does: "Lagna Li→Sc · Moon Rohini 2→3 · Dasha Me–Su→Me–Mo".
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

const _signedDecimal = TextInputType.numberWithOptions(signed: true, decimal: true);

/// Digits typed one after another at the end (or eight pasted) become a date: "12031984" shows as "12-03-1984". A
/// year typed first is dashed year-first ("19840312" → "1984-03-12"): seen at once when its last two digits are no
/// month ("1984"), else at the eighth digit ("20120512": no day-first year before 1800). A separator typed or an edit
/// in the middle is left as typed.
class DateDashes extends TextInputFormatter {
  const DateDashes();

  static String _dashed(String digits) {
    String cut(int a, int b) => [
          digits.substring(0, digits.length.clamp(0, a)),
          if (digits.length > a) digits.substring(a, digits.length.clamp(a, b)),
          if (digits.length > b) digits.substring(b),
        ].join('-');
    final yearFirst = digits.length >= 4 && int.parse(digits.substring(2, 4)) > 12 ||
        digits.length == 8 && int.parse(digits.substring(4)) < 1800 && parseDate(cut(4, 6)) != null;
    return yearFirst ? cut(4, 6) : cut(2, 4);
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) =>
      _relaid(old, now, 8, _dashed, whole: RegExp(r'^\d{8}$'));
}

/// The time as the date: digits typed one after another at the end get their colons ("0545" → "05:45", "1730" →
/// "17:30"); a first pair that is no hour starts with a one-digit hour ("545" → "05:45"). Three or four digits
/// pasted at once are h:mm or hh:mm. Anything else (am/pm, a colon of one's own, an edit in the middle) is left
/// as typed.
class TimeColons extends TextInputFormatter {
  const TimeColons();

  static String _coloned(String digits) {
    final d = digits.length >= 2 && int.parse(digits.substring(0, 2)) > 23 ? '0$digits' : digits;
    return [
      d.substring(0, d.length.clamp(0, 2)),
      if (d.length > 2) d.substring(2, d.length.clamp(2, 4)),
      if (d.length > 4) d.substring(4),
    ].join(':');
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) =>
      _relaid(old, now, 6, (d) => _coloned(d.length == 3 && old.text.isEmpty ? '0$d' : d),
          whole: RegExp(r'^\d{3,4}$'));
}

/// [whole] pasted into an empty field, or one digit added at the end of what [layout] made (or of bare digits, up to
/// [max]): the digits laid out again. Anything else is left as typed.
TextEditingValue _relaid(TextEditingValue old, TextEditingValue now, int max, String Function(String) layout,
    {required RegExp whole}) {
  final t = now.text;
  String? out;
  if (old.text.isEmpty && whole.hasMatch(t)) {
    out = layout(t);
  } else if (t.length == old.text.length + 1 && t.startsWith(old.text) && RegExp(r'\d$').hasMatch(t)) {
    final digits = t.replaceAll(RegExp('[-:]'), '');
    if (RegExp('^\\d{2,$max}\$').hasMatch(digits) && layout(digits.substring(0, digits.length - 1)) == old.text) {
      out = layout(digits);
    }
  }
  return out == null ? now : TextEditingValue(text: out, selection: TextSelection.collapsed(offset: out.length));
}

/// 21/07/1990: how dates are typed in India.

String _latLon(double lat, double lon) =>
    '${dmsDeg(lat.abs()).split("'").first}\'${lat >= 0 ? 'N' : 'S'} ${dmsDeg(lon.abs()).split("'").first}\'${lon >= 0 ? 'E' : 'W'}';
