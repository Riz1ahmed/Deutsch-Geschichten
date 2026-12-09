import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/preferences.dart';
import '../../data/story.dart';
import '../../view_models.dart';
import '../common.dart';
import 'reader.dart';
import 'settings.dart';
import 'story_import.dart';
import 'vocabulary.dart';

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
            final options = tags.keys.toList()..sort();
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
              return _StoryCard(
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
                            _ReadingProgress(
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Stories',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              if (last != null)
                                IconButton(
                                  tooltip: 'Continue reading',
                                  icon: const Icon(Icons.history, size: 21),
                                  onPressed: () => open(
                                    last,
                                    readingOrder.contains(last)
                                        ? readingOrder
                                        : sorted,
                                  ),
                                ),
                              IconButton(
                                tooltip: 'Import Story',
                                icon: const Icon(Icons.playlist_add, size: 21),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const StoryImportScreen(),
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Filter by tag',
                                icon: Icon(
                                  selection == null
                                      ? Icons.filter_list
                                      : Icons.filter_list_alt,
                                  size: 21,
                                ),
                                onSelected: (value) => setState(
                                  () =>
                                      selectedTag = value == '' ? null : value,
                                ),
                                itemBuilder: (_) => [
                                  CheckedPopupMenuItem(
                                    value: '',
                                    checked: selection == null,
                                    child: const Text('All tags'),
                                  ),
                                  for (final item in options)
                                    CheckedPopupMenuItem(
                                      value: item,
                                      checked: selection == item,
                                      child: Text(tags[item]!),
                                    ),
                                ],
                              ),
                              PopupMenuButton<StorySort>(
                                tooltip: 'Sort stories',
                                icon: const Icon(Icons.sort, size: 21),
                                onSelected: (sort) => save(
                                  context,
                                  model.change(
                                    (data) => data.copyWith(storySort: sort),
                                  ),
                                ),
                                itemBuilder: (_) => [
                                  for (final (sort, label) in [
                                    (StorySort.newest, 'Newest first'),
                                    (StorySort.oldest, 'Oldest first'),
                                    (StorySort.titleAscending, 'Title A–Z'),
                                    (StorySort.titleDescending, 'Title Z–A'),
                                  ])
                                    CheckedPopupMenuItem(
                                      value: sort,
                                      checked: data.storySort == sort,
                                      child: Text(label),
                                    ),
                                ],
                              ),
                              PopupMenuButton<StoryView>(
                                tooltip: 'Story view',
                                icon: Icon(switch (data.storyView) {
                                  StoryView.grid => Icons.grid_on,
                                  StoryView.gridTwo => Icons.grid_view,
                                  StoryView.list => Icons.view_list_outlined,
                                  StoryView.detail =>
                                    Icons.view_agenda_outlined,
                                }),
                                onSelected: (view) => save(
                                  context,
                                  model.change(
                                    (data) => data.copyWith(storyView: view),
                                  ),
                                ),
                                itemBuilder: (_) => [
                                  for (final (view, label) in [
                                    (StoryView.gridTwo, '2-column Grid'),
                                    (StoryView.grid, '3-column Grid'),
                                    (StoryView.list, 'List'),
                                    (StoryView.detail, 'Detail'),
                                  ])
                                    CheckedPopupMenuItem(
                                      value: view,
                                      checked: data.storyView == view,
                                      child: Text(label),
                                    ),
                                ],
                              ),
                            ],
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

class _ReadingProgress extends StatelessWidget {
  const _ReadingProgress({
    required this.known,
    required this.unknown,
    required this.completed,
    required this.total,
    required this.openWords,
  });

  final int known;
  final int unknown;
  final int completed;
  final int total;
  final ValueChanged<WordStatus> openWords;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      child: Row(
        children: [
          Expanded(
            child: _ProgressMetric(
              value: '$known',
              label: 'Known words',
              onTap: () => openWords(WordStatus.known),
            ),
          ),
          Expanded(
            child: _ProgressMetric(
              value: '$unknown',
              label: 'Unknown words',
              onTap: () => openWords(WordStatus.unknown),
            ),
          ),
          Expanded(
            child: _ProgressMetric(
              value: '$completed/$total',
              label: 'Stories read',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({required this.value, required this.label, this.onTap});

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Column(
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium,
            ),
          ],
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

class _StoryCard extends StatelessWidget {
  const _StoryCard(this.story, this.view, this.completed, this.open);
  final Story story;
  final StoryView view;
  final bool completed;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grid = view.columns != null;
    final detail = view == StoryView.detail;
    final title = Text(
      story.title.de,
      maxLines: grid ? 3 : null,
      overflow: grid ? TextOverflow.ellipsis : null,
      style: grid
          ? theme.textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            )
          : detail
          ? theme.textTheme.titleLarge
          : theme.textTheme.titleMedium,
    );
    final status = completed
        ? const Icon(
            Icons.check_circle_outline,
            size: 15,
            semanticLabel: 'Completed',
          )
        : null;
    final coverTag = story.tags.firstWhere(
      Story.isLanguageTag,
      orElse: () => story.tags.first,
    );
    final cover = Illustration(story, thumbnail: true);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: grid
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
          : null,
      elevation: grid ? 0 : null,
      child: InkWell(
        onTap: open,
        child: grid
            ? Stack(
                fit: StackFit.expand,
                children: [
                  cover,
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [.35, 1],
                        colors: [Colors.transparent, Color(0xed171916)],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 7,
                    start: 7,
                    end: 7,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x991b211f),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          child: Text(
                            'Story ${story.id}  ·  $coverTag',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 8,
                    end: 8,
                    bottom: 8,
                    child: Row(
                      children: [
                        Expanded(child: title),
                        if (status != null)
                          const Icon(
                            Icons.check_circle_outline,
                            size: 15,
                            color: Colors.white,
                            semanticLabel: 'Completed',
                          ),
                      ],
                    ),
                  ),
                ],
              )
            : view == StoryView.list
            ? Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(width: 82, height: 68, child: cover),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title,
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Story ${story.id}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              for (final tag in story.tags)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      tag,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSecondaryContainer,
                                          ),
                                    ),
                                  ),
                                ),
                              ?status,
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(aspectRatio: 2.3, child: cover),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              if (detail) ...[
                                Text(story.title.en),
                                Text(
                                  'Story ${story.id}  ·  ${story.tags.join(' · ')}',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ],
                            ],
                          ),
                        ),
                        ?status,
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
