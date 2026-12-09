// Compact controls in every theme and both scripts: Devanagari must not clip or ride high.
// Rendered on macOS; `flutter test --update-goldens test/ui/controls_golden_test.dart` after looking at them.
import 'package:app/ui/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _sheet(bool hindi) {
  String s(String en, String hi) => hindi ? hi : en;
  return Padding(
    padding: const EdgeInsets.all(Space.m),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Space.m, children: [
      Wrap(spacing: Space.m, runSpacing: Space.m, crossAxisAlignment: WrapCrossAlignment.center, children: [
        FilledButton(onPressed: () {}, child: Text(s('New chart 12', 'नई कुंडली 12'))),
        OutlinedButton(onPressed: () {}, child: Text(s('Skip', 'छोड़ें'))),
        TextButton(onPressed: () {}, child: Text(s('Open', 'खोलें'))),
        IconButton(onPressed: () {}, icon: const Icon(Icons.settings_outlined)),
        SegmentedButton(
          segments: [
            ButtonSegment(value: 0, label: Text(s('Male', 'पुरुष'))),
            ButtonSegment(value: 1, label: Text(s('Female', 'स्त्री'))),
            ButtonSegment(value: 2, label: Text(s('Not given', 'नहीं बताया'))),
          ],
          selected: const {1},
          onSelectionChanged: (_) {},
        ),
        FilterChip(label: Text(s('Degrees 30°', 'अंश 30°')), selected: true, onSelected: (_) {}),
        FilterChip(label: Text(s('Transit', 'गोचर')), selected: false, onSelected: (_) {}),
        OptionChip(label: s('Varga', 'वर्ग'), value: 9, items: {9: s('D9 Navamsa', 'D9 नवांश')}, onChanged: (_) {}),
        StatusTag(s('favourable', 'शुभ'), tone: Tone.good),
      ]),
      Builder(builder: (context) => SizedBox(
        width: 420,
        height: context.tokens.row * 4 + 12,
        child: DenseTable(
          columns: [Col(s('Body', 'ग्रह')), Col(s('Sign', 'राशि')), Col(s('Degree', 'अंश'), numeric: true), Col(s('Nakshatra', 'नक्षत्र'))],
          rows: [
            DenseRow([s('Su', 'सू'), s('Capricorn', 'मकर'), '1°01′11″', s('Uttara Ashadha', 'उत्तराषाढ़ा')]),
            DenseRow([s('Ju', 'गु'), s('Aries', 'मेष'), '25°03′00″', s('Bharani', 'भरणी')], strong: true),
            DenseRow([s('Ke', 'के'), s('Sagittarius', 'धनु'), '11°16′12″', s('Moola', 'मूल')]),
          ],
        ),
      )),
    ]),
  );
}

void main() {
  for (final (name, b, hc) in [('light', Brightness.light, false), ('dark', Brightness.dark, false), ('contrast', Brightness.light, true)]) {
    for (final touch in [false, true]) {
      testWidgets('controls $name${touch ? ' touch' : ''}', (t) async {
        t.view.physicalSize = Size(touch ? 2600 : 2200, touch ? 1300 : 700);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Column(children: [
            for (final hindi in [false, true])
              Theme(
                data: buildTheme(b, highContrast: hc, hindi: hindi, touch: touch),
                child: Builder(builder: (c) => Material(color: c.tokens.panel, child: _sheet(hindi))),
              ),
          ]),
        ));
        if (touch) {
          // decision K: 48 dp targets, 44 dp rows on touch
          expect(t.getSize(find.byType(FilledButton).first).height, greaterThanOrEqualTo(48));
          expect(t.getSize(find.byType(IconButton).first).height, greaterThanOrEqualTo(48));
          expect(t.getSize(find.byType(SegmentedButton<int>).first).height, greaterThanOrEqualTo(48));
          expect(t.getSize(find.byType(FilterChip).first).height, greaterThanOrEqualTo(48));
        } else {
          expect(t.getSize(find.byType(FilledButton).first).height, 28, reason: 'desktop density unchanged');
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/controls_$name${touch ? '_touch' : ''}.png'));
      });
    }
  }
}
