# Deutsch Geschichten

An offline German–English story reader for Android and iOS. Read illustrated stories at your level, mark unfamiliar words as you go, and build your own vocabulary list.

[Download the Android APK](https://github.com/Riz1ahmed/Deutsch-Geschichten/releases) · [Run from source](#run-from-source)

<p align="center">
  <a href="assets/ss/featuegraphy.webp">
    <img src="assets/ss/featuegraphy.webp" width="720" alt="Deutsch Geschichten feature preview showing the story library, bilingual reader, vocabulary practice, typography settings, progress, and story import">
  </a>
</p>

The current bundled library contains **100 illustrated A1–A2 stories**.

## Features

- **Story library** · Search by title, story number, or tag. Filter by level or category and browse in a two- or three-column grid, a compact list, or detail view.
- **Bilingual reader** · Read German with optional English translations. Choose from eight bundled fonts or your system font, set the text size from 10 to 28, and switch between left and justified alignment.
- **Vocabulary** · Mark words as Known or Unknown in the reader with one tap once a mode is selected. Open a word from the compact vocabulary list to see or edit its meanings, change its status, or clear it.
- **Reading progress** · See known and unknown word counts and completed stories on the home screen. **Continue reading** reopens the most recently viewed story. **Next story** follows the library’s sort order and active tag filter.
- **Custom stories** · Import an illustrated story at any level using a JSON file and a cover image. The library, fonts, vocabulary, and progress are available offline.

## Import your own story

1. Tap **Import Story** beside **Stories** on the home screen.
2. Tap **AI Instructions** and paste the prompt into an AI that can generate a JSON file and a cover image. The prompt includes the next story ID, the bilingual JSON format, and guidance for a 2:1 illustrated cover.
3. Select the JSON and its WebP, PNG, JPG, or JPEG image, then tap **Import Story**. Check that the ID in the JSON matches the one shown in the app.

The **Imported stories** list lets you preview or remove your imported entries. The app saves copies in its local library, names the cover after the story ID, and updates the saved JSON to match.

<details>
<summary>Story JSON format</summary>

Use a positive integer ID, a bilingual title, tags, a cover filename, and at least one bilingual paragraph. The number below is an example. For an in-app import, use the ID shown on **Import Story**.

```json
{
  "id": 101,
  "title": { "de": "Ein neuer Weg", "en": "A New Path" },
  "tags": ["A2", "Adventure"],
  "image": "101.webp",
  "story": [
    {
      "de": "Am Samstag entdeckt Lina einen neuen Weg durch den Wald.",
      "en": "On Saturday, Lina discovers a new path through the forest."
    }
  ]
}
```

To bundle stories with the source, place JSON files in `assets/json/` and covers in `assets/images/`, then rebuild the app. Use unique IDs and matching cover filenames.

</details>

## Vocabulary backup

Tap **Known words** or **Unknown words** on the home screen to open **My Vocabulary**. Choose **Export** to save `vocabulary_backup.json`. To restore it, choose **Import**, then **Merge** to add entries and update duplicates, or **Replace** to restore the saved list in full. The backup covers word status and meanings.

## Run from source

Use a Flutter SDK with **Dart 3.13 or later**. Android builds require the Android SDK and Java. iOS builds require macOS and Xcode.

From the project directory, with a device or simulator available:

```sh
flutter pub get
flutter run
```

The app uses Material 3 and Riverpod. Feature screens and their widgets live in [`lib/features`](lib/features/), view models in [`lib/state`](lib/state/), and models and repositories in [`lib/data`](lib/data/).

```sh
flutter analyze
flutter test
```

```sh
flutter build apk --release --target-platform android-arm,android-arm64
```