import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/user_data.dart';
import 'package:deutsch_geschichten/data/models/word.dart';

class InteractiveParagraph extends StatefulWidget {
  const InteractiveParagraph({
    super.key,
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
  State<InteractiveParagraph> createState() => _InteractiveParagraphState();
}

class _InteractiveParagraphState extends State<InteractiveParagraph> {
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
  void didUpdateWidget(covariant InteractiveParagraph oldWidget) {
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
