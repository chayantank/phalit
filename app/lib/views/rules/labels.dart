import 'package:app/l10n/app_localizations.dart';
import 'package:app/l10n/glossary.g.dart';
import 'package:app/src/rust/api/rules.dart';
import 'package:app/ui/ui.dart';

/// Engine reasons and "needs" tokens come in English from the bridge (shown as given).
String statusLabel(L l, RuleItem r) => switch (r.status) {
      RuleStatus.fired => l.rulesPresent,
      RuleStatus.notFired => r.reason.isEmpty ? l.rulesNotPresent : '${l.rulesNotPresent} (${r.reason})',
      RuleStatus.notComputable => '${l.notComputable}: ${r.reason}',
      RuleStatus.needs => l.rulesNeeds(r.needs.join(', ')),
    };

/// Display title: the yoga name (in Hindi where the content has it), or the reading's topic. A scheme named in the
/// title ("Khyati Yoga (PD twelve-bhava scheme, house 10)") is left to the Source line: "Khyati Yoga (house 10)"
///.
String ruleTitle(L l, RuleItem r, bool hi) => r.reading
    ? l.rulesGroup(r.group)
    : (hi && r.nameHi.isNotEmpty ? r.nameHi : r.name).replaceAll(RegExp(r'\(PD [^,()]*, '), '(');
String ruleText(RuleItem r, bool hi) => hi && r.textHi.isNotEmpty ? r.textHi : r.text;

/// Short book name for citations and the source filter: a modern book by its author ("B.V. Raman, Hindu Predictive
/// Astrology" -> "B.V. Raman"). Same as the report's citation (report_rs model.rs).
String bookOf(RuleSource s) => s.book.split(',').first.trim();

/// A citation ("Phaladeepika 26.3", or a book alone) with the book named in the UI language where the app has that
/// name: "फलदीपिका 26.3", "B.V. Raman ch. XX p. 110" -> "बी.वी. रमन अ. XX पृ. 110" in Hindi. The numbers stay, the
/// words around them (ch., p., v., item, Mishra numbering) follow the UI language; other books stay as written. Same
/// as cite_in in report_rs.
String bookIn(L l, String cite) {
  for (final (en, name) in [
    ('Brihat Parashara Hora Shastra', l.reportBookBphs),
    ('Phaladeepika', l.timePhaladeepika),
    ('Brihat Jataka', l.timeBrihatJataka),
    ('Surya Siddhanta', l.strengthSuryaSiddhanta),
    ('Muhurta Chintamani', l.bookMuhurtaChintamani),
    ('B.V. Raman', l.v102dBookRaman),
    ('Brihat Samhita', l.v102dBookBrihatSamhita),
    ('Saravali', l.v102dBookSaravali),
    ('Laghu Parashari', l.v102dBookLaghuParashari),
    ('Jataka Parijata', l.v102dBookJatakaParijata),
    ('Adawal', l.v102dBookAdawal),
    ('Monier-Williams', l.v102dBookMonierWilliams),
    ('Sewell and Dikshit', l.v102dBookSewellDikshit),
    ('P.V.R. Narasimha Rao', l.v102dBookNarasimhaRao),
  ]) {
    if (!cite.startsWith(en)) continue;
    final r = cite
        .substring(en.length)
        .replaceAll('(Mishra numbering)', '(${l.v102dRefMishra})')
        .replaceAll('ch.', l.v102dRefChapter)
        .replaceAll(' pp. ', ' ${l.v102dRefPage} ')
        .replaceAll(' p. ', ' ${l.v102dRefPage} ')
        .replaceAll(' item ', ' ${l.v102dRefItem} ');
    return name + (r.startsWith(' v.') ? ' ${l.v102dRefVerse}${r.substring(3)}' : r);
  }
  return cite;
}

/// A reference for readers: no remark in a closing parenthesis ("(effects 6.45)"; a verse number such as "(6.21)"
/// stays). Same as the report's citation (report_rs model.rs).
String refOf(RuleSource s) {
  final i = s.reference.indexOf(' (');
  final note = i >= 0 && s.reference.trimRight().endsWith(')') && s.reference.substring(i).contains(RegExp('[a-z]{4}'));
  return note ? s.reference.substring(0, i) : s.reference;
}

/// A glossary name from its English form, as the bridge sends it ("Ashlesha", "Sagittarius", "Jupiter").
String byEn(Terms t, G g, String en) => t.name(g, glossary[g.key]!.entries.where((e) => e.value.$1 == en).firstOrNull?.key ?? en);
