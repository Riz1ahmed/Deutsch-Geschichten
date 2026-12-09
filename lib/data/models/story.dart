import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

typedef Bilingual = ({String de, String en});

class Story {
  const Story(
    this.id,
    this.title,
    this.tags,
    this.image,
    this.entries, {
    this.folder,
  });

  final int id;
  final Bilingual title;
  final List<String> tags;
  final String image;
  final List<Bilingual> entries;
  final String? folder;

  ImageProvider get illustration => folder == null
      ? AssetImage('assets/images/$image')
      : FileImage(File('$folder/$image'));

  factory Story.parse(Object? json, {String? folder}) {
    if (json is! Map || json['id'] is! int || (json['id'] as int) < 1) {
      throw const FormatException('Use a positive integer story ID.');
    }
    final image = json['image'];
    final entries = json['story'];
    if (image is! String ||
        !RegExp(
          r'^[^/\\]+\.(webp|png|jpe?g)$',
          caseSensitive: false,
        ).hasMatch(image)) {
      throw const FormatException('Invalid story image filename.');
    }
    if (entries is! List || entries.isEmpty) {
      throw const FormatException('Add at least one entry to story.');
    }
    return Story(
      json['id'] as int,
      _pair(json['title']),
      _parseTags(json['tags'], json['level']),
      image,
      List.unmodifiable(entries.map(_pair)),
      folder: folder,
    );
  }

  static final _languageLevel = RegExp(r'^[ABC][12]$', caseSensitive: false);

  static bool isLanguageTag(String tag) => _languageLevel.hasMatch(tag);

  static String tagKey(String tag) =>
      tag.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static List<String> _parseTags(Object? value, Object? legacyLevel) {
    final entries = switch (value) {
      String text => text.split(','),
      List entries => entries,
      null => const [],
      _ => throw const FormatException('Use a list of story tags.'),
    };
    final tags = <String, String>{};
    void add(String value) {
      final label = value.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (label.isEmpty) return;
      tags.putIfAbsent(
        tagKey(label),
        () => isLanguageTag(label) ? label.toUpperCase() : label,
      );
    }

    for (final entry in entries) {
      if (entry is! String) {
        throw const FormatException('Story tags must be text.');
      }
      add(entry);
    }
    if (legacyLevel is String && !tags.values.any(isLanguageTag)) {
      add(legacyLevel);
    }
    if (tags.isEmpty) {
      throw const FormatException('Add at least one story tag.');
    }
    return List.unmodifiable(tags.values);
  }

  static Bilingual _pair(Object? value) {
    if (value is Map) {
      final de = value['de'];
      final en = value['en'];
      if (de is String &&
          en is String &&
          de.trim().isNotEmpty &&
          en.trim().isNotEmpty) {
        return (de: de, en: en);
      }
    }
    throw const FormatException(
      'Provide German and English text for every title and story entry.',
    );
  }

  static String template(int id) => const JsonEncoder.withIndent('  ').convert({
    'id': id,
    'title': {'de': 'German title', 'en': 'English title'},
    'tags': ['A2', 'Adventure'],
    'image': '$id.webp',
    'story': [
      {'de': 'German sentence1', 'en': 'English sentence1'},
      {'de': 'German sentence2', 'en': 'English sentence2'},
    ],
  });

  static String aiInstructions(int id) =>
      '''
Create one original illustrated story for Deutsch Geschichten. Pick a topic and provide two downloadable files.

German level: A2
Length: about six short paragraphs

• $id.json: Use the UTF-8 JSON template below. Keep integer ID $id. Put the requested level and a suitable category in the tags array. Use one German–English pair per paragraph. Set image to the exact image filename.
• Image: One 2:1 landscape storybook oil painting of a key scene, with no text or watermarks. Prefer $id.webp. PNG or JPEG with the matching extension also works.

Replace the sample text:
${template(id)}
'''
          .trim();
}
