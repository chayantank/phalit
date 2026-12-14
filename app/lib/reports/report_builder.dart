import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../data/db.dart';
import '../data/engine.dart';
import '../l10n/app_localizations.dart';
import '../platform/share.dart'; // android hook
import '../settings/app_settings.dart';
import '../settings/branding_fields.dart';
import '../settings/profiles.dart';
import '../shell/shortcuts.dart';
import '../entry/form_row.dart';
import '../ui/ui.dart';
import '../views/rules/matchmaking_view.dart' show MatchPartnerPicker;
import 'sharing.dart';

/// Pages of a PDF: its page objects. Null when none are visible (a writer that packs objects into compressed streams).
int? pdfPageCount(Uint8List pdf) {
  final n = RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(latin1.decode(pdf)).length;
  return n == 0 ? null : n;
}

/// A file name without the characters file systems refuse or read as paths ("Ram S/O Shyam" -> "Ram S_O Shyam").
String safeFileName(String name) =>
    name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').replaceFirst(RegExp(r'^[.\s]+'), '_').trim();

/// `Ramesh_Kumar_Client_brief_2026-12-10.pdf`: name, report type and date, spaces as `_`, safe on every file system
/// (no trailing dot, at most 60 characters a part). A clash with a saved file is left to the save dialog, which asks
/// or numbers it.
String reportFileName(String name, String type, DateTime day) {
  String part(String s) {
    final p = safeFileName(s.trim()).replaceAll(RegExp(r'\s+'), '_').replaceAll(RegExp(r'[.]+$'), '');
    return p.length > 60 ? p.substring(0, 60) : p;
  }

  final ymd = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  final base = [part(name), part(type), ymd].where((s) => s.isNotEmpty).join('_');
  return '$base.pdf';
}

/// The command that opens [path] in the system PDF viewer's print flow: (executable, arguments, environment).
/// On Windows the path reaches PowerShell only through an environment variable, so a chart name with spaces, `$`,
/// `;`, backticks or quotes is never parsed as PowerShell code.
(String, List<String>, Map<String, String>) printCommand(TargetPlatform platform, String path) => switch (platform) {
      TargetPlatform.macOS => ('open', [path], const {}),
      TargetPlatform.windows => (
          'powershell',
          ['-NoProfile', '-NonInteractive', '-Command', r'Start-Process -LiteralPath $env:PHALIT_PDF -Verb Print'],
          {'PHALIT_PDF': path},
        ),
      _ => ('xdg-open', [path], const {}),
    };

/// The engine's sex words from the chart's 'm' / 'f'.
String? sexWord(String? s) => switch (s) { 'm' => 'male', 'f' => 'female', _ => null };

/// Report languages, each in its own script.
const reportLanguages = {'en': 'English', 'hi': 'हिन्दी', 'ta': 'தமிழ்'};

/// The builder's page groups for the unticked pages; every report page is in one (tested).
const pageGroups = {
  'basics': ['cover', 'birth', 'positions', 'positions_lords', 'avakhada', 'panchang', 'notes', 'provenance'],
  'charts': ['charts', 'chandra', 'bhava_chalit', 'vargas', 'match'],
  'timing': ['dasha_current', 'dasha_table', 'transit'],
  'detailed': ['shadbala', 'ashtakavarga', 'kp', 'yogas_key', 'yogas', 'phal', 'explain'],
};

/// Report builder: a model is an ordered page list (tick, drag to reorder), live preview 300 ms after a
/// change, language, paper, theme, colour or black and white, the family block, a partner for the match page, and
/// Print / Save PDF / Share / E-mail. The phone picks model, language and paper only, then sends it on WhatsApp (D7).
/// It opens on the client's last report (model, language, options; [ReportSent]); every report sent is logged.
class ReportBuilder extends StatefulWidget {
  const ReportBuilder({super.key, required this.chart, required this.engine, required this.settings, this.model = 'brief',
      this.resend = false});
  final ChartRecord chart;
  final Engine engine;
  final AppSettings settings;

  /// The model it opens on, when the client was sent no report before.
  final String model;

  /// Make the client's last report again, sensitive and broad readings as they were, and open the send sheet.
  final bool resend;

  @override
  State<ReportBuilder> createState() => _ReportBuilderState();
}

class _ReportBuilderState extends State<ReportBuilder> {
  late final _models = {for (final m in widget.engine.reportModels()) m.id: m.pages};
  late String _model = widget.model;
  // the ticked pages in print order; the others wait under their group
  late List<String> _pages;
  String? _lang; // null until the UI language is known
  String _paper = 'a4', _theme = 'plain';
  bool _bw = false;
  late String _style = widget.settings.chartStyle.name;
  // sensitive and broad rules stay out of a report unless ticked for this report
  bool _sensitive = false, _broad = false;

  /// Readings page: every reading, or the summary (the client brief's default).
  bool _phalFull = false;
  String? _partner;
  late final _client = TextEditingController(text: widget.chart.name);
  // the family block is kept with the chart (settings key family:<id>)
  late final Map<String, TextEditingController> _family = () {
    final saved = jsonDecode(widget.settings.db.setting('family:${widget.chart.id}') ?? '{}') as Map;
    return {for (final k in ['father', 'mother', 'gotra']) k: TextEditingController(text: '${saved[k] ?? ''}')};
  }();
  ReportPreview? _preview;
  int _page = 0, _run = 0;
  bool _busy = false, _stale = false;
  String? _error;
  Timer? _debounce;
  // the preview's pages are coarse (thumbnails, a placeholder); a page shown large is rendered finer, once per preview
  static const _coarsePpi = 60.0, _finePpi = 250.0;
  final _fine = <int, Future<Uint8List?>>{};
  // phone layout: the pages swipe, a tap reads one full screen; the options fold away above them
  final _pageView = PageController();
  bool _optionsOpen = false;
  // desktop preview: null fits the whole page, else the page width as a multiple of the panel width (1 = fit width)
  double? _scale = 1;

  late bool _sendOnRender = widget.resend;

  @override
  void initState() {
    super.initState();
    _pick(_model);
    if (widget.settings.db.reportsFor(widget.chart.id).firstOrNull case final last?) {
      _apply(last.options, all: widget.resend);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _render());
  }

  /// The choices that make this report again (logged with each report sent).
  Map<String, Object?> get _options => {
        'model': _model, 'pages': _pages, 'lang': _lang, 'paper': _paper, 'theme': _theme, 'bw': _bw, 'style': _style,
        'phal_full': _phalFull, 'partner': _partner, 'sensitive': _sensitive, 'broad': _broad,
      };

  /// A logged report's choices, those this app still knows. [all]: its sensitive and broad readings too (a resend);
  /// otherwise they stay off, as for every new report.
  void _apply(Map<String, Object?> o, {required bool all}) {
    if (o['model'] case final String m when _models.containsKey(m)) _pick(m);
    if (o['pages'] case final List p) {
      _pages = [for (final x in p) if (x is String && _models['all']!.contains(x)) x];
    }
    if (o['lang'] case final String v when reportLanguages.containsKey(v)) _lang = v;
    if (o['paper'] case final String v when const ['a4', 'us-letter', 'a5'].contains(v)) _paper = v;
    if (o['theme'] case final String v when const ['plain', 'traditional', 'saffron'].contains(v)) _theme = v;
    if (o['style'] case final String v when const ['north', 'south', 'east'].contains(v)) _style = v;
    if (o['bw'] case final bool v) _bw = v;
    if (o['phal_full'] case final bool v) _phalFull = v;
    if (o['partner'] case final String v when widget.settings.db.get(v) != null) _partner = v;
    if (all) {
      _sensitive = o['sensitive'] == true;
      _broad = o['broad'] == true;
    }
  }

  /// A model's pages ticked in its order.
  void _pick(String model) {
    _model = model;
    _phalFull = model != 'brief';
    _pages = [...?_models[model]];
  }

  /// ⌘+ / ⌘− zoom the desktop preview; from Fit page, ⌘+ goes to Fit width.
  void _zoomBy(double f) => setState(() => _scale = _scale == null ? (f > 1 ? 1 : null) : (_scale! * f).clamp(0.5, 3.0));

  @override
  void dispose() {
    _debounce?.cancel();
    _client.dispose();
    for (final c in _family.values) {
      c.dispose();
    }
    _pageView.dispose();
    super.dispose();
  }

  /// Any change makes the preview stale; it renders again 300 ms after the last change.
  void _changed([VoidCallback? f]) {
    setState(() {
      f?.call();
      _preview = null;
      _fine.clear();
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _render);
  }

  ChartRecord? get _partnerRec => _partner == null ? null : widget.settings.db.get(_partner!);

  String _birth(ChartRecord c) => birthText(c, weekday: Terms(hindi: _lang == 'hi'));

  ReportSpec _spec() {
    final c = widget.chart, s = widget.settings, p = chartProfile(c), o = _partnerRec;
    final now = DateTime.now();
    final pages = [for (final x in _pages) if (x != 'match' || o != null) x];
    return ReportSpec(
      model: _model,
      pages: pages,
      paper: _paper,
      theme: _theme,
      bw: _bw,
      father: _family['father']!.text.trim(),
      mother: _family['mother']!.text.trim(),
      gotra: _family['gotra']!.text.trim(),
      partner: o == null
          ? null
          : ReportPartner(name: o.name, birthLocal: _birth(o), place: o.placeFor(hindi: _lang == 'hi'), sex: sexWord(o.sex),
              jdUt: o.jdUt, lat: o.lat, lon: o.lon),
      lang: _lang!,
      chartStyle: _style,
      serif: false,
      includeSensitive: _sensitive,
      includeBroad: _broad,
      phalFull: _phalFull,
      draftNotice: s.draftNotice,
      practiceName: s.practiceName,
      practiceTitle: s.practiceTitle,
      practiceNameHi: s.practiceNameHi,
      practiceTitleHi: s.practiceTitleHi,
      practicePhone: s.practicePhone,
      practiceEmail: s.practiceEmail,
      practiceWebsite: s.practiceWebsite,
      practiceAddress: s.practiceAddress,
      practiceLogo: s.practiceLogoOrMonogram(bw: _bw),
      practiceWordmark: s.practiceWordmark,
      practiceSignature: s.practiceSignature,
      preparedBy: s.preparedBy,
      clientName: _client.text.trim().isEmpty ? c.name : _client.text.trim(),
      birthLocal: _birth(c),
      place: c.placeFor(hindi: _lang == 'hi'),
      sex: sexWord(c.sex),
      accuracy: c.accuracy,
      jdUt: c.jdUt,
      lat: c.lat,
      lon: c.lon,
      // a typed zone is no IANA zone: the report uses the chart's stored offset
      tz: c.tzZone == 'manual' ? null : c.tzZone,
      offsetS: c.utcOffsetS,
      ayanamsa: p.ayanamsa,
      trueNode: p.trueNode,
      dashaYear: p.year,
      nowJd: jdFromUtc(now.toUtc()),
      generatedOn: dmy(now),
    );
  }

  /// One render at a time (an engine call cannot be cancelled): a change during it renders once more after it, and
  /// the renders in between never start.
  Future<Uint8List?> _render() async {
    if (!mounted || _lang == null) return null;
    if (_busy) {
      _stale = true;
      return null;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      while (true) {
        _stale = false;
        _run++;
        final p = await widget.engine.renderReportPreview(_spec(), ppi: _coarsePpi);
        if (!mounted) return null;
        if (_stale) continue;
        setState(() {
          _preview = p;
          _fine.clear();
          _page = _page.clamp(0, p.pages.length - 1);
        });
        if (_sendOnRender) {
          _sendOnRender = false;
          WidgetsBinding.instance.addPostFrameCallback((_) => _sendSheet());
        }
        return p.pdf;
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Page [i] rendered fine from the engine's last compile; null (the coarse page stays) while a render runs, on an
  /// error, or when a render started since replaced that compile.
  Future<Uint8List?> _finePage(int i) => _fine[i] ??= () async {
    final run = _run;
    if (_busy || _preview == null) return null;
    try {
      final b = await widget.engine.renderReportPage(i, _finePpi);
      return run == _run ? b : null;
    } catch (_) {
      return null;
    }
  }();

  /// Page [i] as large as it is shown: fine once rendered, decoded at [width] (the coarse page until then).
  Widget _pageImage(ReportPreview pv, int i, {double? width}) => FutureBuilder<Uint8List?>(
    future: _finePage(i),
    builder: (context, s) => Image.memory(
      s.data ?? pv.pages[i],
      gaplessPlayback: true,
      width: width,
      fit: BoxFit.contain,
      cacheWidth: width == null ? null : (width * MediaQuery.devicePixelRatioOf(context)).round(),
      semanticLabel: '${L.of(context).flowPdfTitle} ${i + 1}',
    ),
  );

  /// Page [i] full screen: swipe, pinch or double-tap to zoom; back on the page it was left on.
  void _read(int i) {
    final pv = _preview;
    if (pv == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ReportPageViewer(
        pages: pv.pages, initial: i, fine: _finePage, title: widget.chart.name, onPage: _go, onShare: _sendSheet),
    ));
  }

  /// The report types as a sheet, each with a line on what it holds (a bare list of names said too little).
  Future<void> _pickType(Map<String, String> models) async {
    final l = L.of(context);
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
              child: Text(l.pol2ReportType, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            for (final MapEntry(key: id, value: name) in models.entries)
              ListTile(
                key: ValueKey('type $id'),
                title: Text(name),
                subtitle: Text(l.pol2ReportTypeInfo(id)),
                selected: id == _model,
                trailing: id == _model ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, id),
              ),
          ]),
        ),
      ),
    );
    if (id != null && id != _model && mounted) _changed(() => _pick(id));
  }

  String get _clientName => _client.text.trim().isEmpty ? widget.chart.name : _client.text.trim();

  String get _fileName => reportFileName(_clientName, L.of(context).reportModel(_model), DateTime.now());

  /// Save (desktop: a save dialog; Android: the share sheet), Share (the OS share sheet) or Print (the system PDF
  /// viewer, whose print dialog prints it; Android's share sheet carries the print service).
  Future<void> _out(String how) async {
    if (how != 'print') return _send(how == 'share' ? SendWay.share : SendWay.save);
    if (_busy) return;
    final l = L.of(context);
    final m = ScaffoldMessenger.of(context);
    final b = _preview?.pdf ?? await _render();
    if (b == null) return;
    try {
      final f = File('${(await getTemporaryDirectory()).path}/$_fileName');
      await f.writeAsBytes(b, flush: true);
      final (cmd, args, env) = printCommand(defaultTargetPlatform, f.path);
      await Process.run(cmd, args, environment: env);
      m.showSnackBar(SnackBar(content: Text(l.reportPrintOpened)));
    } catch (e) {
      m.showSnackBar(errorSnack(m, l.exportFailed, e));
    }
  }

  /// The send sheet ([pickSendWay]), then that way.
  Future<void> _sendSheet() async {
    final w = await pickSendWay(context, widget.chart);
    if (w != null && mounted) await _send(w);
  }

  /// Sends the PDF [w]'s way and logs it for the client (the next report opens on these choices; "resend" makes it
  /// again). Desktop e-mail: a mailto link cannot carry a file, so the PDF is saved first and the user attaches it.
  Future<void> _send(SendWay w) async {
    if (_busy) return;
    final l = L.of(context);
    final m = ScaffoldMessenger.of(context);
    final c = widget.chart;
    final phone = phoneOf(c);
    try {
      if (w == SendWay.copy && phone != null) {
        await Clipboard.setData(ClipboardData(text: phone));
        m.showSnackBar(SnackBar(content: Text(l.sendNumberCopied)));
        if (mounted) await _sendSheet(); // back to the sheet: WhatsApp next
        return;
      }
      if (w == SendWay.chat && phone != null) {
        if (!await openLink(waLink(phone))) m.showSnackBar(SnackBar(content: Text(l.sendNoWhatsApp)));
        return;
      }
      final b = _preview?.pdf ?? await _render();
      if (b == null || !mounted) return;
      final name = _fileName;
      final subject = '${l.reportModel(_model)} · $_clientName';
      final String via;
      switch (w) {
        case SendWay.whatsapp when await sendToWhatsApp(b, name):
          via = 'whatsapp';
        case SendWay.whatsapp:
          // said before the share sheet covers the screen, not after it
          m.showSnackBar(SnackBar(content: Text(l.sendNoWhatsApp), duration: const Duration(seconds: 3)));
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          if (!await shareFile(b, name, 'application/pdf')) return; // closed without picking an app: not logged
          via = 'share';
        case SendWay.email when shareInsteadOfSave:
          await sendByEmail(b, name, email: c.email, subject: subject);
          via = 'email';
        case SendWay.email:
          final saved = await FilePicker.saveFile(fileName: name, bytes: b, mimeType: 'application/pdf');
          if (saved == null) return;
          via = 'email';
          final ok = await openLink(mailtoLink(c.email ?? '', subject, l.sendEmailBody(name)));
          final path = saved.isScheme('file') ? saved.toFilePath() : '$saved';
          m.showSnackBar(SnackBar(content: Text(ok ? l.sendAttachSaved(path) : l.sendNoMailApp)));
        case SendWay.save when !shareInsteadOfSave:
          if (await FilePicker.saveFile(fileName: name, bytes: b, mimeType: 'application/pdf') == null) return;
          m.showSnackBar(SnackBar(content: Text(l.flowPdfSaved)));
          via = 'save';
        case SendWay.share || SendWay.save: // Android saves through the share sheet
          if (!await shareFile(b, name, 'application/pdf')) return;
          via = 'share';
        case SendWay.chat || SendWay.copy:
          return;
      }
      widget.settings.db.logReport(ReportSent(chartId: c.id, model: _model, fileName: name, via: via, options: _options));
    } catch (e) {
      m.showSnackBar(errorSnack(m, l.exportFailed, e));
    }
  }

  /// Show page [i] (the ‹ › buttons, a thumbnail, a swipe).
  void _go(int i) {
    setState(() => _page = i);
    if (_pageView.hasClients && _pageView.page?.round() != i) _pageView.jumpToPage(i);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900, phone = width < 600;
    // the option chips fit the app bar only with room for them at this text size (200 % tablet overflowed by 74 px)
    final chipsInBar = wide && width / MediaQuery.textScalerOf(context).scale(1) >= 1100;
    final tt = Theme.of(context).textTheme;
    _lang ??= switch (widget.settings.language ?? Localizations.localeOf(context).languageCode) {
      'hi' => 'hi',
      'ta' => 'ta',
      _ => 'en',
    };
    final models = {for (final id in _models.keys) if (id != 'all') id: l.reportModel(id)};
    final papers = {for (final p in ['a4', 'us-letter', 'a5']) p: l.reportPaperName(p.replaceAll('-', '_'))};
    final themes = {for (final t in ['plain', 'traditional', 'saffron']) t: l.reportThemeName(t)};
    final styles = {'north': l.styleNorth, 'south': l.styleSouth, 'east': l.styleEast};
    Widget choice<T>(String label, T value, Map<T, String> options, ValueChanged<T> set) =>
        FormRow(label, Segments(value: value, options: options, onChanged: (v) => _changed(() => set(v))));
    Widget toggle(String title, bool value, ValueChanged<bool> set, {String? hint}) => SwitchListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: hint == null ? null : Text(hint),
      value: value,
      onChanged: (v) => _changed(() => set(v)),
    );
    Widget field(String label, TextEditingController c, [VoidCallback? also]) => FormRow(
        label,
        TextField(controller: c, onChanged: (_) {
          also?.call();
          _changed();
        }));
    void saveFamily() => widget.settings.db.setSetting('family:${widget.chart.id}',
        jsonEncode({for (final e in _family.entries) e.key: e.value.text.trim()}));
    final c = widget.chart;

    // model, language, paper and theme: the top bar on desktop, else above the options
    final chips = [
      if (phone)
        ActionChip(
          key: const ValueKey('reportType'),
          label: Text('${l.pol2ReportType}: ${models[_model]} ▾'),
          onPressed: () => _pickType(models),
        )
      else
        OptionChip(label: l.reportModelLabel, value: _model, items: models, onChanged: (v) => _changed(() => _pick(v))),
      OptionChip(label: l.flowReportLanguage, value: _lang!, items: reportLanguages, onChanged: (v) => _changed(() => _lang = v)),
      OptionChip(label: l.reportPaper, value: _paper, items: papers, onChanged: (v) => _changed(() => _paper = v)),
      if (!phone)
        OptionChip(label: l.reportTheme, value: _theme, items: themes, onChanged: (v) => _changed(() => _theme = v)),
    ];

    // the ticked pages first, in print order and draggable; then the rest under four groups
    Widget pageTile(String id, {Widget? handle}) => Material(
      key: ValueKey(id),
      type: MaterialType.transparency,
      child: CheckboxListTile(
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        value: handle != null,
        onChanged: (v) => _changed(() => v! ? _pages.add(id) : _pages.remove(id)),
        title: Text(l.reportPage(id)),
        secondary: handle,
      ),
    );
    final rest = [...?_models['all']]..removeWhere(_pages.contains);
    Widget groupHeader(String g) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: Space.l), child: SectionHeader(l.uxEPageGroup(g)));
    final pageList = PanelFrame(
      title: l.reportPages,
      padding: EdgeInsets.zero,
      child: ListView(
        children: [
          groupHeader('report'),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (a, b) => _changed(() => _pages.insert(b, _pages.removeAt(a))),
            children: [
              for (final (i, id) in _pages.indexed)
                pageTile(id, handle: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle, size: 18))),
            ],
          ),
          for (final MapEntry(key: g, value: ids) in pageGroups.entries)
            if (rest.any(ids.contains)) ...[
              groupHeader(g),
              for (final id in rest)
                if (ids.contains(id)) pageTile(id),
            ],
        ],
      ),
    );

    final others = {for (final o in widget.settings.db.list()) if (o.id != c.id) o.id: o.name};
    final options = PanelFrame(
      title: l.flowReportOptions,
      child: ListView(
        children: [
          if (!chipsInBar) Wrap(spacing: Space.s, runSpacing: Space.s, children: chips),
          choice(l.reportColour, _bw, {false: l.reportColour, true: l.reportBw}, (v) => _bw = v),
          choice(l.chartStyle, _style, styles, (v) => _style = v),
          FormRow(
            l.flowContent,
            // list tiles paint on a Material; the panel's own background would hide their hover
            Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  toggle(l.flowIncludeSensitive, _sensitive, (v) => _sensitive = v, hint: l.flowSensitiveHint),
                  toggle(l.flowIncludeBroad, _broad, (v) => _broad = v),
                ],
              ),
            ),
          ),
          if (_pages.contains('phal'))
            choice(l.reportPhalDetail, _phalFull, {false: l.reportPhalSummary, true: l.reportPhalFull}, (v) => _phalFull = v),
          if (_pages.contains('match')) ...[
            SectionHeader(l.reportPartner),
            MatchPartnerPicker(charts: others, value: _partner, onChanged: (id) => _changed(() => _partner = id)),
            if (_partner == null) Text(l.reportPartnerNeeded, style: tt.bodySmall?.copyWith(color: tok.warn)),
          ],
          SectionHeader(l.flowClient),
          field(l.flowClientName, _client),
          FormRow(
            l.flowBorn,
            Text(
              '${birthText(c, weekday: Terms.of(context))}  ·  ${placeTextOf(Terms.of(context), c)}  ·  ${profileName(l, profileById(c.profileId))}',
              style: tt.bodySmall,
            ),
          ),
          SectionHeader(l.reportFamily),
          field(l.reportFather, _family['father']!, saveFamily),
          field(l.reportMother, _family['mother']!, saveFamily),
          field(l.reportGotra, _family['gotra']!, saveFamily),
          SectionHeader(l.brandYourPractice),
          BrandingFields(settings: widget.settings, onChanged: _changed, preview: false),
        ],
      ),
    );

    final pv = _preview;
    final kb = pv == null ? 0 : (pv.pdf.length / 1024).ceil();
    Widget thumb(int i) => Semantics(
      button: true,
      selected: i == _page,
      label: '${i + 1}',
      child: GestureDetector(
        onTap: () => _go(i),
        child: Container(
          margin: const EdgeInsets.only(right: Space.s),
          decoration: BoxDecoration(border: Border.all(color: i == _page ? tok.accent : tok.line, width: i == _page ? 2 : 1)),
          // decoded at the strip's height, not the page's
          child: Image.memory(pv!.pages[i], gaplessPlayback: true, fit: BoxFit.fitHeight,
              cacheHeight: (64 * MediaQuery.devicePixelRatioOf(context)).round()),
        ),
      ),
    );
    final preview = PanelFrame(
      title: l.flowPdfTitle,
      actions: [
        if (pv != null && !phone) ...[
          if (_scale != null && _scale != 1) Text('${(_scale! * 100).round()} %', style: tt.labelSmall),
          Tooltip(
            message: '${cmdLabel('+')} / ${cmdLabel('−')}',
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(l.uxEFitWidth)),
                ButtonSegment(value: false, label: Text(l.uxEFitPage)),
              ],
              selected: {_scale != null},
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              onSelectionChanged: (v) => setState(() => _scale = v.first ? 1 : null),
            ),
          ),
        ],
        if (pv != null && pv.pages.length > 1) ...[
          IconButton(
            tooltip: '‹',
            icon: const Icon(Icons.chevron_left, size: 18),
            onPressed: _page > 0 ? () => _go(_page - 1) : null,
          ),
          Text('${_page + 1} / ${pv.pages.length}', style: tt.labelSmall),
          IconButton(
            tooltip: '›',
            icon: const Icon(Icons.chevron_right, size: 18),
            onPressed: _page < pv.pages.length - 1 ? () => _go(_page + 1) : null,
          ),
        ],
      ],
      child: Stack(
        children: [
          if (_error != null)
            ErrorState(_error!)
          else if (pv == null)
            // it renders by itself (300 ms after a change): say so, there is no button to press
            Padding(padding: const EdgeInsets.only(top: Space.xxl), child: EmptyState(l.flowRendering))
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // who and what the report is first; its size is a detail
                Text('$_clientName · ${models[_model]}', key: const ValueKey('reportHeadline'), style: tt.titleMedium),
                Semantics(
                  liveRegion: true,
                  child: Text('${l.flowPdfInfo(pv.pages.length, kb)} · ${l.reportTapToRead}',
                      style: tt.labelSmall?.copyWith(color: tok.muted)),
                ),
                const SizedBox(height: Space.m),
                Expanded(
                  child: phone
                      // a page per screen at the full width, scrolled down; swipe between pages, tap to read it
                      ? PageView.builder(
                          controller: _pageView,
                          itemCount: pv.pages.length,
                          onPageChanged: (i) => setState(() => _page = i),
                          itemBuilder: (_, i) => LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              // the whole page area takes the tap, not only the drawn page
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _read(i),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(minHeight: box.maxHeight),
                                  child: _pageImage(pv, i, width: box.maxWidth),
                                ),
                              ),
                            ),
                          ),
                        )
                      // the real page as Typst renders it: the whole page, or at the panel width (× zoom) and scrolled
                      : LayoutBuilder(builder: (context, box) {
                          final page = MouseRegion(
                            cursor: SystemMouseCursors.zoomIn,
                            child: GestureDetector(
                              onTap: () => _read(_page),
                              child: _pageImage(pv, _page, width: _scale == null ? null : box.maxWidth * _scale!),
                            ),
                          );
                          return _scale == null
                              ? Center(child: page)
                              : SingleChildScrollView(
                                  key: ValueKey(_page), // a new page starts at its top
                                  child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: page),
                                );
                        }),
                ),
                if (!phone && pv.pages.length > 1) ...[
                  const SizedBox(height: Space.s),
                  SizedBox(
                    height: 64,
                    child: ListView(scrollDirection: Axis.horizontal, children: [for (var i = 0; i < pv.pages.length; i++) thumb(i)]),
                  ),
                ],
              ],
            ),
          if (_busy) const LoadingState(),
        ],
      ),
    );

    final share = shareInsteadOfSave ? l.flowSharePdf : l.flowSavePdf;
    return CallbackShortcuts(
      bindings: {
        cmd(LogicalKeyboardKey.keyS): () => _out('save'),
        cmd(LogicalKeyboardKey.keyP): () => _out('print'),
        cmd(LogicalKeyboardKey.equal): () => _zoomBy(1.25),
        cmd(LogicalKeyboardKey.minus): () => _zoomBy(0.8),
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: tok.canvas,
          appBar: AppBar(
            // phone: the preview's headline names the client and the type; Share is the bar at the bottom
            title: Text(phone ? l.flowReport : '${l.flowReport} · ${c.name}', overflow: TextOverflow.ellipsis),
            actions: phone
                ? [if (_busy) Text(l.flowRendering, style: tt.labelSmall), const SizedBox(width: Space.l)]
                : [
                    if (chipsInBar) ...[for (final w in chips) Padding(padding: const EdgeInsets.only(right: Space.s), child: w)],
                    const SizedBox(width: Space.m),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _out('print'),
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: Text(l.reportPrint),
                    ),
                    const SizedBox(width: Space.s),
                    // Android tablet: the send sheet (WhatsApp first); desktop: Save, and Share opens the sheet (e-mail,
                    // save, the system share) in the room the Share button had
                    Tooltip(
                      message: cmdLabel('S'),
                      child: FilledButton(onPressed: _busy ? null : (shareInsteadOfSave ? _sendSheet : () => _out('save')),
                          child: Text(share)),
                    ),
                    const SizedBox(width: Space.s),
                    if (!shareInsteadOfSave)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _sendSheet,
                        icon: const Icon(Icons.ios_share, size: 18),
                        label: Text(l.reportShare),
                      ),
                    const SizedBox(width: Space.m),
                  ],
          ),
          bottomNavigationBar: phone
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.m),
                    // one tap to WhatsApp (Android); the other ways in the sheet beside it
                    child: Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('sendPrimary'),
                          onPressed: _busy ? null : () => _send(shareInsteadOfSave ? SendWay.whatsapp : SendWay.save),
                          icon: Icon(shareInsteadOfSave ? Icons.send : Icons.save_alt),
                          label: Text(shareInsteadOfSave ? l.sendWhatsApp : l.flowSavePdf),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      IconButton.outlined(
                        key: const ValueKey('sendMore'),
                        tooltip: l.sendMore,
                        onPressed: _busy ? null : _sendSheet,
                        icon: const Icon(Icons.more_horiz),
                      ),
                    ]),
                  ),
                )
              : null,
          body: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: phone
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // model, language and paper in one folded line (D7: no editing on the phone)
                      Material(
                        color: tok.panel,
                        child: ListTile(
                          title: Text(l.flowReportOptions),
                          subtitle: Text('${models[_model]} · ${reportLanguages[_lang]} · ${papers[_paper]}'),
                          trailing: Icon(_optionsOpen ? Icons.expand_less : Icons.expand_more),
                          onTap: () => setState(() => _optionsOpen = !_optionsOpen),
                        ),
                      ),
                      if (_optionsOpen)
                        Padding(
                          padding: const EdgeInsets.all(Space.s),
                          child: Wrap(spacing: Space.s, runSpacing: Space.s, children: chips),
                        ),
                      const SizedBox(height: Space.m),
                      Expanded(child: preview),
                    ],
                  )
                : width >= 1400 // below, the page list and options stack so the page gets the width
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 280, child: pageList),
                      const SizedBox(width: Space.m),
                      Expanded(child: preview),
                      const SizedBox(width: Space.m),
                      SizedBox(width: 340, child: options),
                    ],
                  )
                : wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 360,
                        child: Column(children: [
                          Expanded(flex: 2, child: pageList),
                          const SizedBox(height: Space.m),
                          Expanded(flex: 3, child: options),
                        ]),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(child: preview),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(child: pageList),
                          const SizedBox(width: Space.m),
                          Expanded(child: options),
                        ]),
                      ),
                      const SizedBox(height: Space.m),
                      Expanded(flex: 2, child: preview),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The report's pages full screen: swipe between them, pinch or double-tap to zoom (a zoomed page pans instead of
/// swiping). Each page shows fine once [fine] renders it, the coarse page until then.
class ReportPageViewer extends StatefulWidget {
  const ReportPageViewer({
    super.key,
    required this.pages,
    required this.initial,
    required this.fine,
    required this.title,
    this.onPage,
    this.onShare,
  });
  final List<Uint8List> pages;
  final int initial;
  final Future<Uint8List?> Function(int) fine;
  final String title;

  /// The page shown, as it changes.
  final ValueChanged<int>? onPage;

  /// Sends the report (the send sheet), from the page being read.
  final VoidCallback? onShare;

  @override
  State<ReportPageViewer> createState() => _ReportPageViewerState();
}

class _ReportPageViewerState extends State<ReportPageViewer> {
  late final _pages = PageController(initialPage: widget.initial);
  final _zoom = TransformationController();
  late int _page = widget.initial;
  bool _zoomed = false;
  Offset _tap = Offset.zero;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  /// Double-tap: 2.5 x around the tapped point, or back to the whole page.
  void _toggleZoom() => setState(() {
    const s = 2.5;
    _zoom.value = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(-_tap.dx * (s - 1), -_tap.dy * (s - 1), 0, 1)
            ..scaleByDouble(s, s, 1, 1));
    _zoomed = !_zoomed;
  });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final n = widget.pages.length;
    return Scaffold(
      backgroundColor: context.tokens.sunken,
      appBar: AppBar(
        title: Text('${widget.title} · ${_page + 1} / $n', overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.onShare != null)
            IconButton(
              key: const ValueKey('viewerShare'),
              tooltip: l.reportShare,
              icon: const Icon(Icons.share),
              onPressed: widget.onShare,
            ),
        ],
      ),
      body: PageView.builder(
        controller: _pages,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: n,
        onPageChanged: (i) {
          setState(() {
            _page = i;
            _zoom.value = Matrix4.identity();
            _zoomed = false;
          });
          widget.onPage?.call(i);
        },
        itemBuilder: (_, i) => GestureDetector(
          onDoubleTapDown: (d) => _tap = d.localPosition,
          onDoubleTap: _toggleZoom,
          child: InteractiveViewer(
            maxScale: 6,
            panEnabled: _zoomed,
            transformationController: i == _page ? _zoom : null,
            onInteractionEnd: (_) => setState(() => _zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01),
            child: Center(
              child: FutureBuilder<Uint8List?>(
                future: widget.fine(i),
                builder: (_, s) => Image.memory(
                  s.data ?? widget.pages[i],
                  gaplessPlayback: true,
                  semanticLabel: '${l.flowPdfTitle} ${i + 1}',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
