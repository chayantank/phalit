// The practice's generated monogram (the default logo): drawn by code from the name's initials, as SVG for the PDF
// (and the owner's comparison page) and as the same shapes on a canvas in the app. Pure Dart: no Flutter imports,
// so tool/monogram_options.dart can run it.
import 'dart:math' as math;

/// The three designs offered until the owner picks one (Settings › Your practice › Monogram).
enum MonogramStyle { ring, seal, disc }

/// The app's saffron (theme.dart accent, light) and its black-and-white version.
const saffron = 0xFF9C4A00;
const black = 0xFF000000;
const white = 0xFFFFFFFF;

/// One shape in a 100 × 100 box: a circle (outline when [fill] is null), a horizontal line, or text on a baseline.
sealed class MonoPart {
  const MonoPart();
}

class MonoCircle extends MonoPart {
  const MonoCircle(this.r, {this.stroke = 0, this.fill, this.ink = true, this.cx = 50, this.cy = 50});
  final double r, stroke, cx, cy;

  /// Filled with ink ([ink] true) or paper; null = outline only.
  final bool? fill;

  /// Outline in ink or in paper (on a filled disc).
  final bool ink;
}

class MonoLine extends MonoPart {
  const MonoLine(this.x1, this.x2, this.y, this.stroke, {this.ink = true});
  final double x1, x2, y, stroke;
  final bool ink;
}

class MonoText extends MonoPart {
  const MonoText(this.text, this.baseline, this.size, {this.ink = true});
  final String text;
  final double baseline, size;
  final bool ink;
}

// honorifics and titles are not initials ("Dr. Demo Kumar" → DK, "Acharya Demo Jyotish" → DJ)
const _titles = {'dr', 'pt', 'pandit', 'shri', 'sri', 'smt', 'acharya', 'prof', 'mr', 'mrs', 'ms', 'jyotishi'};

List<String> _words(String name, Set<String> titles, String Function(String) key) {
  final all = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final named = all.where((w) => !titles.contains(key(w.replaceAll('.', '')))).toList();
  return named.isEmpty ? all : named;
}

/// "Dr. Demo Kumar" → "DK": the first letters of the first and last names, titles left out.
String latinInitials(String name) {
  final w = _words(name, _titles, (s) => s.toLowerCase())
      .map((s) => s.replaceAll(RegExp(r'[^A-Za-z]'), ''))
      .where((s) => s.isNotEmpty)
      .toList();
  if (w.isEmpty) return '';
  return (w.length == 1 ? w.first[0] : w.first[0] + w.last[0]).toUpperCase();
}

/// The shapes of [style] for the initials. Latin only in the app ([deva] stays empty): Devanagari initials of a
/// name can spell an unrelated word.
List<MonoPart> monogramParts(MonogramStyle style, String latin, String deva) {
  final two = deva.isNotEmpty;
  // three letters are narrower than two
  double size(double base, String s) => s.runes.length > 2 ? base * 0.78 : base;
  switch (style) {
    // A: a fine double ring, the initials in the middle
    case MonogramStyle.ring:
      return [
        const MonoCircle(47, stroke: 3),
        const MonoCircle(41, stroke: 1),
        if (two) ...[
          MonoText(latin, 50, size(30, latin)),
          const MonoLine(36, 64, 59, 1),
          MonoText(deva, 82, size(20, deva)),
        ] else
          MonoText(latin, 62, size(36, latin)),
      ];
    // B: a seal: two rings with a ring of dots between them, Latin over a rule over Devanagari
    case MonogramStyle.seal:
      return [
        const MonoCircle(48, stroke: 1.5),
        const MonoCircle(38, stroke: 1.5),
        for (var i = 0; i < 24; i++) _dot(i * 15.0),
        if (two) ...[
          MonoText(latin, 50, size(24, latin)),
          const MonoLine(38, 62, 56, 0.8),
          MonoText(deva, 75, size(16, deva)),
        ] else
          MonoText(latin, 60, size(28, latin)),
      ];
    // C: a solid disc, the initials in paper colour, a fine paper ring inside the edge
    case MonogramStyle.disc:
      return [
        const MonoCircle(48, fill: true),
        const MonoCircle(43, stroke: 0.8, ink: false),
        if (two) ...[
          MonoText(latin, 52, size(30, latin), ink: false),
          MonoText(deva, 79, size(19, deva), ink: false),
        ] else
          MonoText(latin, 62, size(36, latin), ink: false),
      ];
  }
}

MonoCircle _dot(double deg) {
  final a = deg * math.pi / 180;
  return MonoCircle(1.1, fill: true, cx: 50 + 43 * math.cos(a), cy: 50 + 43 * math.sin(a));
}

String _hex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// The monogram as a standalone SVG (100 × 100 user units, [px] wide): saffron, or black when [bw].
String monogramSvg(MonogramStyle style, String latin, String deva, {bool bw = false, int px = 100}) {
  final ink = _hex(bw ? black : saffron);
  const paper = '#ffffff';
  String c(bool inInk) => inInk ? ink : paper;
  final b = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" width="$px" height="$px" viewBox="0 0 100 100">');
  for (final p in monogramParts(style, latin, deva)) {
    switch (p) {
      case final MonoCircle o:
        b.write('<circle cx="${_n(o.cx)}" cy="${_n(o.cy)}" r="${_n(o.r)}" ${o.fill == null //
            ? 'fill="none" stroke="${c(o.ink)}" stroke-width="${_n(o.stroke)}"' : 'fill="${c(o.fill!)}"'}/>');
      case final MonoLine o:
        b.write('<line x1="${_n(o.x1)}" y1="${_n(o.y)}" x2="${_n(o.x2)}" y2="${_n(o.y)}" stroke="${c(o.ink)}" '
            'stroke-width="${_n(o.stroke)}"/>');
      case final MonoText o:
        b.write('<text x="50" y="${_n(o.baseline)}" text-anchor="middle" font-family="Noto Sans, Noto Sans Devanagari" '
            'font-weight="bold" font-size="${_n(o.size)}" fill="${c(o.ink)}">${_esc(o.text)}</text>');
    }
  }
  b.write('</svg>');
  return b.toString();
}

String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
