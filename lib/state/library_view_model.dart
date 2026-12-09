import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/repositories/story_repository.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

final storyRepositoryProvider = Provider((ref) => StoryRepository());
final libraryProvider = AsyncNotifierProvider<LibraryViewModel, StoryLibrary>(
  LibraryViewModel.new,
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
