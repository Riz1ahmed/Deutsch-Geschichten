import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/preferences.dart';
import '../../view_models.dart';
import '../common.dart';
import '../word_actions.dart';

enum _Restore { merge, replace }

enum _WordAction { changeStatus, editMeanings, clear }

class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key, this.initialFilter});

  final WordStatus? initialFilter;

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  late WordStatus? filter = widget.initialFilter;
  String query = '';
  bool busy = false;

  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final words = ref.read(userProvider).requireValue.words;
      final location = await FilePicker.saveFile(
        fileName: 'vocabulary_backup.json',
        bytes: Uint8List.fromList(utf8.encode(VocabularyBackup.encode(words))),
        mimeType: 'application/json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (mounted && location != null) {
        notify(context, 'Vocabulary backup saved.');
      }
    } catch (_) {
      if (mounted) notify(context, 'Could not save the vocabulary backup.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore() async {
    setState(() => busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty || !mounted) return;
      final backup = VocabularyBackup.decode(
        utf8.decode(await files.single.readAsBytes()),
      );
      if (!mounted) return;
      final mode = await showDialog<_Restore>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text('Restore ${backup.length} saved words?'),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, _Restore.merge),
              child: const ListTile(
                title: Text('Merge'),
                subtitle: Text(
                  'Add words and update duplicates from the backup.',
                ),
              ),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, _Restore.replace),
              child: const ListTile(
                title: Text('Replace'),
                subtitle: Text('Replace all saved words with the backup.'),
              ),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (mode == null || !mounted) return;
      await ref
          .read(userProvider.notifier)
          .restore(backup, replace: mode == _Restore.replace);
      if (mounted) notify(context, 'Vocabulary restored.');
    } on FormatException catch (error) {
      if (mounted) notify(context, error.message);
    } catch (_) {
      if (mounted) notify(context, 'Could not restore the vocabulary backup.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> showWord(String word, Word entry) async {
    final known = entry.status == WordStatus.known;
    final action = await showDialog<_WordAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(word),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              known ? 'Known' : 'Unknown',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            if (entry.meanings.isEmpty)
              const Text('No meanings saved.')
            else
              for (final meaning in entry.meanings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(meaning),
                ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _WordAction.changeStatus),
            child: Text(known ? 'Mark as Unknown' : 'Mark as Known'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _WordAction.editMeanings),
            child: Text(
              entry.meanings.isEmpty ? 'Add meaning' : 'Edit meanings',
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _WordAction.clear),
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _WordAction.changeStatus:
        await save(
          context,
          ref
              .read(userProvider.notifier)
              .mark(word, known ? WordStatus.unknown : WordStatus.known),
        );
      case _WordAction.editMeanings:
        await editMeanings(context, ref, word);
      case _WordAction.clear:
        await confirmClear(context, ref, word);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(userProvider).requireValue.words;
    final known = words.values
        .where((word) => word.status == WordStatus.known)
        .length;
    final matching =
        words.entries
            .where(
              (entry) =>
                  (filter == null || entry.value.status == filter) &&
                  (entry.key.contains(query) ||
                      entry.value.meanings.any(
                        (meaning) => meaning.toLowerCase().contains(query),
                      )),
            )
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              '$known known  ·  ${words.length - known} unknown',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : _export,
                  icon: const Icon(Icons.download),
                  label: const Text('Export'),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : _restore,
                  icon: const Icon(Icons.upload),
                  label: const Text('Import'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search words',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => query = value.toLowerCase().trim()),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (label, status) in [
                  ('All', null),
                  ('Known', WordStatus.known),
                  ('Unknown', WordStatus.unknown),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: filter == status,
                    onSelected: (_) => setState(() => filter = status),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (matching.isEmpty)
              Text(
                words.isEmpty
                    ? 'Tap a German word in a story to start saving vocabulary.'
                    : 'No matching words.',
              ),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                for (final entry in matching)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      entry.value.status == WordStatus.known
                          ? Icons.check_circle_outline
                          : Icons.help_outline,
                      size: 15,
                    ),
                    label: Text(
                      entry.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    tooltip: entry.value.status == WordStatus.known
                        ? 'Known'
                        : 'Unknown',
                    onPressed: () => showWord(entry.key, entry.value),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
