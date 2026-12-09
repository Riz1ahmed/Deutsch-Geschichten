import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/models/word.dart';
import 'package:deutsch_geschichten/features/reader/interactive_paragraph.dart';
import 'package:deutsch_geschichten/features/shared/confirmation_dialog.dart';
import 'package:deutsch_geschichten/features/shared/feedback.dart';
import 'package:deutsch_geschichten/features/shared/illustration.dart';
import 'package:deutsch_geschichten/features/shared/reader_typography.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

enum _WordAction { known, unknown, clear }

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen(this.story, {super.key, this.readingOrder = const []});
  final Story story;
  final List<Story> readingOrder;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  _WordAction? _mode;

  Future<void> _selectMode(_WordAction? mode) async {
    if (mode == _WordAction.clear) {
      final confirmed = await showConfirmation(
        context,
        title: 'Enable Clear mode?',
        description: 'Tapping a word will remove it and its saved meanings. Tap Clear again to exit this mode.',
        confirmLabel: 'Enable Clear',
      );
      if (!mounted || !confirmed) return;
    }
    setState(() => _mode = mode);
  }

  Future<void> _applyWordAction(String word) async {
    final model = ref.read(userProvider.notifier);
    final operation = switch (_mode) {
      _WordAction.known => model.mark(word, WordStatus.known),
      _WordAction.unknown => model.mark(word, WordStatus.unknown),
      _WordAction.clear => model.clear(word),
      null => null,
    };
    if (operation != null) await save(context, operation);
  }

  void openNext(Story story) {
    save(context, ref.read(userProvider.notifier).openStory(story.id));
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(story, readingOrder: widget.readingOrder),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final index = widget.readingOrder.indexWhere((item) => item.id == story.id);
    final next = index >= 0 && index + 1 < widget.readingOrder.length
        ? widget.readingOrder[index + 1]
        : null;
    final data = ref.watch(userProvider).requireValue;
    final theme = Theme.of(context);
    final completed = data.completed.contains(story.id);
    final dark = theme.brightness == Brightness.dark;
    final paper = dark ? const Color(0xff242019) : const Color(0xfffff8ec);
    final ink = dark ? const Color(0xfff0e2ca) : const Color(0xff32271b);
    final mutedInk = dark ? const Color(0xffccbda3) : const Color(0xff6d5842);
    final readingStyle = TextStyle(
      fontFamily: data.readerFont.family,
      fontSize: data.fontSize,
      color: ink,
      height: 1.65,
    );
    final sectionStyle = readingStyle.copyWith(
      color: mutedInk,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          for (final (mode, icon, tooltip) in [
            (_WordAction.known, Icons.check_circle_outline, 'Mark known word'),
            (_WordAction.unknown, Icons.help_outline, 'Mark unknown word'),
            (_WordAction.clear, Icons.backspace_outlined, 'Clear mark'),
          ])
            IconButton(
              tooltip: tooltip,
              isSelected: _mode == mode,
              icon: Icon(icon, size: 21),
              onPressed: () => _selectMode(_mode == mode ? null : mode),
              style: IconButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: _mode == mode
                    ? theme.colorScheme.primaryContainer
                    : null,
                foregroundColor: _mode == mode
                    ? theme.colorScheme.onPrimaryContainer
                    : ink,
              ),
            ),
          PopupMenuButton<TypographyControl>(
            tooltip: 'Reading appearance',
            onSelected: (control) => showReaderTypography(context, control),
            itemBuilder: (_) => [
              for (final control in TypographyControl.values)
                PopupMenuItem(value: control, child: Text(control.label)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              children: [
                Text(
                  story.title.de,
                  textAlign: TextAlign.center,
                  style: readingStyle.copyWith(
                    fontSize: 33,
                    height: 1.18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  story.title.en,
                  textAlign: TextAlign.center,
                  style: readingStyle.copyWith(
                    fontSize: 17,
                    height: 1.3,
                    color: mutedInk,
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Illustration(story),
                ),
                const SizedBox(height: 24),
                Text(
                  'Deutsch',
                  textAlign: TextAlign.center,
                  style: sectionStyle,
                ),
                const SizedBox(height: 8),
                for (final entry in story.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InteractiveParagraph(
                      text: entry.de,
                      data: data,
                      style: readingStyle,
                      onWord: _mode == null ? null : _applyWordAction,
                    ),
                  ),
                if (data.showEnglish) ...[
                  Divider(
                    height: 40,
                    indent: 64,
                    endIndent: 64,
                    color: mutedInk.withValues(alpha: .35),
                  ),
                  Text(
                    'English',
                    textAlign: TextAlign.center,
                    style: sectionStyle,
                  ),
                  const SizedBox(height: 8),
                  for (final entry in story.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        entry.en,
                        style: readingStyle,
                        textAlign: data.readerAlignment.textAlign,
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => save(
                        context,
                        ref
                            .read(userProvider.notifier)
                            .toggleCompletion(story.id),
                      ),
                      icon: Icon(completed ? Icons.check_circle : Icons.check),
                      label: Text(
                        completed ? 'Mark as unread' : 'Mark as completed',
                      ),
                    ),
                    if (next != null)
                      FilledButton.icon(
                        onPressed: () => openNext(next),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next story'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
