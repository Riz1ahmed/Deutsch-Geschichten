import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/story.dart';
import '../../view_models.dart';
import '../common.dart';
import 'reader.dart';

class StoryImportScreen extends ConsumerStatefulWidget {
  const StoryImportScreen({super.key});

  @override
  ConsumerState<StoryImportScreen> createState() => _StoryImportScreenState();
}

class _StoryImportScreenState extends ConsumerState<StoryImportScreen> {
  PlatformFile? json;
  PlatformFile? image;
  bool busy = false;

  Future<void> select({required bool selectJson}) async {
    setState(() => busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: selectJson
            ? ['json']
            : ['webp', 'png', 'jpg', 'jpeg'],
      );
      if (!mounted || files.isEmpty) return;
      setState(() {
        if (selectJson) {
          json = files.single;
        } else {
          image = files.single;
        }
      });
    } catch (_) {
      if (mounted) notify(context, 'Could not select the file.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> import() async {
    final jsonFile = json!;
    final imageFile = image!;
    final model = ref.read(libraryProvider.notifier);
    setState(() => busy = true);
    try {
      await model.importStory(
        utf8.decode(await jsonFile.readAsBytes()),
        await imageFile.readAsBytes(),
        imageFile.name,
      );
      if (!mounted) return;
      setState(() {
        json = null;
        image = null;
      });
      notify(context, 'Story imported.');
    } on FormatException catch (error) {
      if (mounted) notify(context, error.message);
    } catch (_) {
      if (mounted) notify(context, 'Could not import the story.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> confirmDelete(Story story) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete imported story?'),
        content: Text(
          '“${story.title.de}” and its illustration will be removed from your library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || busy || confirmed != true) return;
    setState(() => busy = true);
    try {
      await ref.read(libraryProvider.notifier).deleteImportedStory(story);
      if (mounted) notify(context, 'Imported story deleted.');
    } catch (_) {
      if (mounted) {
        notify(context, 'Could not finish deleting the imported story.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> copy(String text, String message) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) notify(context, message);
    } catch (_) {
      if (mounted) notify(context, 'Could not copy to the clipboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Import Story')),
      body: SafeArea(
        top: false,
        child: library.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              const Center(child: Text('Could not load the story library.')),
          data: (loaded) {
            final id = loaded.nextId;
            final imported = loaded.stories
                .where((story) => story.folder != null)
                .toList()
                .reversed;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => select(selectJson: true),
                      icon: const Icon(Icons.description_outlined),
                      label: Text(json?.name ?? 'Select JSON File'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => select(selectJson: false),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(image?.name ?? 'Select Image'),
                    ),
                    const Text(
                      'WebP, PNG, JPG or JPEG',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: busy || json == null || image == null
                          ? null
                          : import,
                      child: const Text('Import Story'),
                    ),
                    if (busy) const LinearProgressIndicator(),
                    const Divider(height: 40),
                    Text(
                      'How to create a story',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Paste the instructions into an AI (e.g. ChatGPT) to generate the image and JSON file. Then import both files.',
                    ),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Tips:',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text:
                                '  Check that the JSON ID is still $id.\n'
                                'Change A2 to A1, B1 or B2 for a different level. '
                                'Use “about ten” paragraphs for a longer story. Add tags to group stories.',
                          ),
                        ],
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => copy(
                              Story.aiInstructions(id),
                              'AI instructions copied.',
                            ),
                      child: const Text('AI Instructions'),
                    ),
                    const Divider(height: 40),
                    Text(
                      'Imported stories',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (imported.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No imported stories yet.'),
                      ),
                    for (final story in imported)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(story.title.de),
                        subtitle: Text('Story ${story.id}'),
                        onTap: busy
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ReaderScreen(story),
                                ),
                              ),
                        trailing: IconButton(
                          tooltip: 'Delete story',
                          onPressed: busy ? null : () => confirmDelete(story),
                          icon: const Icon(Icons.delete_outline),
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
