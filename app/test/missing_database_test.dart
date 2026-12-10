import 'package:app/settings/missing_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a moved database that is gone: says where it was; "use default" opens the default', (t) async {
    String? chosen;
    await t.pumpWidget(MissingDatabaseApp(
      missing: '/Volumes/USB/phalit.db',
      defaultPath: '/Users/a/Documents/Phalit/phalit.db',
      onChoose: (p) => chosen = p,
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('/Volumes/USB/phalit.db'), findsOneWidget);
    expect(find.text('Locate file…'), findsOneWidget);
    await t.tap(find.text('Use the default database'));
    expect(chosen, '/Users/a/Documents/Phalit/phalit.db');
  });
}
