import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../entry/form_row.dart';
import '../ui/ui.dart';
import 'app_settings.dart';
import 'monogram.dart';
import 'practice.dart';

enum BrandingPart { practice, report }

const _maxImageBytes = 2 * 1024 * 1024;

/// Your practice (the report letterhead and the app's practice mark): name, title, both in Hindi, contact, logo or
/// monogram, signature, "Prepared by"; saved in settings as it is typed. With [preview], the letterhead beside the
/// fields (wide) or below them (narrow).
class BrandingFields extends StatefulWidget {
  const BrandingFields({super.key, required this.settings, this.onChanged, this.preview = true, this.part});
  final AppSettings settings;
  final VoidCallback? onChanged;
  final bool preview;

  /// Only the who (name, title, contact: [BrandingPart.practice]) or only the report's look (logo, signature,
  /// notices: [BrandingPart.report]), as Settings' pages on a phone split them; null: all. Both show the preview.
  final BrandingPart? part;

  @override
  State<BrandingFields> createState() => _BrandingFieldsState();
}

class _BrandingFieldsState extends State<BrandingFields> {
  String? _error;

  void _changed() {
    setState(() {}); // the preview
    widget.onChanged?.call();
  }

  Future<void> _pickImage(void Function(Uint8List) save) async {
    final l = L.of(context);
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['png', 'jpg', 'jpeg', 'svg']);
      if (f == null) return;
      final b = await f.readAsBytes();
      if (b.length > _maxImageBytes) {
        setState(() => _error = l.flowLogoTooBig);
        return;
      }
      save(b);
      _error = null;
      _changed();
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  // one node, so a screen reader names the empty field by its label
  // the keyboard for the field, the phone's own details offered (the astrologer's), Next to the following field
  Widget _text(String label, String value, void Function(String) save,
          {String? hint, TextInputType type = TextInputType.text, String? fill, bool last = false}) =>
      MergeSemantics(child: FormRow(
        label,
        TextFormField(
          initialValue: value,
          keyboardType: type,
          autofillHints: [?fill],
          textCapitalization: type == TextInputType.text || type == TextInputType.name
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          decoration: InputDecoration(hintText: hint),
          onChanged: (v) {
            save(v.trim());
            _changed();
          },
        ),
      ));

  Widget _image(String label, Uint8List bytes, String none, String set, String choose, String remove,
          void Function(Uint8List) save, {Widget? preview}) =>
      FormRow(
        label,
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ?preview,
          Text(bytes.isNotEmpty ? set : none, style: Theme.of(context).textTheme.bodySmall),
          OutlinedButton(onPressed: () => _pickImage(save), child: Text(choose)),
          if (bytes.isNotEmpty)
            TextButton(
              onPressed: () {
                save(Uint8List(0));
                _changed();
              },
              child: Text(remove),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = widget.settings;
    final tt = Theme.of(context).textTheme;
    final (logo, wordmark) = (s.practiceLogo, s.practiceWordmark);
    final initials = (latinInitials(s.practiceName), '');
    final who = widget.part != BrandingPart.report, look = widget.part != BrandingPart.practice;
    final fields = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (who) ...[
      _text(l.brandName, s.practiceName, (v) => s.practiceName = v, type: TextInputType.name, fill: AutofillHints.name),
      _text(l.brandTitle, s.practiceTitle, (v) => s.practiceTitle = v, hint: l.brandTitleHint),
      _text(l.brandNameHi, s.practiceNameHi, (v) => s.practiceNameHi = v),
      _text(l.brandTitleHi, s.practiceTitleHi, (v) => s.practiceTitleHi = v),
      Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: Text(l.brandHindiHelp, style: tt.labelSmall),
      ),
      _text(l.brandPhone, s.practicePhone, (v) => s.practicePhone = v,
          type: TextInputType.phone, fill: AutofillHints.telephoneNumber),
      _text(l.brandEmail, s.practiceEmail, (v) => s.practiceEmail = v,
          type: TextInputType.emailAddress, fill: AutofillHints.email),
      _text(l.brandWebsite, s.practiceWebsite, (v) => s.practiceWebsite = v, type: TextInputType.url, fill: AutofillHints.url),
      _text(l.brandAddress, s.practiceAddress, (v) => s.practiceAddress = v,
          type: TextInputType.streetAddress, fill: AutofillHints.fullStreetAddress, last: true),
      ],
      if (look) ...[
      _image(l.flowLogo, logo, l.flowNoLogo, l.flowLogoSet((logo.length / 1024).ceil()), l.flowChooseLogo,
          l.flowRemoveLogo, (b) => s.practiceLogo = b,
          preview: logo.isEmpty ? null : PracticeLogo(s, size: 32)),
      _image(l.brandWordmark, wordmark, l.brandNoWordmark, l.brandWordmarkSet((wordmark.length / 1024).ceil()),
          l.brandChooseWordmark, l.brandRemoveWordmark, (b) => s.practiceWordmark = b,
          preview: wordmark.isEmpty
              ? null
              : Image.memory(wordmark, height: 32, errorBuilder: (_, _, _) => const SizedBox.shrink())),
      Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: Text(l.brandLogoHelp, style: tt.labelSmall),
      ),
      if (logo.isEmpty)
        FormRow(
          l.brandMonogram,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: Space.m, runSpacing: Space.s, children: [
              for (final (st, name) in [
                (MonogramStyle.ring, l.brandMonogramRing),
                (MonogramStyle.seal, l.brandMonogramSeal),
                (MonogramStyle.disc, l.brandMonogramDisc),
              ])
                ChoiceChip(
                  selected: s.monogramStyle == st,
                  avatar: Monogram(style: st, latin: initials.$1.isEmpty ? 'K' : initials.$1, size: 20),
                  label: Text(name),
                  onSelected: (_) {
                    s.monogramStyle = st;
                    _changed();
                  },
                ),
            ]),
            const SizedBox(height: Space.xs),
            Text(l.brandMonogramHelp, style: tt.labelSmall),
          ]),
        ),
      _image(l.brandSignature, s.practiceSignature, l.brandNoSignature, l.brandSignatureSet, l.brandChooseSignature,
          l.brandRemoveSignature, (b) => s.practiceSignature = b),
      // label left, switch right
      Material(
        type: MaterialType.transparency, // on the panel's box: the ink shows
        child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.brandPreparedBy, style: tt.labelMedium),
        value: s.preparedBy,
        onChanged: (v) {
          s.preparedBy = v;
          _changed();
        },
      )),
      Material(
        type: MaterialType.transparency, // on the panel's box: the ink shows
        child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.brandDraftNotice, style: tt.labelMedium),
        subtitle: Text(l.brandDraftNoticeHelp, style: tt.labelSmall),
        value: s.draftNotice,
        onChanged: (v) {
          s.draftNotice = v;
          _changed();
        },
      )),
      ],
      if (_error != null) Notice(_error!, tone: Tone.bad),
    ]);
    if (!widget.preview) return fields;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    final preview = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.brandPreview, style: tt.labelMedium),
      const SizedBox(height: Space.s),
      LetterheadPreview(s, hindi: hindi),
    ]);
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 860
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: fields),
              const SizedBox(width: Space.xl),
              SizedBox(width: 360, child: preview),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              fields,
              const SizedBox(height: Space.m),
              preview,
            ]),
    );
  }
}
