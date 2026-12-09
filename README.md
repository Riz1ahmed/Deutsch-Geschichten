# Deutsch Geschichten

An offline Android and iOS Flutter reader with ten illustrated German–English stories from *German A1–A2 10 Short Stories*. The app opens to the story library. Tap a German word to mark it Known or Unknown, or clear a saved word. The Words tab lets you edit multiple meanings and export or restore your vocabulary.

## Run the project

Use Flutter 3.44 or later with Dart 3.13 or later. Open the unzipped project folder in Android Studio or VS Code, or run these commands from that folder with an Android or iOS target connected.

```sh
flutter pub get
flutter run
```

Android builds require the Android SDK and Java. iOS builds require macOS and Xcode. Select your signing team for a physical iOS device. The app reads local data after installation. The development tools may need internet access to obtain dependencies.

## Add a story on your phone

Open **Settings → Import Story**. Copy the JSON template and edit its fields while keeping the assigned integer ID. Save as a UTF-8 JSON file. Select that JSON and a WebP, PNG, JPG or JPEG image, then tap **Import Story**. The app copies both into its private library, names the illustration after the story ID and updates the saved JSON to match the image format. The original source files are preserved.

## Bundle more stories with the source

Put each story JSON in `assets/json/` and its illustration in `assets/images/`. Use a unique positive integer ID, a bilingual `title`, a `level` label, the illustration's filename in `image`, and bilingual entries in `story`. The app discovers bundled entries and derives level filters from the loaded stories. Rebuild to ship changes to bundled assets. When distributing updates, assign bundled additions IDs that avoid collisions with existing users' imports. If a collision occurs, the imported story remains visible.

## Vocabulary backup

In **Words**, choose **Export** and save `vocabulary_backup.json` outside the app. **Import** offers **Merge**, which takes the backup entry for a duplicate word, or **Replace**, which restores the vocabulary from the file. The backup covers word status and meanings. Keep the original JSON and illustration files for imported stories you want to retain outside the app. **Continue reading** opens the most recently viewed story from its beginning.

## Architecture and checks

Models and repositories live in `lib/data`. Riverpod view models live in `lib/state`. The screens, widgets, and feature-specific dialogs live under `lib/features`. Shared confirmations and snackbar feedback are in `lib/features/shared`, with app-wide styling in `lib/app_theme.dart`.

```sh
flutter analyze
flutter test
```
