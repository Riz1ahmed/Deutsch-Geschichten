import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/preferences.dart';
import '../../data/story.dart';
import '../../view_models.dart';
import '../common.dart';
import '../reader_typography.dart';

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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Enable Clear mode?'),
          content: const Text(
            'Tapping a word will remove it and its saved meanings. Tap Clear again to exit this mode.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enable Clear'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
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

  Future<void> _showTypography(TypographyControl control) => showDialog<void>(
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
            onSelected: _showTypography,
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
                    child: _InteractiveParagraph(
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

class _InteractiveParagraph extends StatefulWidget {
  const _InteractiveParagraph({
    required this.text,
    required this.data,
    required this.style,
    required this.onWord,
  });

  final String text;
  final UserData data;
  final TextStyle style;
  final ValueChanged<String>? onWord;

  @override
  State<_InteractiveParagraph> createState() => _InteractiveParagraphState();
}

class _InteractiveParagraphState extends State<_InteractiveParagraph> {
  static final _word = RegExp(
    r"\p{L}[\p{L}\p{M}]*(?:['’][\p{L}\p{M}]+)*",
    unicode: true,
  );
  final _recognizers = <int, TapGestureRecognizer>{};

  void _disposeRecognizers() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void didUpdateWidget(covariant _InteractiveParagraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _disposeRecognizers();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _word.allMatches(widget.text)) {
      final word = match[0]!;
      if (match.start > start) {
        spans.add(TextSpan(text: widget.text.substring(start, match.start)));
      }
      final recognizer = _recognizers.putIfAbsent(
        match.start,
        TapGestureRecognizer.new,
      );
      final onWord = widget.onWord;
      recognizer.onTap = onWord == null ? null : () => onWord(word);
      final status = widget.data.showHighlights
          ? widget.data.words[wordKey(word)]?.status
          : null;
      final background = switch (status) {
        WordStatus.known =>
          dark ? const Color(0xff245941) : const Color(0xffc7efd7),
        WordStatus.unknown =>
          dark ? const Color(0xff69531c) : const Color(0xffffeb9f),
        null => null,
      };
      spans.add(
        TextSpan(
          text: word,
          style: TextStyle(backgroundColor: background),
          recognizer: onWord == null ? null : recognizer,
          mouseCursor: onWord == null ? null : SystemMouseCursors.click,
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: widget.text.substring(start)));
    return Text.rich(
      TextSpan(children: spans),
      style: widget.style,
      locale: const Locale('de'),
      textAlign: widget.data.readerAlignment.textAlign,
    );
  }
}
