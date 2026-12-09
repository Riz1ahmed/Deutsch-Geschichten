import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/models/user_data.dart';
import 'package:deutsch_geschichten/data/models/word.dart';
import 'package:deutsch_geschichten/features/library/library_toolbar.dart';
import 'package:deutsch_geschichten/features/library/reading_progress.dart';
import 'package:deutsch_geschichten/features/library/story_card.dart';
import 'package:deutsch_geschichten/features/reader/reader_screen.dart';
import 'package:deutsch_geschichten/features/settings/settings_screen.dart';
import 'package:deutsch_geschichten/features/shared/feedback.dart';
import 'package:deutsch_geschichten/features/story_import/story_import_screen.dart';
import 'package:deutsch_geschichten/features/vocabulary/vocabulary_screen.dart';
import 'package:deutsch_geschichten/state/library_view_model.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String query = '';
  bool searching = false;
  String? selectedTag;

  Future<void> open(Story story, List<Story> readingOrder) async {
    final update = save(
      context,
      ref.read(userProvider.notifier).openStory(story.id),
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ReaderScreen(story, readingOrder: readingOrder),
      ),
    );
    await update;
  }

  void openPage(String title, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(top: false, child: page),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    final data = ref.watch(userProvider).requireValue;
    return Scaffold(
      appBar: AppBar(
        title: searching
            ? TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) =>
                    setState(() => query = Story.tagKey(value)),
                decoration: const InputDecoration(
                  hintText: 'Search stories',
                  border: InputBorder.none,
                ),
              )
            : const Text('Deutsch Geschichten'),
        actions: [
          IconButton(
            tooltip: searching ? 'Close search' : 'Search stories',
            icon: Icon(searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              searching = !searching;
              query = '';
            }),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openPage('Settings', const SettingsScreen()),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: library.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is FormatException
                        ? error.message
                        : 'Could not load the story library.',
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(libraryProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (loaded) {
            final stories = loaded.stories;
            final tags = <String, String>{};
            for (final tag in stories.expand((story) => story.tags)) {
              tags.putIfAbsent(Story.tagKey(tag), () => tag);
            }
            final selection = tags.containsKey(selectedTag)
                ? selectedTag
                : null;
            final sorted = stories.toList()
              ..sort((a, b) => _compareStories(a, b, data.storySort));
            final readingOrder = selection == null
                ? sorted
                : sorted
                      .where(
                        (story) => story.tags.any(
                          (tag) => Story.tagKey(tag) == selection,
                        ),
                      )
                      .toList();
            final matching = query.isEmpty
                ? readingOrder
                : readingOrder
                      .where(
                        (story) => [
                          story.title.de,
                          story.title.en,
                          ...story.tags,
                          '${story.id}',
                        ].any((field) => Story.tagKey(field).contains(query)),
                      )
                      .toList();
            final model = ref.read(userProvider.notifier);
            Widget card(int index) {
              final story = matching[index];
              return StoryCard(
                story,
                data.storyView,
                data.completed.contains(story.id),
                () => open(story, readingOrder),
              );
            }

            final last = stories
                .where((story) => story.id == data.lastStory)
                .firstOrNull;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      sliver: SliverList.list(
                        children: [
                          if (!searching) ...[
                            ReadingProgress(
                              known: data.words.values
                                  .where(
                                    (word) => word.status == WordStatus.known,
                                  )
                                  .length,
                              unknown: data.words.values
                                  .where(
                                    (word) => word.status == WordStatus.unknown,
                                  )
                                  .length,
                              completed: stories
                                  .where(
                                    (story) =>
                                        data.completed.contains(story.id),
                                  )
                                  .length,
                              total: stories.length,
                              openWords: (filter) => openPage(
                                'My Vocabulary',
                                VocabularyScreen(initialFilter: filter),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          LibraryToolbar(
                            tags: tags,
                            selectedTag: selection,
                            sort: data.storySort,
                            view: data.storyView,
                            onContinue: last == null
                                ? null
                                : () => open(
                                    last,
                                    readingOrder.contains(last)
                                        ? readingOrder
                                        : sorted,
                                  ),
                            onImport: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const StoryImportScreen(),
                              ),
                            ),
                            onTag: (tag) => setState(() => selectedTag = tag),
                            onSort: (sort) => save(
                              context,
                              model.change(
                                (data) => data.copyWith(storySort: sort),
                              ),
                            ),
                            onView: (view) => save(
                              context,
                              model.change(
                                (data) => data.copyWith(storyView: view),
                              ),
                            ),
                          ),
                          if (loaded.unavailableCount > 0)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                '${loaded.unavailableCount} ${loaded.unavailableCount == 1 ? 'story' : 'stories'} could not be loaded.',
                              ),
                            ),
                          if (matching.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: Text('No matching stories')),
                            ),
                        ],
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                      sliver: data.storyView.columns != null
                          ? SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: data.storyView.columns!,
                                    childAspectRatio: .76,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                  ),
                              delegate: SliverChildBuilderDelegate(
                                (_, index) => card(index),
                                childCount: matching.length,
                              ),
                            )
                          : SliverList.separated(
                              itemCount: matching.length,
                              itemBuilder: (_, index) => card(index),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

int _compareStories(Story a, Story b, StorySort order) {
  String titleKey(Story story) => story.title.de
      .toLowerCase()
      .replaceAll('ä', 'a')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ß', 'ss');
  final result = switch (order) {
    StorySort.newest => b.id.compareTo(a.id),
    StorySort.oldest => a.id.compareTo(b.id),
    StorySort.titleAscending => titleKey(a).compareTo(titleKey(b)),
    StorySort.titleDescending => titleKey(b).compareTo(titleKey(a)),
  };
  return result == 0 ? a.id.compareTo(b.id) : result;
}
