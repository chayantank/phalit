import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ui/ui.dart';
import 'app_settings.dart';
import 'monogram.dart';

/// The practice's name and title in the UI language (the Hindi ones in the Hindi UI when given).
extension PracticeText on AppSettings {
  bool _hindi(BuildContext c) => Localizations.localeOf(c).languageCode == 'hi';
  String nameIn(BuildContext c) => practiceNameFor(hindi: _hindi(c));
  String titleIn(BuildContext c) => practiceTitleFor(hindi: _hindi(c));
}

/// The generated monogram, drawn from the same shapes as its SVG (monogram.dart): in the accent, or [ink].
class Monogram extends StatelessWidget {
  const Monogram({super.key, required this.style, required this.latin, this.deva = '', this.size = 28, this.ink});
  final MonogramStyle style;
  final String latin, deva;
  final double size;
  final Color? ink;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: _MonogramPainter(style, latin, deva, ink ?? context.tokens.accent, context.tokens.panel),
        ),
      );
}

class _MonogramPainter extends CustomPainter {
  _MonogramPainter(this.style, this.latin, this.deva, this.ink, this.paper);
  final MonogramStyle style;
  final String latin, deva;
  final Color ink, paper;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    Color c(bool inInk) => inInk ? ink : paper;
    for (final p in monogramParts(style, latin, deva)) {
      switch (p) {
        case final MonoCircle o:
          final paint = Paint()..isAntiAlias = true;
          if (o.fill case final f?) {
            paint.color = c(f);
          } else {
            paint
              ..color = c(o.ink)
              ..style = PaintingStyle.stroke
              ..strokeWidth = o.stroke * k;
          }
          canvas.drawCircle(Offset(o.cx * k, o.cy * k), o.r * k, paint);
        case final MonoLine o:
          canvas.drawLine(Offset(o.x1 * k, o.y * k), Offset(o.x2 * k, o.y * k),
              Paint()..color = c(o.ink)..strokeWidth = o.stroke * k);
        case final MonoText o:
          final tp = TextPainter(
            text: TextSpan(
              text: o.text,
              style: TextStyle(fontFamily: 'NotoSans', fontFamilyFallback: const ['NotoSansDevanagari'],
                  fontWeight: FontWeight.w700, fontSize: o.size * k, height: 1, color: c(o.ink)),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(50 * k - tp.width / 2, o.baseline * k - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
          tp.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_MonogramPainter old) =>
      (old.style, old.latin, old.deva, old.ink, old.paper) != (style, latin, deva, ink, paper);
}

/// The practice's logo: the uploaded image, else the monogram from its initials. Nothing without a name or logo.
class PracticeLogo extends StatelessWidget {
  const PracticeLogo(this.settings, {super.key, this.size = 28, this.ink});
  final AppSettings settings;
  final double size;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final main = latinInitials(s.practiceName);
    final mono = s.practiceName.isEmpty
        ? SizedBox.square(dimension: size)
        : Monogram(style: s.monogramStyle, latin: main, deva: '', size: size, ink: ink);
    final logo = s.practiceLogo;
    if (logo.isEmpty) return mono;
    // an SVG logo has no bitmap preview in the app (the PDF uses it): the monogram stands in
    return Image.memory(logo, height: size, width: size, fit: BoxFit.contain, errorBuilder: (_, _, _) => mono);
  }
}

/// The practice mark: logo and name (and the title under it when [title]); the app name when no practice is set.
class PracticeMark extends StatelessWidget {
  const PracticeMark(this.settings, {super.key, this.size = 28, this.title = true, this.style, this.nameLines = 1});
  final AppSettings settings;
  final double size;
  final bool title;

  /// A long name wraps to this many lines, then ends in "…".
  final int nameLines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final name = settings.nameIn(context);
    final nameStyle = style ?? tt.titleMedium;
    if (name.isEmpty && settings.practiceLogo.isEmpty) return Text(L.of(context).appTitle, style: nameStyle);
    final t = settings.titleIn(context);
    return Tooltip(
      message: [name, t].where((x) => x.isNotEmpty).join(' · '),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PracticeLogo(settings, size: size),
        const SizedBox(width: Space.m),
        Flexible(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name.isEmpty ? L.of(context).appTitle : name,
                style: nameStyle, maxLines: nameLines, overflow: TextOverflow.ellipsis),
            if (title && t.isNotEmpty)
              Text(t, style: tt.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }
}

/// The report letterhead as it prints (report_rs common.typ): logo, name, title, contact line, address, a rule (the
/// wordmark in place of logo and name when set); always on white paper in the light theme.
class LetterheadPreview extends StatelessWidget {
  const LetterheadPreview(this.settings, {super.key, required this.hindi});
  final AppSettings settings;

  /// As a Hindi report prints it (the Hindi name and title when given).
  final bool hindi;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final name = s.practiceNameFor(hindi: hindi);
    final title = s.practiceTitleFor(hindi: hindi);
    final contact = [s.practicePhone, s.practiceEmail, s.practiceWebsite].where((x) => x.isNotEmpty).join(' · ');
    return Theme(
      data: buildTheme(Brightness.light, hindi: hindi),
      child: Builder(builder: (context) {
        final tok = context.tokens;
        final tt = Theme.of(context).textTheme;
        final muted = tt.bodySmall!.copyWith(color: tok.muted);
        final wordmark = s.practiceWordmark;
        final nameText = Text(name, style: tt.titleLarge!.copyWith(color: tok.accent));
        final lines = [
          if (title.isNotEmpty) Text(title, style: tt.bodyMedium),
          if (contact.isNotEmpty) Text(contact, style: muted),
          if (s.practiceAddress.isNotEmpty) Text(s.practiceAddress, style: muted),
        ];
        return Container(
          padding: const EdgeInsets.all(Space.xl),
          decoration: BoxDecoration(color: tok.panel, border: Border.all(color: tok.line)),
          child: name.isEmpty && wordmark.isEmpty
              ? Text(L.of(context).brandNameNeeded, style: muted)
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (wordmark.isEmpty)
                    Row(children: [
                      PracticeLogo(s, size: 56, ink: tok.accent),
                      const SizedBox(width: Space.l),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [nameText, ...lines])),
                    ])
                  else ...[
                    // an SVG has no bitmap in the app (the PDF prints it): the logo and name stand in
                    Image.memory(wordmark, height: 64, alignment: AlignmentDirectional.centerStart,
                        errorBuilder: (_, _, _) => Row(children: [
                              PracticeLogo(s, size: 56, ink: tok.accent),
                              const SizedBox(width: Space.l),
                              Flexible(child: nameText),
                            ])),
                    const SizedBox(height: Space.s),
                    ...lines,
                  ],
                  const SizedBox(height: Space.m),
                  Divider(height: 1, thickness: 1, color: tok.accent),
                ]),
        );
      }),
    );
  }
}
