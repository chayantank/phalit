import 'dart:math' as math;

import 'package:flutter/foundation.dart' show mergeSort;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/theme.dart';

/// One entry of a panel picker: what it shows, the aliases it is also found by (shown muted: "D9 · नवांश"), and
/// the group it is listed under.
class PanelChoice {
  const PanelChoice(this.label, {this.hint = '', this.group = '', this.chip});
  final String label, hint, group;

  /// A common choice: also a chip with this short text at the top of the picker (D1, D9, D10, Chalit).
  final String? chip;
}

/// Put above a pane's content by a layout: the [PanelFrame] inside turns its title into a ▾ picker
/// of [choices], gets ‹ › ([onCycle]) and a ⋮ menu (add a panel below, remove). Only the
/// outermost frame takes it: a frame hides the host from its content.
class PanelHost extends InheritedWidget {
  const PanelHost({
    super.key,
    required this.choices,
    required ValueChanged<int> this.onPick,
    this.onCycle,
    this.onAdd,
    this.onRemove,
    required super.child,
  });
  const PanelHost._none({required super.child})
    : choices = const [],
      onPick = null,
      onCycle = null,
      onAdd = null,
      onRemove = null;
  final List<PanelChoice> choices;
  final ValueChanged<int>? onPick;
  final ValueChanged<int>? onCycle;
  final ValueChanged<int>? onAdd;
  final VoidCallback? onRemove;

  static PanelHost? of(BuildContext context) {
    final h = context.dependOnInheritedWidgetOfExactType<PanelHost>();
    return h?.onPick == null ? null : h;
  }

  @override
  bool updateShouldNotify(PanelHost old) => true;
}

/// A panel: one title bar (title + actions) over its content, framed by a hairline. The title is the only title:
/// the content must not repeat it, and a host pane must not add another above it.
///
///   PanelFrame(title: 'Positions', actions: [OptionChip(...)], child: DenseTable(...))
///
/// In a layout ([PanelHost]) the title is a ▾ picker with search; [picks] adds the panel's own entries to it
/// (e.g. the vargas of a chart panel) and [onCycle] replaces the layout's ‹ › with the panel's own (D9 → D10).
/// [tabs]: tab labels shown in the title bar instead of the title ([tab] selected, [onTab] switches).
///
/// In a bounded height (a docked pane) the content fills the rest of the panel, so a [DenseTable] scrolls under
/// its sticky header; in a scrolling list the panel takes its content's height.
class PanelFrame extends StatelessWidget {
  const PanelFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.padding = const EdgeInsets.all(Space.m),
    this.picks = const [],
    this.onCycle,
    this.tabs,
    this.tab = 0,
    this.onTab,
  });
  final String title;
  final List<Widget> actions;
  final Widget child;

  /// Content padding; EdgeInsets.zero for edge-to-edge tables.
  final EdgeInsets padding;
  final List<(PanelChoice, VoidCallback)> picks;
  final ValueChanged<int>? onCycle;
  final List<String>? tabs;
  final int tab;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final host = PanelHost.of(context);
    final cycle = onCycle ?? host?.onCycle;
    final entries = [
      ...picks,
      if (host != null)
        for (final (i, c) in host.choices.indexed) (c, () => host.onPick!(i)),
    ];
    // ‹ › and ⋮: 48 dp on touch (phone and tablet both use the mobile shell's full-width panels)
    final box = t.touch ? t.control : t.control - 4;
    Widget icon(IconData i, String tip, VoidCallback on) => IconButton(
      icon: Icon(i, size: 16, color: t.muted),
      tooltip: tip,
      onPressed: on,
      visualDensity: box == t.control ? VisualDensity.standard : VisualDensity.compact,
      constraints: BoxConstraints.tightFor(width: box, height: box),
      padding: EdgeInsets.zero,
    );
    final titleText = tabs == null
        ? Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall)
        : const SizedBox.shrink();
    final head = entries.isEmpty
        ? Semantics(header: true, child: titleText)
        : Builder(
            builder: (context) => Semantics(
              header: true,
              button: true,
              label: '$title, ${L.of(context).uiChangePanel}',
              child: InkWell(
                onTap: () => _openPicker(context, entries),
                borderRadius: BorderRadius.circular(Radii.control),
                child: Container(
                  constraints: BoxConstraints(minHeight: t.touch ? t.control : 0, minWidth: t.touch ? t.control : 0), // 48 dp on touch (▾ alone beside tabs too)
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('▾ ', style: tt.titleSmall!.copyWith(color: t.muted)),
                      if (tabs == null) Flexible(child: ExcludeSemantics(child: titleText)),
                    ],
                  ),
                ),
              ),
            ),
          );
    final l = host == null && cycle == null ? null : L.of(context);
    final lead = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tabs == null) Flexible(child: head) else head, // beside tabs: unflexed, the row is laid out unbounded
        if (cycle != null) ...[
          const SizedBox(width: Space.s),
          icon(Icons.chevron_left, l!.uiPrevious, () => cycle(-1)),
          icon(Icons.chevron_right, l.uiNext, () => cycle(1)),
        ],
      ],
    );
    final header = Container(
      constraints: BoxConstraints(minHeight: t.header),
      padding: const EdgeInsets.symmetric(horizontal: Space.m),
      decoration: BoxDecoration(
        color: t.sunken,
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: Row(
        children: [
          if (tabs == null)
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: lead),
            )
          else
            // with tabs the lead is only ▾ (and ‹ ›): not Flexible, which would take half the row from the tabs
            lead,
          if (tabs != null)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (i, s) in tabs!.indexed)
                      Padding(
                        padding: const EdgeInsets.only(left: Space.s),
                        child: Semantics(
                          selected: i == tab,
                          button: true,
                          child: InkWell(
                            onTap: onTab == null ? null : () => onTab!(i),
                            child: Container(
                              constraints: BoxConstraints(minHeight: t.touch ? t.control : 0),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.xs),
                              decoration: BoxDecoration(
                                color: i == tab ? t.panel : null,
                                border: i == tab ? Border.all(color: t.line) : null,
                                borderRadius: BorderRadius.circular(Radii.control),
                              ),
                              child: Text(s, style: tt.titleSmall!.copyWith(color: i == tab ? t.text : t.muted)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          for (final a in actions)
            Padding(
              padding: const EdgeInsets.only(left: Space.s),
              child: a,
            ),
          if (host != null && (host.onAdd != null || host.onRemove != null))
            PopupMenuButton<int>(
              tooltip: l!.uiPanelMenu,
              icon: Icon(Icons.more_vert, size: 16, color: t.muted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              style: IconButton.styleFrom(
                visualDensity: VisualDensity.compact,
                minimumSize: Size(box, box),
                fixedSize: Size(box, box),
              ),
              onSelected: (v) => v == 0
                  ? _openPicker(context, [for (final (i, c) in host.choices.indexed) (c, () => host.onAdd!(i))])
                  : host.onRemove!(),
              itemBuilder: (_) => [
                if (host.onAdd != null) PopupMenuItem(value: 0, height: t.control, child: Text(l.shellAddBelow)),
                if (host.onRemove != null) PopupMenuItem(value: 1, height: t.control, child: Text(l.shellRemovePane)),
              ],
            ),
        ],
      ),
    );
    final body = Padding(
      padding: padding,
      child: host == null ? child : PanelHost._none(child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line),
      ),
      child: LayoutBuilder(
        builder: (context, c) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            header,
            if (c.maxHeight.isFinite) Expanded(child: body) else body,
          ],
        ),
      ),
    );
  }
}

/// The ▾ picker: a 320 px popover under the title with a search field (label and aliases), grouped entries.
void _openPicker(BuildContext context, List<(PanelChoice, VoidCallback)> entries) {
  final box = context.findRenderObject()! as RenderBox;
  final at = box.localToGlobal(Offset(0, box.size.height));
  final screen = MediaQuery.sizeOf(context);
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => Stack(
      children: [
        Positioned(
          left: math.max(0, math.min(at.dx, screen.width - 328)),
          top: math.min(at.dy, screen.height - 200),
          child: _Picker(entries, maxHeight: math.max(160, math.min(420, screen.height - at.dy - 8))),
        ),
      ],
    ),
  );
}

class _Picker extends StatefulWidget {
  const _Picker(this.entries, {required this.maxHeight});
  final List<(PanelChoice, VoidCallback)> entries;
  final double maxHeight;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String q = '';

  void _pick((PanelChoice, VoidCallback) e) {
    Navigator.of(context).pop();
    e.$2();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final words = q.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    String text((PanelChoice, VoidCallback) e) => '${e.$1.label} ${e.$1.hint}'.toLowerCase();
    // a whole word first (AV -> Ashtakavarga), then a word's start (av -> Avakhada), then anywhere; stable
    int rank((PanelChoice, VoidCallback) e) {
      final tokens = text(e).split(RegExp(r'[\s()·,]+'));
      return words.every(tokens.contains)
          ? 0
          : words.every((w) => tokens.any((x) => x.startsWith(w)))
          ? 1
          : 2;
    }

    final hits = [
      for (final e in widget.entries)
        if (words.every(text(e).contains)) e,
    ];
    if (words.isNotEmpty) mergeSort(hits, compare: (a, b) => rank(a) - rank(b));
    return Material(
      color: t.panel,
      elevation: 2,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: t.lineStrong),
        borderRadius: BorderRadius.circular(Radii.panel),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 320, minWidth: 320, maxHeight: widget.maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: TextField(
                autofocus: !t.touch, // a phone's keyboard would cover the list it filters
                decoration: InputDecoration(
                  isDense: true,
                  hintText: L.of(context).uiFindPanel,
                  prefixIcon: const Icon(Icons.search, size: 16),
                ),
                onChanged: (s) => setState(() => q = s),
                onSubmitted: (_) => hits.isEmpty ? null : _pick(hits.first),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: Space.s),
                children: [
                  if (words.isEmpty && widget.entries.any((e) => e.$1.chip != null))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
                      child: Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          for (final e in widget.entries)
                            if (e.$1.chip case final c?)
                              ActionChip(label: Text(c), tooltip: e.$1.label, onPressed: () => _pick(e)),
                        ],
                      ),
                    ),
                  for (final (i, e) in hits.indexed) ...[
                    if (words.isEmpty && e.$1.group.isNotEmpty && (i == 0 || hits[i - 1].$1.group != e.$1.group))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, Space.xs),
                        child: Text(e.$1.group, style: tt.labelMedium),
                      ),
                    InkWell(
                      onTap: () => _pick(e),
                      child: Container(
                        constraints: BoxConstraints(minHeight: t.row + 4),
                        padding: const EdgeInsets.symmetric(horizontal: Space.l),
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(e.$1.label, style: tt.bodySmall, overflow: TextOverflow.ellipsis),
                            ),
                            if (e.$1.hint.isNotEmpty)
                              Flexible(
                                child: Text(e.$1.hint, style: tt.labelSmall, overflow: TextOverflow.ellipsis),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A heading inside a panel, above a group of rows or a sub-table. Muted, small, never bigger than the panel title.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
    child: Row(
      children: [
        Expanded(
          child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.labelMedium)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// [child] laid out at least [min] logical px tall (scaled with the text size); scrolls when the pane is shorter,
/// instead of overflowing (short windows, landscape phones, large text).
Widget minHeight(double min, Widget child) => LayoutBuilder(
  builder: (context, c) {
    final h = math.max(c.maxHeight.isFinite ? c.maxHeight : 0.0, min * MediaQuery.textScalerOf(context).scale(1));
    return SingleChildScrollView(
      child: SizedBox(height: h, child: child),
    );
  },
);

/// A page's scroll padding: [all] round, plus the bottom inset the phone shell keeps for its floating time pill
/// (MediaQuery padding), so the last rows scroll clear of it; a bare explicit padding would drop that inset.
EdgeInsets scrollPad(BuildContext context, [double all = Space.m]) =>
    EdgeInsets.fromLTRB(all, all, all, all + MediaQuery.paddingOf(context).bottom);
