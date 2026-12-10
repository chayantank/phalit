// A1/A2 of the accessibility checklist as a build gate: every text token >= 4.5:1 on the backgrounds it is used on,
// every meaningful line >= 3:1 on panels, in all four token sets.
import 'dart:io';

import 'package:app/theme/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

void main() {
  for (final (name, t) in [
    ('light', Tokens.light), ('dark', Tokens.dark), ('contrast light', Tokens.contrastLight),
    ('contrast dark', Tokens.contrastDark),
  ]) {
    test('$name: text and lines meet WCAG AA', () {
      for (final bg in [t.panel, t.sunken, t.selection, t.hover, t.canvas]) {
        for (final fg in [t.text, t.muted, t.accent]) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg on $bg');
        }
      }
      for (final tone in Tone.values) {
        expect(contrast(t.fg(tone), t.bg(tone)), greaterThanOrEqualTo(4.5), reason: '$tone on its background');
        expect(contrast(t.fg(tone), t.panel), greaterThanOrEqualTo(4.5), reason: '$tone on panel');
      }
      expect(contrast(t.transit, t.panel), greaterThanOrEqualTo(4.5));
      expect(contrast(t.panel, t.accent), greaterThanOrEqualTo(4.5), reason: 'filled button text');
      expect(contrast(t.panel, t.text), greaterThanOrEqualTo(4.5), reason: 'tooltip text');
      for (final bg in [t.panel, t.sunken, t.chartField]) {
        expect(contrast(t.lineStrong, bg), greaterThanOrEqualTo(3), reason: 'chart lines, control borders');
      }
      // the running row: text on `now`; chart labels: on the field, the lagna house tint (accent 8 %), selected
      // and hovered rows, the `now` row
      for (final fg in [t.text, t.muted]) {
        expect(contrast(fg, t.now), greaterThanOrEqualTo(4.5), reason: '$fg on now');
      }
      final lagnaTint = Color.alphaBlend(t.accent.withValues(alpha: .08), t.chartField);
      for (final fg in [t.text, t.muted, t.transit]) {
        expect(contrast(fg, t.chartField), greaterThanOrEqualTo(4.5), reason: '$fg on chartField');
        expect(contrast(fg, lagnaTint), greaterThanOrEqualTo(4.5), reason: '$fg on the lagna tint');
      }
      expect(t.planets.keys, ['sun', 'moon', 'mars', 'mercury', 'jupiter', 'venus', 'saturn', 'rahu', 'ketu']);
      for (final MapEntry(key: id, value: c) in t.planets.entries) {
        expect(t.planet(id), c);
        for (final bg in [t.panel, t.chartField, lagnaTint, t.selection, t.hover, t.now, t.sunken]) {
          expect(contrast(c, bg), greaterThanOrEqualTo(4.5), reason: '$id on $bg');
        }
      }
    });
  }

  test('theme: tokens reach ThemeData and the ColorScheme', () {
    final th = buildTheme(Brightness.dark);
    expect(th.extension<Tokens>()!.panel, Tokens.dark.panel);
    expect(th.colorScheme.outline, Tokens.dark.lineStrong);
    expect(th.textTheme.bodyMedium!.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(buildTheme(Brightness.light, hindi: true).textTheme.bodyMedium!.fontSize,
        greaterThan(th.textTheme.bodyMedium!.fontSize!));
    final touch = buildTheme(Brightness.light, touch: true).extension<Tokens>()!;
    expect((touch.row, touch.control), (44, 48)); // touch targets 48, rows 44
    // planet colours off (Display setting): every graha in the text colour
    final plain = buildTheme(Brightness.light, planetColours: false).extension<Tokens>()!;
    expect(plain.planet('jupiter'), Tokens.light.text);
    expect(Tokens.light.planet('jupiter'), const Color(0xFF806000));
    expect(Tokens.light.planet('lagna'), Tokens.light.text);
  });

  test('fallback fonts share Noto Sans vertical metrics (one baseline for Devanagari and digits)', () {
    // tool/match_font_metrics.py; rerun it after replacing a font
    (int, int) metrics(String f) {
      final d = ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync());
      for (var i = 0; i < d.getUint16(4); i++) {
        if (String.fromCharCodes(d.buffer.asUint8List(12 + 16 * i, 4)) == 'hhea') {
          final o = d.getUint32(12 + 16 * i + 8);
          return (d.getInt16(o + 4), d.getInt16(o + 6));
        }
      }
      throw StateError('no hhea in $f');
    }

    for (final f in ['NotoSansDevanagari-Regular', 'NotoSansDevanagari-Bold', 'NotoSansMath-Regular', 'NotoSansSymbols-Regular']) {
      expect(metrics('$f.ttf'), metrics('NotoSans-Regular.ttf'), reason: f);
    }
  });
}
