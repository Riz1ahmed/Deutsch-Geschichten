import 'dart:convert';

enum WordStatus { known, unknown }

String wordKey(String word) => word.trim().toLowerCase().replaceAll('’', "'");

class Word {
  const Word(this.status, [this.meanings = const []]);

  final WordStatus status;
  final List<String> meanings;

  Map<String, Object> toJson() => {'status': status.name, 'meanings': meanings};

  factory Word.parse(Object? json) {
    final status = json is String
        ? json
        : json is Map
        ? json['status']
        : null;
    final meanings = json is Map ? json['meanings'] ?? const [] : const [];
    if (!['known', 'unknown'].contains(status) ||
        meanings is! List ||
        meanings.any((m) => m is! String || m.trim().isEmpty)) {
      throw const FormatException('The backup contains an invalid word entry.');
    }
    return Word(
      WordStatus.values.byName(status as String),
      List.unmodifiable(meanings.cast<String>()),
    );
  }
}

class VocabularyBackup {
  static String encode(Map<String, Word> words) =>
      const JsonEncoder.withIndent('  ')
          .convert({'version': 1, 'words': words});

  static Map<String, Word> decode(String source) {
    final value = jsonDecode(source);
    if (value is! Map || value['version'] != 1) {
      throw const FormatException('Choose a version 1 vocabulary backup.');
    }
    return parseWords(value['words']);
  }

  static Map<String, Word> parseWords(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('The vocabulary word list is missing.');
    }
    final words = <String, Word>{};
    for (final entry in value.entries) {
      final key = wordKey(entry.key);
      if (key.isEmpty || words.containsKey(key)) {
        throw const FormatException(
          'The vocabulary contains a blank or duplicate word.',
        );
      }
      words[key] = Word.parse(entry.value);
    }
    return words;
  }
}
