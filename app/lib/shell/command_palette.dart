import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ui/ui.dart';

/// The palette's sections, in this order.
enum CommandGroup { charts, views, time, settings }

class Command {
  const Command(this.label, this.run, {this.keys = '', this.alias = '', this.group = CommandGroup.views});
  final String label, keys;
  final CommandGroup group;

  /// More words that find it: the other languages' and names modes' spellings (C5: "navamsa", "D9", "नवांश").
  final String alias;
  final VoidCallback run;
}

/// Entries for what lives inside a view: the KP house
/// significators, ruling planets and cusps open the KP screen; the dasha timeline the Dasha screen. Labelled in the
/// UI language; also found by their English and Hindi wording.
List<Command> topicCommands(L l, {required VoidCallback kp, required VoidCallback dasha}) {
  final le = lookupL(const Locale('en')), lh = lookupL(const Locale('hi'));
  Command c(String Function(L) label, VoidCallback run, String prefix) =>
      Command('$prefix: ${label(l)}', run, alias: '${label(le)} ${label(lh)}', group: CommandGroup.views);
  return [
    for (final label in [(L x) => x.kpHouseSignificators, (L x) => x.kpTabRuling, (L x) => x.kpCuspsPlacidus])
      c(label, kp, l.kp),
    c((x) => x.timeDashaTimeline, dasha, l.dasha),
  ];
}

/// Text folded for search: lower case, IAST diacritics dropped, and the common Roman spelling variants merged
/// (sh/s, w/v, long vowels), so "dasha", "Daśā" and "DASA" all read "dasa".
String searchFold(String s) {
  const plain = {'ā': 'a', 'ī': 'i', 'ū': 'u', 'ṛ': 'r', 'ṝ': 'r', 'ḷ': 'l', 'ṅ': 'n', 'ñ': 'n', 'ṭ': 't', 'ḍ': 'd',
    'ṇ': 'n', 'ś': 's', 'ṣ': 's', 'ḥ': 'h', 'ṃ': 'm', 'ṁ': 'm', 'é': 'e', 'è': 'e'};
  final t = s.toLowerCase().split('').map((c) => plain[c] ?? c).join();
  return t.replaceAll('sh', 's').replaceAll('w', 'v').replaceAll('aa', 'a').replaceAll('ee', 'i').replaceAll('oo', 'u');
}

/// The commands whose label or alias holds every word of [query] (any order, folded by [searchFold]).
List<Command> paletteMatches(List<Command> commands, String query) {
  final words = searchFold(query).split(' ').where((w) => w.isNotEmpty);
  return commands.where((c) => words.every(searchFold('${c.label} ${c.alias}').contains)).toList();
}

/// Ctrl/Cmd+K: type to filter (every word must match), arrows to move, Enter to run, Esc to close.
Future<void> showCommandPalette(BuildContext context, List<Command> commands) async {
  final picked = await showDialog<Command>(
    context: context,
    builder: (_) => Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(top: 80, left: Space.xxl, right: Space.xxl),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600, maxHeight: 460), child: _Palette(commands)),
    ),
  );
  picked?.run();
}

class _Palette extends StatefulWidget {
  const _Palette(this.commands);
  final List<Command> commands;
  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  final _scroll = ScrollController();
  String _q = '';
  int _i = 0;

  /// The matches section by section, each in its given order.
  List<Command> get _hits {
    final m = paletteMatches(widget.commands, _q);
    return [for (final g in CommandGroup.values) ...m.where((c) => c.group == g)];
  }

  String _groupName(L l, CommandGroup g) => switch (g) {
        CommandGroup.charts => l.uxBGroupCharts,
        CommandGroup.views => l.uxBGroupViews,
        CommandGroup.time => l.uxBGroupTime,
        CommandGroup.settings => l.settings,
      };

  /// The list's rows: each section's header (its [CommandGroup]) before its commands.
  List<Object> _rows(List<Command> hits) {
    CommandGroup? g;
    return [
      for (final c in hits) ...[if (c.group != g) g = c.group, c],
    ];
  }

  void _move(int d, double extent) {
    setState(() => _i = (_i + d).clamp(0, _hits.isEmpty ? 0 : _hits.length - 1));
    if (!_scroll.hasClients) return;
    final p = _scroll.position, top = _rows(_hits).indexOf(_hits[_i]) * extent;
    if (top < p.pixels) _scroll.jumpTo(top);
    if (top + extent > p.pixels + p.viewportDimension) _scroll.jumpTo(top + extent - p.viewportDimension);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tok = context.tokens;
    final tt = Theme.of(context).textTheme;
    final hits = _hits;
    final rows = _rows(hits);
    final extent = tok.row + Space.m;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1, extent),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1, extent),
          },
          child: TextField(
            autofocus: true,
            decoration: InputDecoration(hintText: l.paletteHint, prefixIcon: const Icon(Icons.search), isDense: true),
            onChanged: (q) => setState(() {
              _q = q;
              _i = 0;
            }),
            onSubmitted: (_) {
              final h = _hits; // not the build's list: Enter can arrive before the rebuild for the last keystroke
              if (h.isNotEmpty) Navigator.pop(context, h[_i.clamp(0, h.length - 1)]);
            },
          ),
        ),
      ),
      Divider(height: 1, color: tok.line),
      Flexible(
        child: hits.isEmpty
            ? Padding(padding: const EdgeInsets.all(Space.xl), child: Text(l.noMatches, style: tt.bodyMedium))
            : ListView.builder(
                controller: _scroll,
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: Space.s),
                itemExtent: extent,
                itemCount: rows.length,
                itemBuilder: (_, row) {
                  final c = rows[row];
                  if (c is CommandGroup) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.l, 0),
                      child: Semantics(header: true, child: Text(_groupName(l, c).toUpperCase(), style: tt.labelSmall)),
                    );
                  }
                  c as Command;
                  final i = hits.indexOf(c);
                  return Ink(
                    color: i == _i ? tok.selection : null,
                    child: InkWell(
                      hoverColor: tok.hover,
                      onTap: () => Navigator.pop(context, c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.l),
                        child: Row(children: [
                          Expanded(child: Text(c.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodyMedium)),
                          if (c.keys.isNotEmpty) KeyCap(c.keys),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

/// A key label ("⌘K", "Ctrl+K") in a muted hairline box beside a control, never inside its label; nothing when
/// there is no key (touch devices).
class KeyCap extends StatelessWidget {
  const KeyCap(this.keys, {super.key});
  final String keys;

  @override
  Widget build(BuildContext context) => keys.isEmpty ? const SizedBox.shrink() : Container(
        margin: const EdgeInsets.only(left: Space.s),
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        decoration: BoxDecoration(
          border: Border.all(color: context.tokens.line),
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        // ⌘ ⇧ ⌥ are not in the bundled Noto fonts; macOS has them in Apple Symbols
        child: Text(keys, style: Theme.of(context).textTheme.labelSmall!.copyWith(
            fontFamilyFallback: [...?Theme.of(context).textTheme.labelSmall!.fontFamilyFallback, 'Apple Symbols'])),
      );
}
