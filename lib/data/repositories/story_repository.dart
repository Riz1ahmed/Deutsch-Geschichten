import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'package:deutsch_geschichten/data/models/story.dart';

class StoryLibrary {
  const StoryLibrary(this.stories, this.nextId, this.unavailableCount);

  final List<Story> stories;
  final int nextId;
  final int unavailableCount;
}

class StoryRepository {
  StoryRepository({
    AssetBundle? assets,
    Future<Directory> Function()? directory,
  }) : _assets = assets ?? rootBundle,
       _directory = directory ?? getApplicationSupportDirectory;

  final AssetBundle _assets;
  final Future<Directory> Function() _directory;
  bool _importing = false;

  Future<Directory> _library() async =>
      Directory('${(await _directory()).path}/stories');

  Future<StoryLibrary> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_assets);
    final paths = manifest.listAssets().toSet();
    final stories = <int, Story>{};
    var highestId = 0;
    var unavailableCount = 0;

    // Unavailable stories still reserve their IDs.
    void reserveId(Object? id) {
      if (id is int && id > highestId) highestId = id;
    }

    final bundled =
        paths
            .where(
              (path) =>
                  path.startsWith('assets/json/') && path.endsWith('.json'),
            )
            .toList()
          ..sort();
    for (final path in bundled) {
      try {
        final data = jsonDecode(await _assets.loadString(path));
        if (data is Map) reserveId(data['id']);
        final story = Story.parse(data);
        if (!paths.contains('assets/images/${story.image}') ||
            stories.containsKey(story.id)) {
          unavailableCount++;
          continue;
        }
        stories[story.id] = story;
      } catch (error) {
        if (error is! FormatException && error is! FlutterError) rethrow;
        reserveId(int.tryParse(path.split('/').last.replaceFirst('.json', '')));
        unavailableCount++;
      }
    }

    final library = await _library();
    if (await library.exists()) {
      await for (final folder in library.list(followLinks: false)) {
        final id = int.tryParse(
          folder.uri.pathSegments.where((p) => p.isNotEmpty).last,
        );
        if (id == null || id < 1) continue;
        reserveId(id);
        if (folder is! Directory) {
          unavailableCount++;
          continue;
        }

        try {
          final json = File('${folder.path}/$id.json');
          final story = Story.parse(
            jsonDecode(await json.readAsString()),
            folder: folder.path,
          );
          if (story.id != id ||
              !await File('${folder.path}/${story.image}').exists()) {
            unavailableCount++;
            continue;
          }
          // Keep the user's valid imported story if an update bundles the same ID.
          stories[id] = story;
        } on FormatException {
          unavailableCount++;
        } on FileSystemException {
          unavailableCount++;
        }
      }
    }
    final sorted = stories.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return StoryLibrary(
      List.unmodifiable(sorted),
      highestId + 1,
      unavailableCount,
    );
  }

  Future<Story> importStory(
    String json,
    Uint8List bytes,
    String originalName,
  ) async {
    if (_importing) {
      throw const FormatException('A story import is in progress.');
    }
    _importing = true;
    Directory? staging;
    try {
      final data = jsonDecode(json);
      final id = (await load()).nextId;
      if (data is! Map<String, dynamic> ||
          data['id'] is! int ||
          data['id'] != id) {
        throw FormatException('Use the current story ID: $id.');
      }
      final extension = await _imageExtension(bytes, originalName);
      data['image'] = '$id.$extension';
      final library = await _library();
      final destination = '${library.path}/$id';
      final story = Story.parse(data, folder: destination);
      data['tags'] = story.tags;
      data.remove('level');
      await library.create(recursive: true);
      staging = await library.createTemp('.import-');
      await File('${staging.path}/${story.image}')
          .writeAsBytes(bytes, flush: true);
      await File('${staging.path}/$id.json').writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
        flush: true,
      );
      await staging.rename(destination);
      staging = null;
      return story;
    } finally {
      _importing = false;
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
    }
  }

  Future<void> deleteImportedStory(Story story) async {
    final library = await _library();
    final path = '${library.path}/${story.id}';
    if (story.folder != path ||
        await FileSystemEntity.type(path, followLinks: false) !=
            FileSystemEntityType.directory) {
      throw const FormatException('Only imported stories can be deleted.');
    }

    // Move the entire story out of the library before removing its files.
    final trash = await library.createTemp('.deleted-');
    try {
      await Directory(path).rename('${trash.path}/story');
    } finally {
      try {
        await trash.delete(recursive: true);
      } on FileSystemException {
        // The library ignores this folder if cleanup fails.
      }
    }
  }

  static Future<String> _imageExtension(Uint8List bytes, String name) async {
    bool starts(List<int> signature, [int offset = 0]) =>
        bytes.length >= offset + signature.length &&
        List.generate(
          signature.length,
          (i) => bytes[offset + i] == signature[i],
        ).every((match) => match);

    final String extension;
    if (starts([137, 80, 78, 71, 13, 10, 26, 10])) {
      extension = 'png';
    } else if (starts([255, 216, 255])) {
      extension = name.toLowerCase().endsWith('.jpeg') ? 'jpeg' : 'jpg';
    } else if (starts(ascii.encode('RIFF')) &&
        starts(ascii.encode('WEBP'), 8)) {
      extension = 'webp';
    } else {
      throw const FormatException('Choose a WebP, PNG, JPG or JPEG image.');
    }
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } catch (_) {
      throw const FormatException('The selected image could not be decoded.');
    }
    return extension;
  }
}
