import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/preferences.dart';
import 'data/story.dart';
import 'data/story_repository.dart';

final storyRepositoryProvider = Provider((ref) => StoryRepository());
final preferencesRepositoryProvider = Provider(
  (ref) => PreferencesRepository(),
);

final libraryProvider = AsyncNotifierProvider<LibraryViewModel, StoryLibrary>(
  LibraryViewModel.new,
);
final userProvider = AsyncNotifierProvider<UserViewModel, UserData>(
  UserViewModel.new,
);

class LibraryViewModel extends AsyncNotifier<StoryLibrary> {
  @override
  Future<StoryLibrary> build() => ref.watch(storyRepositoryProvider).load();

  Future<void> _pendingMutation = Future.value();

  Future<void> _changeLibrary(Future<void> Function() change) {
    final operation = _pendingMutation.then((_) => change());
    _pendingMutation = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> importStory(String json, Uint8List bytes, String name) =>
      _changeLibrary(() async {
        final repository = ref.read(storyRepositoryProvider);
        final current = state.requireValue;
        final user = ref.read(userProvider.notifier);
        // IDs may be reused after deletion. Discard any stale reading progress.
        await user.clearStoryProgress(current.nextId);
        final story = await repository.importStory(json, bytes, name);
        state = AsyncData(
          StoryLibrary(
            List.unmodifiable([...current.stories, story]),
            story.id + 1,
            current.unavailableCount,
          ),
        );
      });

  Future<void> deleteImportedStory(Story story) => _changeLibrary(() async {
    if (story.folder == null || !state.requireValue.stories.contains(story)) {
      throw const FormatException('Only imported stories can be deleted.');
    }
    final repository = ref.read(storyRepositoryProvider);
    final user = ref.read(userProvider.notifier);
    await repository.deleteImportedStory(story);
    await story.illustration.evict();
    state = AsyncData(await repository.load());
    await user.clearStoryProgress(story.id);
  });
}

class UserViewModel extends AsyncNotifier<UserData> {
  Future<void> _pending = Future.value();

  @override
  Future<UserData> build() => ref.watch(preferencesRepositoryProvider).load();

  Future<void> change(UserData Function(UserData) update) {
    final operation = _pending.then((_) async {
      final next = update(state.requireValue);
      if (identical(next, state.requireValue)) return;
      await ref.read(preferencesRepositoryProvider).save(next);
      state = AsyncData(next);
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> mark(String word, WordStatus status) => change((data) {
    final words = {...data.words};
    final key = wordKey(word);
    words[key] = Word(status, words[key]?.meanings ?? const []);
    return data.copyWith(words: Map.unmodifiable(words));
  });

  Future<void> clear(String word) => change(
    (data) => data.copyWith(
      words: Map.unmodifiable({...data.words}..remove(wordKey(word))),
    ),
  );

  Future<void> meanings(String word, List<String> meanings) => change((data) {
    final key = wordKey(word);
    final existing = data.words[key];
    if (existing == null) return data;
    return data.copyWith(
      words: Map.unmodifiable({
        ...data.words,
        key: Word(existing.status, List.unmodifiable(meanings)),
      }),
    );
  });

  Future<void> restore(Map<String, Word> backup, {required bool replace}) =>
      change(
        (data) => data.copyWith(
          words: Map.unmodifiable({if (!replace) ...data.words, ...backup}),
        ),
      );

  Future<void> openStory(int id) =>
      change((data) => data.copyWith(lastStory: id));

  Future<void> clearStoryProgress(int id) => change((data) {
    if (data.lastStory != id && !data.completed.contains(id)) return data;
    return data.copyWith(
      completed: Set.unmodifiable({...data.completed}..remove(id)),
      clearLastStory: data.lastStory == id,
    );
  });

  Future<void> toggleCompletion(int id) => change((data) {
    final completed = {...data.completed};
    if (!completed.remove(id)) completed.add(id);
    return data.copyWith(completed: Set.unmodifiable(completed));
  });
}
