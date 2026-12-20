import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:deutsch_geschichten/app.dart';
import 'package:deutsch_geschichten/data/models/story.dart';
import 'package:deutsch_geschichten/data/models/user_data.dart';
import 'package:deutsch_geschichten/data/models/word.dart';
import 'package:deutsch_geschichten/data/repositories/preferences_repository.dart';
import 'package:deutsch_geschichten/data/repositories/story_repository.dart';
import 'package:deutsch_geschichten/state/library_view_model.dart';
import 'package:deutsch_geschichten/state/user_view_model.dart';

void main() {
  testWidgets('Reader applies the selected marking mode with one tap', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final directory = Directory.systemTemp.createTempSync('reader_test_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        storyRepositoryProvider.overrideWithValue(
          StoryRepository(directory: () async => directory),
        ),
      ],
    );
    addTearDown(container.dispose);
    final loaded = await tester.runAsync(() async {
      await container.read(libraryProvider.future);
      return true;
    });
    expect(loaded, true);
    await container.read(userProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DeutschGeschichtenApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sort stories'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<StorySort>, 'Oldest first'),
    );
    await tester.pumpAndSettle();
    expect((await PreferencesRepository().load()).storySort, StorySort.oldest);
    await tester.tap(find.byTooltip('Search stories'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Der kleine Hund');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Card, 'Der kleine Hund'));
    await tester.pumpAndSettle();

    expect(container.read(userProvider).requireValue.lastStory, 1);

    expect(find.text('Story 1'), findsNothing);
    expect(
      tester.widget<Text>(find.text('Der kleine Hund')).textAlign,
      TextAlign.center,
    );

    Future<void> openAppearance(String label) async {
      await tester.tap(find.byTooltip('Reading appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await openAppearance('Font');
    await tester.tap(find.byType(DropdownButtonFormField<ReaderFont>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lora').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect((await PreferencesRepository().load()).readerFont, ReaderFont.lora);

    await openAppearance('Alignment');
    await tester.tap(find.text('Left'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(
      (await PreferencesRepository().load()).readerAlignment,
      ReaderAlignment.left,
    );

    await openAppearance('Font size');
    final slider = find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider) + const Offset(30, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect((await PreferencesRepository().load()).fontSize, greaterThan(18));

    final paragraph = find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText().startsWith('Tom hat einen kleinen Hund.'),
    );
    await tester.ensureVisible(paragraph);
    await tester.pumpAndSettle();
    final render = tester.renderObject<RenderParagraph>(paragraph);
    final box = render
        .getBoxesForSelection(
          const TextSelection(baseOffset: 22, extentOffset: 26),
        )
        .first;
    final word = render.localToGlobal(box.toRect().center);
    await tester.tapAt(word);
    await tester.pumpAndSettle();
    expect(container.read(userProvider).requireValue.words, isEmpty);

    final knownControl = find.byTooltip('Mark known word');
    await tester.longPress(knownControl);
    await tester.pumpAndSettle();
    expect(find.text('Mark known word'), findsOneWidget);
    expect(container.read(userProvider).requireValue.words, isEmpty);
    await tester.tap(knownControl);
    await tester.pumpAndSettle();
    await tester.tapAt(word);
    await tester.pumpAndSettle();
    expect(
      container.read(userProvider).requireValue.words['hund']?.status,
      WordStatus.known,
    );
    expect(find.text('Add meaning'), findsNothing);

    final tom = render
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 3),
        )
        .first;
    await tester.tapAt(render.localToGlobal(tom.toRect().center));
    await tester.pumpAndSettle();
    expect(
      container.read(userProvider).requireValue.words['tom']?.status,
      WordStatus.known,
    );

    await tester.tap(find.byTooltip('Mark unknown word'));
    await tester.pumpAndSettle();
    await tester.tapAt(word);
    await tester.pumpAndSettle();
    expect(
      container.read(userProvider).requireValue.words['hund']?.status,
      WordStatus.unknown,
    );

    await tester.tap(find.byTooltip('Clear mark'));
    await tester.pumpAndSettle();
    expect(find.text('Enable Clear mode?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(userProvider).requireValue.words, contains('hund'));
    await tester.tap(find.byTooltip('Clear mark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable Clear'));
    await tester.pumpAndSettle();
    await tester.tapAt(word);
    await tester.tapAt(render.localToGlobal(tom.toRect().center));
    await tester.pumpAndSettle();
    expect(container.read(userProvider).requireValue.words, isEmpty);

    await tester.scrollUntilVisible(find.text('Mark as completed'), 400);
    await tester.tap(find.text('Mark as completed'));
    await tester.pumpAndSettle();
    expect(container.read(userProvider).requireValue.completed, {1});
    await tester.ensureVisible(find.text('Next story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next story'));
    await tester.pumpAndSettle();
    expect(find.text('Die drei kleinen Schweine'), findsOneWidget);
    expect(container.read(userProvider).requireValue.lastStory, 2);
    expect(container.read(userProvider).requireValue.completed, {1});

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Continue reading'), findsOneWidget);

    await tester.tap(find.byTooltip('Import Story'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Check that the JSON ID is still ${container.read(libraryProvider).requireValue.nextId}',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });
  testWidgets(
    'Import Story manages imported stories without library delete controls',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      SharedPreferences.setMockInitialValues({});
      final directory = Directory.systemTemp.createTempSync(
        'delete_card_test_',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final repository = StoryRepository(directory: () async => directory);
      final container = ProviderContainer(
        overrides: [storyRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      late Story newestBundled;
      final imported = await tester.runAsync(() async {
        final bundled = await repository.load();
        newestBundled = bundled.stories.last;
        final bytes = await File('assets/images/${bundled.stories.first.image}')
            .readAsBytes();
        final fixture =
            jsonDecode(Story.template(bundled.nextId)) as Map<String, dynamic>
              ..['tags'] = ['A2', 'Space Travel'];
        final story = await repository.importStory(
          jsonEncode(fixture),
          bytes,
          'cover.jpg',
        );
        await container.read(libraryProvider.future);
        return story;
      });
      expect(imported, isNotNull);
      await container.read(userProvider.future);
      final user = container.read(userProvider.notifier);
      await user.mark('hund', WordStatus.known);
      await user.meanings('hund', ['dog']);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DeutschGeschichtenApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byTooltip('Filter by tag'), findsOneWidget);
      await tester.tap(find.text('Known words'));
      await tester.pumpAndSettle();
      expect(find.text('My Vocabulary'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Known'))
            .selected,
        isTrue,
      );
      await tester.tap(find.widgetWithText(ActionChip, 'hund'));
      await tester.pumpAndSettle();
      expect(find.text('dog'), findsOneWidget);
      await tester.tap(find.text('Edit meanings'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'hound');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, 'hund'));
      await tester.pumpAndSettle();
      expect(find.text('hound'), findsOneWidget);

      await tester.tap(find.text('Mark as Unknown'));
      await tester.pumpAndSettle();
      expect(find.text('hund'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unknown words'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Unknown'))
            .selected,
        isTrue,
      );
      expect(find.text('hund'), findsOneWidget);
      await tester.tap(find.widgetWithText(ActionChip, 'hund'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as Known'));
      await tester.pumpAndSettle();
      expect(find.text('hund'), findsNothing);
      final storedWord = (await PreferencesRepository().load()).words['hund'];
      expect(storedWord?.status, WordStatus.known);
      expect(storedWord?.meanings, ['hound']);
      await tester.pageBack();
      await tester.pumpAndSettle();

      final importedCard = find.widgetWithText(Card, 'German title');
      final bundledCard = find.widgetWithText(Card, newestBundled.title.de);
      expect(
        tester.getTopLeft(importedCard).dy,
        lessThanOrEqualTo(tester.getTopLeft(bundledCard).dy),
      );
      await tester.tap(find.byTooltip('Filter by tag'));
      await tester.pumpAndSettle();
      final category = find.widgetWithText(
        CheckedPopupMenuItem<String>,
        'Space Travel',
      );
      await tester.ensureVisible(category);
      await tester.pumpAndSettle();
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(importedCard, findsOneWidget);
      expect(bundledCard, findsNothing);
      await tester.tap(find.byTooltip('Filter by tag'));
      await tester.pumpAndSettle();
      final allTags = find.widgetWithText(
        CheckedPopupMenuItem<String>,
        'All tags',
      );
      await tester.ensureVisible(allTags);
      await tester.pumpAndSettle();
      await tester.tap(allTags);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Search stories'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'German title');
      await tester.pumpAndSettle();
      expect(importedCard, findsOneWidget);
      expect(bundledCard, findsNothing);
      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      for (final (label, view) in [
        ('2-column Grid', StoryView.gridTwo),
        ('List', StoryView.list),
        ('Detail', StoryView.detail),
        ('3-column Grid', StoryView.grid),
      ]) {
        await tester.tap(find.byTooltip('Story view'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<StoryView>, label),
        );
        await tester.pumpAndSettle();
        expect((await PreferencesRepository().load()).storyView, view);
        if (view == StoryView.list) {
          expect(
            find.descendant(
              of: importedCard,
              matching: find.text('Story ${imported!.id}'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: importedCard,
              matching: find.text(imported.tags.first),
            ),
            findsOneWidget,
          );
        }
        if (view.columns != null) {
          expect(
            find.descendant(
              of: importedCard,
              matching: find.text(
                'Story ${imported!.id}  ·  ${imported.tags.first}',
              ),
            ),
            findsOneWidget,
          );

          final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
          expect(
            (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
                .crossAxisCount,
            view.columns,
          );
        }
      }
      expect(find.byTooltip('Imported story options'), findsNothing);
      expect(find.byTooltip('Delete story'), findsNothing);
      PackageInfo.setMockInitialValues(
        appName: 'Deutsch Geschichten',
        packageName: 'com.tricodelab.deutsch_geschichten',
        version: '8.1.3',
        buildNumber: '42',
        buildSignature: '',
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Import Story'), findsNothing);
      await tester.scrollUntilVisible(find.text('Developer'), 220);
      await tester.pumpAndSettle();
      expect(find.text('Version: 8.1.3+42'), findsOneWidget);
      expect(find.text('Rizwan Ahmed'), findsOneWidget);
      expect(find.widgetWithText(InkWell, 'GitHub'), findsOneWidget);
      expect(find.widgetWithText(InkWell, 'Portfolio'), findsOneWidget);
      expect(
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage,
        const AssetImage('assets/ss/riz1_scholars.webp'),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Import Story'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(OutlinedButton, 'JSON Template'),
        findsNothing,
      );
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final nextId = container.read(libraryProvider).requireValue.nextId;
      final instructions = find.widgetWithText(
        OutlinedButton,
        'AI Instructions',
      );
      await tester.ensureVisible(instructions);
      await tester.pumpAndSettle();
      await tester.tap(instructions);
      await tester.pumpAndSettle();
      expect(clipboard, Story.aiInstructions(nextId));
      final notice = find.byType(SnackBar);
      expect(
        find.descendant(
          of: notice,
          matching: find.text('AI instructions copied.'),
        ),
        findsOneWidget,
      );
      expect(
        Theme.of(tester.element(notice)).snackBarTheme.behavior,
        SnackBarBehavior.floating,
      );
      expect(clipboard, contains('Length: about six short paragraphs'));
      expect(clipboard, contains('German level: A2'));
      expect(clipboard, isNot(contains('exactly six')));
      expect(clipboard, contains('$nextId.json'));
      expect(clipboard, contains('2:1 landscape'));
      expect(clipboard, contains('"story"'));
      expect(clipboard, contains('"tags"'));

      final title = find.text('German title');
      await tester.scrollUntilVisible(title, 160);
      await tester.pumpAndSettle();
      expect(find.text('Das mutige Mädchen'), findsNothing);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.text('Deutsch'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Imported stories'), findsOneWidget);
      final delete = find.byTooltip('Delete story');
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.text('Delete imported story?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(delete, findsOneWidget);
      expect(Directory(imported!.folder!).existsSync(), isTrue);
    },
  );
}
