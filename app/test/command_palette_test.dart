// Command palette topics: KP house significators,
// ruling planets and cusps, the dasha timeline, and every varga, in English and Hindi.
import 'package:app/data/db.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/settings/app_settings.dart';
import 'package:app/shell/app.dart';
import 'package:app/shell/command_palette.dart';
import 'package:app/shell/workspace.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_engine.dart';

void main() {
  for (final ui in ['en', 'hi']) {
    test('KP and dasha topics, $ui UI: found by English and Hindi words, open their screens', () {
      final opened = <String>[];
      final c = topicCommands(lookupL(Locale(ui)), kp: () => opened.add('kp'), dasha: () => opened.add('dasha'));
      String? hit(String q) {
        final h = paletteMatches(c, q);
        if (h.isEmpty) return null;
        h.first.run();
        return opened.removeLast();
      }

      for (final q in ['significator', 'house signif', 'ruling planets', 'cusps', 'Placidus', 'कारक', 'शासक ग्रह', 'भाव आरंभ']) {
        expect(hit(q), 'kp', reason: q);
      }
      for (final q in ['dasha timeline', 'timeline', 'दशा समयरेखा']) {
        expect(hit(q), 'dasha', reason: q);
      }
      expect(paletteMatches(c, 'significator').single.label,
          ui == 'en' ? 'KP: House significators, strongest first' : 'के.पी.: भाव कारक, सबसे बलवान पहले');
    });
  }

  testWidgets('every varga is in the palette by its D-number and its Hindi name', (t) async {
    final s = AppSettings(ChartDb.memory()..save(sampleChart()));
    await t.pumpWidget(KundliApp(settings: s, engine: FakeEngine(), dbPath: ':memory:'));
    await t.pumpAndSettle();
    final ws = t.state<WorkspaceState>(find.byType(Workspace));
    ws.openChart(s.db.list().first);
    await t.pumpAndSettle();
    final cmds = ws.commands();
    const hi = {2: 'होरा', 9: 'नवांश', 10: 'दशांश', 60: 'षष्ट्यंश'};
    for (final n in [1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60]) {
      expect(paletteMatches(cmds, 'D$n').map((c) => c.label), contains(startsWith('Varga: D$n ')), reason: 'D$n');
    }
    for (final MapEntry(key: n, value: q) in hi.entries) {
      expect(paletteMatches(cmds, q).map((c) => c.label), contains(startsWith('Varga: D$n ')), reason: q);
    }
  });
}
