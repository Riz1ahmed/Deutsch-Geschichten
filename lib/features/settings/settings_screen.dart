import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:deutsch_geschichten/features/settings/about_section.dart';
import 'package:deutsch_geschichten/features/shared/feedback.dart';
import 'package:deutsch_geschichten/features/shared/reader_typography.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(userProvider).requireValue;
    final model = ref.read(userProvider.notifier);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Reading', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            const ReaderTypography(),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show English translation'),
              value: data.showEnglish,
              onChanged: (value) => save(
                context,
                model.change((data) => data.copyWith(showEnglish: value)),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show word highlights'),
              value: data.showHighlights,
              onChanged: (value) => save(
                context,
                model.change((data) => data.copyWith(showHighlights: value)),
              ),
            ),
            const Divider(height: 32),
            DropdownButtonFormField<ThemeMode>(
              initialValue: data.themeMode,
              decoration: const InputDecoration(labelText: 'Appearance'),
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (value) {
                if (value != null) {
                  save(
                    context,
                    model.change((data) => data.copyWith(themeMode: value)),
                  );
                }
              },
            ),
            const Divider(height: 32),
            const AboutSection(),
          ],
        ),
      ),
    );
  }
}
