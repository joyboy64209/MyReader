# MyReader

A local-first Android app for reading ebooks, manga and comics.
You pick files or folders from your device. MyReader keeps its own copy, cover and reading progress on the device. Nothing is uploaded. There is no account and no analytics.

## Features

- **Shelf:** responsive grid (3 columns on a phone, more on a tablet), empty, loading and error states.
- **Categories:** Books, Manga, Comics and Other. MyReader guesses the category from the format, the file name and comic metadata. You can change it for any book.
- **Organize:** search, filter by category, and sort by title, author, series/year/volume, author/series, author/year, year or last read. Sort direction can be flipped. Grouped views show a section header.
- **Import:** add single files or a whole folder. Files are copied into the app folder. Duplicates are skipped. Names like `Solo_Leveling_Vol_3_(2019).cbz` are cleaned to a title, year and volume.
- **Edit:** change title, author, series, year, volume, category and reading direction. Edit the description and genres where the format has them.
- **Read:** ebooks with chapters and text settings. Comics and manga in right-to-left, left-to-right or vertical scroll mode. PDF with pinch zoom. Progress (page, scroll and finished state) is saved per book.
- **Themes:** system, light and dark.

## Supported formats

| Format | Shelf | Read |
| --- | --- | --- |
| EPUB | yes | yes (in-house parser) |
| FB2 | yes | yes |
| MOBI, AZW3 | yes | yes (metadata and text via PalmDOC) |
| PDF | yes | yes (`pdfx` / Android PdfRenderer) |
| CBZ, CBR, ZIP, 7Z | yes | yes (`koni_archive`) |
| DJVU | yes | no (shown as unsupported in the reader) |

## Requirements

- Flutter 3.47.x with Dart 3.13.5 or newer (`pubspec.yaml` requires `sdk: ^3.13.5`).
- For an Android build: JDK 17 or newer and an Android SDK with a platform and build-tools installed.
  The app uses `compileSdk`, `targetSdk` and `minSdk` from the Flutter SDK defaults, Java 17 bytecode, Gradle 9.3.1 and Android Gradle Plugin 9.1.0.
- No API keys, accounts or other secrets are needed.

## Setup

```bash
flutter pub get
```

The `freezed` model files (`*.freezed.dart`) are checked in. If you change a model in `lib/features/**/domain/`, regenerate them:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Run

```bash
flutter devices
flutter run -d <device-id>
```

Connect an Android phone with USB debugging on, or start an emulator. MyReader needs Android; there is no web, iOS, desktop or Linux target in this repository.

## Build an APK

```bash
flutter build apk --debug
# or
flutter build apk --release
```

The output is in `build/app/outputs/flutter-apk/`.

## Test and analyze

```bash
flutter analyze
flutter test
```

`flutter test` runs the unit and widget tests and the architecture check.
The widget tests use an in-memory library and fake providers. They do not need a device, emulator or network.

## Architecture and the rule of 30

- **Rule of 30:** every function, method, widget `build` block, test callback and helper is 30 lines or fewer (braces included). Generated `*.freezed.dart` and `*.g.dart` files are excluded. `test/architecture/rule_of_30_test.dart` checks every `.dart` file in `lib/` and `test/` and fails the build on a longer block. To stay under the limit, split long build methods into small private widgets and extract test bodies into top-level helper functions.
- Feature folders: `lib/features/<name>/{data,domain,presentation}`. Shared code is in `lib/core/`.
- State: Riverpod (`flutter_riverpod` 3) with `Notifier`/`AsyncNotifier` providers. Routing: `go_router`. Models: `freezed` with JSON maps.
- Storage: a JSON file (`library.json`) in the app's private folder, plus a `files/` folder for copies and a `covers/` folder for cover images. Writes go to a temporary file first, then rename. Preferences use `shared_preferences`.
- File pickers: Android Storage Access Framework (`saf`) with a `file_picker` fallback.
- Readers: EPUB/FB2/MOBI parsing and comic archive reading are in `lib/core/formats/`. PDF uses `lib/core/formats/pdf_ops.dart` and `PdfViewPinch` from `pdfx`.

## Privacy

MyReader does not use the network. It has no analytics, crash reporting or ads. Books, covers, reading progress and settings stay in the app's private folder on the device. Removing a book from the shelf deletes MyReader's copy, cover and progress. It does not touch the original file you picked.

## Manual setup tasks

Steps done on the machine by hand, not in code:

1. **Android toolchain (for `flutter build apk` and `flutter run`):** install the Android SDK (Android Studio or the command-line tools) with a platform and build-tools, then run `flutter doctor --android-licenses` and accept the licenses. Set `ANDROID_HOME` (or `ANDROID_SDK_ROOT`) to the SDK path.
2. **JDK:** install JDK 17 or newer (the JDK bundled with Android Studio works) and make `java` available on `PATH`. Check with `flutter doctor`.
3. **Device or emulator:** for a real phone, turn on developer options and USB debugging and accept the computer's RSA key on the phone. For an emulator, create a virtual device in Android Studio's Device Manager.
4. **Release signing (optional):** `android/app/build.gradle.kts` still signs release builds with the debug key (marked `TODO`). For a real release, create a keystore with `keytool`, add a `key.properties` file and a signing config, and do not commit the keystore or its passwords. The `applicationId` is still the placeholder `com.myreader.myreader`; change it before publishing.
5. **Icon and app name:** the launcher icon comes from `assets/icon/app_icon.png`. If you change it, regenerate the Android launcher icons (for example with `flutter_launcher_icons`, which is not added to the project yet).
