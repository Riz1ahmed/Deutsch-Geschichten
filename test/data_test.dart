import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/models/word.dart';
import 'package:deutsch_geschichten/data/repositories/preferences_repository.dart';
import 'package:deutsch_geschichten/data/repositories/story_repository.dart';
import 'package:deutsch_geschichten/state/library_view_model.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Deleting an imported story removes its files and reading progress',
    () async {
      SharedPreferences.setMockInitialValues({});
      final directory = await Directory.systemTemp.createTemp(
        'delete_story_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final repository = StoryRepository(directory: () async => directory);
      final container = ProviderContainer(
        overrides: [storyRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final snapshot = await container.read(libraryProvider.future);
      final bundled = snapshot.stories;
      final id = snapshot.nextId;
      await container.read(userProvider.future);
      final library = container.read(libraryProvider.notifier);
      final user = container.read(userProvider.notifier);
      final bytes = await File('assets/images/${bundled.first.image}')
          .readAsBytes();
      await expectLater(
        library.deleteImportedStory(bundled.first),
        throwsFormatException,
      );
      await library.importStory(Story.template(id), bytes, 'cover.jpg');
      final imported = container
          .read(libraryProvider)
          .requireValue
          .stories
          .last;
      await user.openStory(imported.id);
      await user.toggleCompletion(imported.id);
      await user.toggleCompletion(bundled.first.id);
      await user.mark('hund', WordStatus.known);

      await library.deleteImportedStory(imported);

      expect(await Directory(imported.folder!).exists(), isFalse);
      expect(
        (await repository.load()).stories.map((story) => story.id),
        bundled.map((story) => story.id),
      );
      expect(
        container.read(libraryProvider).requireValue.stories,
        hasLength(bundled.length),
      );
      final data = await PreferencesRepository().load();
      expect(data.lastStory, isNull);
      expect(data.completed, {bundled.first.id});
      expect(data.words['hund']?.status, WordStatus.known);

      await library.importStory(Story.template(id), bytes, 'cover.jpg');
      expect(container.read(libraryProvider).requireValue.stories.last.id, id);
      expect(
        container.read(userProvider).requireValue.completed,
        isNot(contains(id)),
      );
    },
  );

  test('Discovers the original ten stories and imports actual image bytes atomically', () async {
    final directory = await Directory.systemTemp.createTemp(
      'story_library_test_',
    );
    addTearDown(() => directory.delete(recursive: true));
    StoryRepository repository() =>
        StoryRepository(directory: () async => directory);
    final initial = await repository().load();
    final originals = initial.stories.where((story) => story.id <= 10).toList();
    expect(
      originals.map((story) => story.id),
      List.generate(10, (index) => index + 1),
    );
    expect(originals.every((story) => story.entries.length == 6), true);
    expect(originals.first.title.de, 'Der kleine Hund');
    expect(originals.last.title.de, 'Das mutige Mädchen');
    final id = initial.nextId;
    final template = jsonDecode(Story.template(id)) as Map<String, dynamic>;
    expect(template['story'], hasLength(2));
    template['tags'] = 'b2, Mystery, mystery';
    template.remove('image');
    final image = File('assets/images/${originals.first.image}');
    final bytes = await image.readAsBytes();
    final expectedName = '$id.${image.path.split('.').last}';
    await expectLater(
      repository().importStory(Story.template(id - 1), bytes, 'abc.jpg'),
      throwsFormatException,
    );
    await expectLater(
      repository().importStory(jsonEncode(template), Uint8List(20), 'abc.jpg'),
      throwsFormatException,
    );
    final saved = await repository().importStory(
      jsonEncode(template),
      bytes,
      'wrong.png',
    );
    expect(saved.image, expectedName);
    expect(
      await File('${saved.folder}/$expectedName').readAsBytes(),
      orderedEquals(bytes),
    );
    final json = jsonDecode(
      await File('${saved.folder}/$id.json').readAsString(),
    ) as Map;
    expect(json['image'], expectedName);
    final reloaded = await repository().load();
    expect(reloaded.stories.last.tags, ['B2', 'Mystery']);
    expect(json['tags'], ['B2', 'Mystery']);
    expect(json, isNot(contains('level')));
    expect(reloaded.nextId, id + 1);

    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYGAAAAAEAAH2FzhVAAAAAElFTkSuQmCC',
    );
    final legacy = jsonDecode(Story.template(id + 1)) as Map<String, dynamic>
      ..remove('tags')
      ..['level'] = 'A1';
    final next = await repository().importStory(
      jsonEncode(legacy),
      png,
      'abc.jpg',
    );
    expect(next.image, '${id + 1}.png');
    expect(next.tags, ['A1']);
  });

  test(
    'Unreadable stories are skipped without blocking valid stories or imports',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'partial_library_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final repository = StoryRepository(
        assets: _BrokenBundledStory(),
        directory: () async => directory,
      );
      final before = await repository.load();
      expect(before.unavailableCount, 1);
      expect(before.stories.map((story) => story.id), isNot(contains(1)));

      final validId = before.nextId;
      final bytes = await File('assets/images/${before.stories.first.image}')
          .readAsBytes();
      await repository.importStory(
        Story.template(validId),
        bytes,
        'cover.webp',
      );

      final brokenId = validId + 1;
      final brokenFolder = await Directory(
        '${directory.path}/stories/$brokenId',
      ).create();
      await File('${brokenFolder.path}/$brokenId.json')
          .writeAsString('invalid JSON');
      final missingImageId = brokenId + 1;
      final missingImageFolder = await Directory(
        '${directory.path}/stories/$missingImageId',
      ).create();
      await File('${missingImageFolder.path}/$missingImageId.json')
          .writeAsString(Story.template(missingImageId));

      final partial = await repository.load();
      expect(partial.unavailableCount, 3);
      expect(partial.stories.map((story) => story.id), [
        ...before.stories.map((story) => story.id),
        validId,
      ]);
      expect(partial.nextId, missingImageId + 1);
      await repository.importStory(
        Story.template(partial.nextId),
        bytes,
        'cover.webp',
      );
      expect((await repository.load()).stories.last.id, partial.nextId);
      expect(
        await File('${brokenFolder.path}/$brokenId.json').readAsString(),
        'invalid JSON',
      );
    },
  );

  test(
    'Vocabulary backups round trip and restore with merge or replace',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(userProvider.future);
      final user = container.read(userProvider.notifier);
      await Future.wait([
        user.mark('Hund', WordStatus.known),
        user.mark('Katze', WordStatus.unknown),
        user.meanings('HUND', ['dog', 'hound']),
        user.openStory(4),
        user.toggleCompletion(4),
        user.change(
          (value) => value.copyWith(showEnglish: false, fontSize: 10),
        ),
      ]);
      final stored = await PreferencesRepository().load();
      expect(stored.lastStory, 4);
      expect(stored.completed, {4});
      expect(stored.showEnglish, false);
      expect(stored.fontSize, 10);

      final backup = VocabularyBackup.decode(
        VocabularyBackup.encode(stored.words),
      );
      expect(backup['hund']?.meanings, ['dog', 'hound']);
      final incoming = VocabularyBackup.decode(
        '{"version":1,"words":{"Hund":"unknown"}}',
      );
      await user.restore(incoming, replace: false);
      expect(
        container.read(userProvider).requireValue.words['hund']!.status,
        WordStatus.unknown,
      );
      expect(
        container.read(userProvider).requireValue.words,
        contains('katze'),
      );
      await user.restore(backup, replace: true);
      await user.restore(incoming, replace: true);
      expect(container.read(userProvider).requireValue.words.keys, ['hund']);
      expect(
        () => VocabularyBackup.decode('{"version":1,"words":{"Hund":"other"}}'),
        throwsFormatException,
      );
    },
  );
}

class _BrokenBundledStory extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == 'assets/json/1.json'
      ? 'invalid JSON'
      : rootBundle.loadString(key, cache: cache);
}
