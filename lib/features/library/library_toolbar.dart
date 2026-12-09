import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/user_data.dart';

class LibraryToolbar extends StatelessWidget {
  const LibraryToolbar({
    super.key,
    required this.tags,
    required this.selectedTag,
    required this.sort,
    required this.view,
    required this.onImport,
    required this.onTag,
    required this.onSort,
    required this.onView,
    this.onContinue,
  });

  final Map<String, String> tags;
  final String? selectedTag;
  final StorySort sort;
  final StoryView view;
  final VoidCallback? onContinue;
  final VoidCallback onImport;
  final ValueChanged<String?> onTag;
  final ValueChanged<StorySort> onSort;
  final ValueChanged<StoryView> onView;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Stories',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      if (onContinue != null)
        IconButton(
          tooltip: 'Continue reading',
          icon: const Icon(Icons.history, size: 21),
          onPressed: onContinue,
        ),
      IconButton(
        tooltip: 'Import Story',
        icon: const Icon(Icons.playlist_add, size: 21),
        onPressed: onImport,
      ),
      _menu(
        tooltip: 'Filter by tag',
        icon: selectedTag == null ? Icons.filter_list : Icons.filter_list_alt,
        selected: selectedTag ?? '',
        options: [
          ('', 'All tags'),
          for (final tag in tags.keys.toList()..sort()) (tag, tags[tag]!),
        ],
        onSelected: (value) => onTag(value.isEmpty ? null : value),
      ),
      _menu(
        tooltip: 'Sort stories',
        icon: Icons.sort,
        selected: sort,
        options: const [
          (StorySort.newest, 'Newest first'),
          (StorySort.oldest, 'Oldest first'),
          (StorySort.titleAscending, 'Title A–Z'),
          (StorySort.titleDescending, 'Title Z–A'),
        ],
        onSelected: onSort,
      ),
      _menu(
        tooltip: 'Story view',
        icon: switch (view) {
          StoryView.grid => Icons.grid_on,
          StoryView.gridTwo => Icons.grid_view,
          StoryView.list => Icons.view_list_outlined,
          StoryView.detail => Icons.view_agenda_outlined,
        },
        selected: view,
        options: const [
          (StoryView.gridTwo, '2-column Grid'),
          (StoryView.grid, '3-column Grid'),
          (StoryView.list, 'List'),
          (StoryView.detail, 'Detail'),
        ],
        onSelected: onView,
      ),
    ],
  );

  Widget _menu<T>({
    required String tooltip,
    required IconData icon,
    required T selected,
    required List<(T, String)> options,
    required ValueChanged<T> onSelected,
  }) => PopupMenuButton<T>(
    tooltip: tooltip,
    icon: Icon(icon, size: 21),
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final (value, label) in options)
        CheckedPopupMenuItem(
          value: value,
          checked: selected == value,
          child: Text(label),
        ),
    ],
  );
}
