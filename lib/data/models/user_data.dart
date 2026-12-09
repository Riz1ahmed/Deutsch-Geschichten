import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/word.dart';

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
