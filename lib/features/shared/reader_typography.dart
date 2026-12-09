import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/data/models/user_data.dart';
import 'package:deutsch_geschichten/features/shared/feedback.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

enum TypographyControl {
  font('Font'),
  size('Font size'),
  alignment('Alignment');

  const TypographyControl(this.label);
  final String label;
}

class ReaderTypography extends ConsumerStatefulWidget {
  const ReaderTypography({super.key, this.control});

  final TypographyControl? control;

  @override
  ConsumerState<ReaderTypography> createState() => _ReaderTypographyState();
}

class _ReaderTypographyState extends ConsumerState<ReaderTypography> {
  double? _previewSize;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(userProvider).requireValue;
    final model = ref.read(userProvider.notifier);
    final size = _previewSize ?? data.fontSize;
    Future<void> update(UserData Function(UserData) change) =>
        save(context, model.change(change));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.control == null || widget.control == TypographyControl.font)
          DropdownButtonFormField<ReaderFont>(
            key: ValueKey(data.readerFont),
            initialValue: data.readerFont,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Reading font'),
            items: [
              for (final font in ReaderFont.values)
                DropdownMenuItem(
                  value: font,
                  child: Text(
                    font.label,
                    style: TextStyle(fontFamily: font.family),
                  ),
                ),
            ],
            onChanged: (font) {
              if (font != null) {
                update((data) => data.copyWith(readerFont: font));
              }
            },
          ),
        if (widget.control == null) const SizedBox(height: 12),
        if (widget.control == null ||
            widget.control == TypographyControl.size) ...[
          Text('Font size  ${size.round()} sp'),
          Slider(
            value: size,
            min: UserData.minFontSize,
            max: UserData.maxFontSize,
            divisions: (UserData.maxFontSize - UserData.minFontSize).toInt(),
            label: '${size.round()}',
            onChanged: (value) => setState(() => _previewSize = value),
            onChangeEnd: (value) async {
              await update((data) => data.copyWith(fontSize: value));
              if (mounted && _previewSize == value) {
                setState(() => _previewSize = null);
              }
            },
          ),
        ],
        if (widget.control == null ||
            widget.control == TypographyControl.alignment) ...[
          if (widget.control == null) const Text('Alignment'),
          SegmentedButton<ReaderAlignment>(
            segments: [
              for (final alignment in ReaderAlignment.values)
                ButtonSegment(value: alignment, label: Text(alignment.label)),
            ],
            selected: {data.readerAlignment},
            onSelectionChanged: (selection) => update(
              (data) => data.copyWith(readerAlignment: selection.single),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Der Hund heißt Max. Jeden Morgen geht er mit Tom in den Park.',
          textAlign: data.readerAlignment.textAlign,
          style: TextStyle(
            fontFamily: data.readerFont.family,
            fontSize: size,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

Future<void> showReaderTypography(
  BuildContext context,
  TypographyControl control,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(control.label),
    scrollable: true,
    content: SizedBox(width: 340, child: ReaderTypography(control: control)),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Done'),
      ),
    ],
  ),
);
