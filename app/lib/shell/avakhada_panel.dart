import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ui/ui.dart';
import 'panels.dart';

/// Avakhada values by row id (varna, yoni, gana, nadi, tatva, yunja, syllable) from the engine (decision L), in the
/// UI language; empty when the engine cannot say. Paya and vashya have no cited source yet, so the engine omits them.
Map<String, String> avakhadaOf(Focused f, bool hindi) {
  final v = f.view;
  if (v == null) return const {};
  try {
    final a = f.engine.avakhada(v.jdUt, f.rec.lat, f.rec.lon, f.profile.ayanamsa);
    return {for (final r in a.rows) r.id: hindi ? r.hi : r.en};
  } catch (_) {
    return const {};
  }
}

/// The Avakhada chakra of the natal chart [f] in two key / value columns (from 360 px); the rasi,
/// nakshatra and their lords come from the Moon.
class AvakhadaTable extends StatelessWidget {
  const AvakhadaTable(this.f, {super.key});
  final Focused f;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Terms.of(context);
    final a = avakhadaOf(f, t.hindi);
    final moon = f.view?.planets.firstWhere((p) => p.name == 'moon');
    return SingleChildScrollView(
      child: TwoColumns([
        (l.shellVarna, a['varna'] ?? '—'),
        (l.shellYoni, a['yoni'] ?? '—'),
        (l.shellGana, a['gana'] ?? '—'),
        (l.shellNadi, a['nadi'] ?? '—'),
        (l.shellTatva, a['tatva'] ?? '—'),
        (l.shellNameSyllable, a['syllable'] ?? '—'),
        // the Moon's sign and nakshatra beside their lords
        ('${l.sign} (${t.planet('moon')})', moon == null ? '—' : t.sign(moon.sign)),
        (l.shellRasiLord, moon == null ? '—' : t.planet(signLords[moon.sign])),
        (l.nakshatra, moon == null ? '—' : '${nakshatraOf(t, moon.lon)} ${moon.pada}'),
        (l.shellNakshatraLord, moon == null ? '—' : t.planet(moon.starLord)),
        (l.shellYunja, a['yunja'] ?? '—'),
      ]),
    );
  }
}
