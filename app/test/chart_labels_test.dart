import 'package:app/charts/chart_data.dart';
import 'package:app/data/db.dart';
import 'package:app/l10n/terms.dart';
import 'package:app/settings/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

/// G21: chart labels in their own language, apart from the UI language.
void main() {
  tearDown(() => AppSettings(ChartDb.memory())); // back to "as the UI" for the other tests

  test('chart-label language: Devanagari in an English UI, Latin in a Hindi one, and kept', () {
    final db = ChartDb.memory();
    const sun = ChartBody(abbr: 'Su', sign: 1, states: {BodyState.retrograde});
    final s = AppSettings(db);
    expect(s.chartLabels, isNull);
    final ui = Terms(hindi: false).abbr(G.graha, 'sun');

    s.chartLabels = 'hi';
    expect(sun.label(script: ChartScript.latin), isNot(contains('Su'))); // the English UI asks for Latin: Devanagari wins
    expect(sun.label(script: ChartScript.latin), contains(devanagariMarkers[BodyState.retrograde]!));
    expect(markerWord(BodyState.combust, ChartScript.latin), isNot('combust'));
    expect(Terms(hindi: false).abbr(G.graha, 'sun'), isNot(ui));

    s.chartLabels = 'en';
    expect(sun.label(script: ChartScript.devanagari), startsWith('Su'));
    expect(Terms(hindi: true).abbr(G.graha, 'sun'), ui);

    expect(AppSettings(db).chartLabels, 'en'); // stored with the other settings, applied on open
    expect(chartLabelScript, ChartScript.latin);
    s.chartLabels = null;
    expect((chartLabelScript, Terms.labelsHindi), (null, null));
  });
}
