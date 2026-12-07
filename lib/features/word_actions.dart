import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/preferences.dart';
import '../view_models.dart';
import 'common.dart';

Future<void> confirmClear(
  BuildContext context,
  WidgetRef ref,
  String word,
) async {
  final viewModel = ref.read(userProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Clear word?'),
      content: Text(
        'This will remove “$word” and its saved meanings from your vocabulary.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Clear'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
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
