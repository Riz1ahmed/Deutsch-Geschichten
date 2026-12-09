import 'package:flutter/material.dart';

import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/models/user_data.dart';
import 'package:deutsch_geschichten/features/shared/illustration.dart';

class StoryCard extends StatelessWidget {
  const StoryCard(
    this.story,
    this.view,
    this.completed,
    this.open, {
    super.key,
  });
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
