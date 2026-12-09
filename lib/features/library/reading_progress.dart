import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/word.dart';

class ReadingProgress extends StatelessWidget {
  const ReadingProgress({
    super.key,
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
