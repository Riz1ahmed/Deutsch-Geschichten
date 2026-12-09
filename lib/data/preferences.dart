import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

enum StorySort { newest, oldest, titleAscending, titleDescending }

enum StoryView {
  grid(3),
  gridTwo(2),
  list(),
  detail();

  const StoryView([this.columns]);
  final int? columns;
}

enum ReaderFont {
  literata('Literata', 'Literata'),
  lora('Lora', 'Lora'),
  sourceSerif('Source Serif 4', 'SourceSerif4'),
  crimsonPro('Crimson Pro', 'CrimsonPro'),
  libreBaskerville('Libre Baskerville', 'LibreBaskerville'),
  merriweather('Merriweather', 'Merriweather'),
  notoSerif('Noto Serif', 'NotoSerif'),
  atkinson('Atkinson Hyperlegible', 'AtkinsonHyperlegible'),
  system('System default', null);

  const ReaderFont(this.label, this.family);
  final String label;
  final String? family;
}

enum ReaderAlignment {
  left('Left', TextAlign.left),
  justified('Justified', TextAlign.justify);

  const ReaderAlignment(this.label, this.textAlign);
  final String label;
  final TextAlign textAlign;
}

class UserData {
  static const minFontSize = 10.0;
  static const maxFontSize = 28.0;

  const UserData({
    this.words = const {},
    this.completed = const {},
    this.lastStory,
    this.fontSize = 18,
    this.readerFont = ReaderFont.literata,
    this.readerAlignment = ReaderAlignment.justified,
    this.showEnglish = true,
    this.showHighlights = true,
    this.themeMode = ThemeMode.system,
    this.storySort = StorySort.newest,
    this.storyView = StoryView.grid,
  });

  final Map<String, Word> words;
  final Set<int> completed;
  final int? lastStory;
  final double fontSize;
  final ReaderFont readerFont;
  final ReaderAlignment readerAlignment;
  final bool showEnglish;
  final bool showHighlights;
  final ThemeMode themeMode;
  final StorySort storySort;
  final StoryView storyView;

  UserData copyWith({
    Map<String, Word>? words,
    Set<int>? completed,
    int? lastStory,
    bool clearLastStory = false,
    double? fontSize,
    ReaderFont? readerFont,
    ReaderAlignment? readerAlignment,
    bool? showEnglish,
    bool? showHighlights,
    ThemeMode? themeMode,
    StorySort? storySort,
    StoryView? storyView,
  }) => UserData(
    words: words ?? this.words,
    completed: completed ?? this.completed,
    lastStory: clearLastStory ? null : lastStory ?? this.lastStory,
    fontSize: fontSize ?? this.fontSize,
    readerFont: readerFont ?? this.readerFont,
    readerAlignment: readerAlignment ?? this.readerAlignment,
    showEnglish: showEnglish ?? this.showEnglish,
    showHighlights: showHighlights ?? this.showHighlights,
    themeMode: themeMode ?? this.themeMode,
    storySort: storySort ?? this.storySort,
    storyView: storyView ?? this.storyView,
  );

  Map<String, Object?> toJson() => {
    'words': words,
    'completed_stories': completed.toList(),
    'last_story': lastStory,
    'font_size': fontSize,
    'reader_font': readerFont.name,
    'reader_alignment': readerAlignment.name,
    'show_english': showEnglish,
    'show_highlights': showHighlights,
    'theme_mode': themeMode.name,
    'story_sort': storySort.name,
    'story_view': storyView.name,
  };

  factory UserData.fromJson(Map<String, dynamic> json) => UserData(
    words: Map.unmodifiable(
      VocabularyBackup.parseWords(json['words'] ?? <String, dynamic>{}),
    ),
    completed: Set.unmodifiable(
      (json['completed_stories'] as List? ?? []).whereType<int>(),
    ),
    lastStory: json['last_story'] as int?,
    fontSize: (json['font_size'] as num? ?? 18).toDouble().clamp(
      minFontSize,
      maxFontSize,
    ),
    readerFont:
        ReaderFont.values
            .where((font) => font.name == json['reader_font'])
            .firstOrNull ??
        ReaderFont.literata,
    readerAlignment:
        ReaderAlignment.values
            .where((alignment) => alignment.name == json['reader_alignment'])
            .firstOrNull ??
        ReaderAlignment.justified,
    showEnglish: json['show_english'] as bool? ?? true,
    showHighlights: json['show_highlights'] as bool? ?? true,
    storySort:
        StorySort.values
            .where((value) => value.name == json['story_sort'])
            .firstOrNull ??
        StorySort.newest,
    storyView:
        StoryView.values
            .where((value) => value.name == json['story_view'])
            .firstOrNull ??
        StoryView.grid,
    themeMode: ThemeMode.values.byName(
      json['theme_mode'] as String? ?? 'system',
    ),
  );
}

class PreferencesRepository {
  static const _key = 'user_data_v1';

  Future<UserData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final source = preferences.getString(_key);
    return source == null
        ? const UserData()
        : UserData.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  Future<void> save(UserData data) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_key, jsonEncode(data))) {
      throw StateError('The preferences could not be saved.');
    }
  }
}
