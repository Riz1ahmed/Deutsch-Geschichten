import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/data/models/word.dart';
import 'package:deutsch_geschichten/features/shared/confirmation_dialog.dart';
import 'package:deutsch_geschichten/features/shared/feedback.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

Future<void> confirmClear(
  BuildContext context,
  WidgetRef ref,
  String word,
) async {
  final viewModel = ref.read(userProvider.notifier);
  final confirmed = await showConfirmation(
    context,
    title: 'Clear word?',
    description:
        'This will remove “$word” and its saved meanings from your vocabulary.',
    confirmLabel: 'Clear',
  );
  if (confirmed && context.mounted) {
    await save(context, viewModel.clear(word));
  }
}

Future<void> editMeanings(
  BuildContext context,
  WidgetRef ref,
  String word,
) async {
  final existing = ref.read(userProvider).requireValue.words[wordKey(word)];
  if (existing == null) return;
  final viewModel = ref.read(userProvider.notifier);
  var text = existing.meanings.join('\n');
  final updated = await showDialog<List<String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Meanings for $word'),
      scrollable: true,
      content: TextFormField(
        initialValue: text,
        onChanged: (value) => text = value,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        decoration: const InputDecoration(labelText: 'One meaning per line'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            text
                .split('\n')
                .map((line) => line.trim())
                .where((line) => line.isNotEmpty)
                .toSet()
                .toList(),
          ),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (updated != null && context.mounted) {
    await save(context, viewModel.meanings(word, updated));
  }
}

enum VocabularyRestore { merge, replace }

enum VocabularyWordAction { changeStatus, editMeanings, clear }

Future<VocabularyRestore?> showVocabularyRestore(
  BuildContext context,
  int count,
) => showDialog<VocabularyRestore>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text('Restore $count saved words?'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Merge'),
          subtitle: const Text(
            'Add words and update duplicates from the backup.',
          ),
          onTap: () => Navigator.pop(context, VocabularyRestore.merge),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Replace'),
          subtitle: const Text('Replace all saved words with the backup.'),
          onTap: () => Navigator.pop(context, VocabularyRestore.replace),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ],
  ),
);

Future<VocabularyWordAction?> showWordDetails(
  BuildContext context,
  String word,
  Word entry,
) => showDialog<VocabularyWordAction>(
  context: context,
  builder: (context) {
    final known = entry.status == WordStatus.known;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(word),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(known ? 'Known' : 'Unknown', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          if (entry.meanings.isEmpty)
            const Text('No meanings saved.')
          else
            for (final meaning in entry.meanings)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(meaning),
              ),
          const Divider(height: 24),
          for (final (action, icon, label) in [
            (
              VocabularyWordAction.changeStatus,
              Icons.swap_horiz,
              known ? 'Mark as Unknown' : 'Mark as Known',
            ),
            (
              VocabularyWordAction.editMeanings,
              Icons.edit_outlined,
              entry.meanings.isEmpty ? 'Add meaning' : 'Edit meanings',
            ),
            (VocabularyWordAction.clear, Icons.delete_outline, 'Clear'),
          ])
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(label),
              textColor: action == VocabularyWordAction.clear
                  ? theme.colorScheme.error
                  : null,
              iconColor: action == VocabularyWordAction.clear
                  ? theme.colorScheme.error
                  : null,
              onTap: () => Navigator.pop(context, action),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  },
);
