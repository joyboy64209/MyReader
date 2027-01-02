# MyReader

A local-first Android app for reading ebooks, manga and comics.
You pick files or folders from your device. MyReader keeps its own copy, cover and reading progress on the device. Your profiles are stored on the device too. Books and profile data are not uploaded. There is no analytics.

## Features

- **Shelf:** responsive grid (3 columns on a phone, more on a tablet), empty, loading and error states.
- **Categories:** Books, Manga, Comics and Other. MyReader guesses the category from the format, the file name and comic metadata. You can change it for any book.
- **Organize:** search, filter by category, and sort by title, author, series/year/volume, author/series, author/year, year or last read. Sort direction can be flipped. Grouped views show a section header.
- **Alternate formats:** books with the same title, author, category and compatible years group under one shelf entry. The details screen shows the available formats, lets you pick a preferred format with fallback, and lets you merge or separate entries by hand. Reading progress and notes stay with each file.
- **Import:** add single files or a whole folder. Files are copied into the app folder. Duplicates are skipped. Names like `Solo_Leveling_Vol_3_(2019).cbz` are cleaned to a title, year and volume.
- **Edit:** change title, author, series, year, volume, category and reading direction. Edit the description and genres where the format has them.
- **Metadata suggestions:** review suggestions from the file name, related books and other local signals. Choose each field yourself. Nothing changes until you apply it, and edited fields are not overwritten silently.
- **Read:** ebooks (EPUB, TXT, FB2, MOBI, AZW3) in paged or continuous scroll mode, with font, line height, font family and reading color controls. Switch reading mode without losing your place. Full-text search jumps to a match. Text-to-speech reads the current chapter aloud through Android's speech service. Comics and manga in right-to-left, left-to-right or vertical scroll mode. PDF (experimental) with pinch zoom. Progress (page, scroll and finished state) is saved per book.
- **Notes and lookup:** add bookmarks, highlights and notes. Saving a note from selected text keeps the excerpt and its position. Selected text can open a dictionary (Wiktionary), Wikipedia, or DeepL translation when you configure the optional proxy.
- **Parallel reading:** open two books at once. Wide screens show a split view; phones show one book at a time with a switch that keeps both positions.
- **Open with:** Android file managers can open supported books directly in MyReader.
- **Sync (optional):** sync library, book files, covers, progress, notes and bookmarks between Android devices through your own WebDAV folder.
- **Browse:** browse OPDS catalogs. Built-in public-domain sources are Project Gutenberg and Standard Ebooks. You can add your own OPDS source. Downloads start only when you tap the download button, and the book keeps its source name and link.
- **Community (optional):** chat with other readers through a self-hosted server. The app supports 1:1 chats, public channels, private groups, book cards, blocking and reporting. See [docs/COMMUNITY.md](docs/COMMUNITY.md).
- **Share:** share a book with Android apps. The share text has the title, author, cover and source link. The ebook file is not attached unless you choose it.
- **Profiles:** create local profiles on the device. A profile has a username, an optional email, an optional picture and an optional password. "Remember this device" skips the password on the next launch. Profiles can be edited from Settings. There is no email login.
- **Updates:** when the app opens, it reads the latest GitHub release of this repository. If the release is newer than the installed version, a dialog offers **Update now**, which opens the APK download directly. No release link is needed.
- **Themes:** system, light and dark.

## Supported formats

| Format | Shelf | Read |
| --- | --- | --- |
| EPUB | yes | yes (in-house parser) |
| TXT | yes | yes (split into chapters) |
| FB2 | yes | yes |
| MOBI, AZW3 | yes | yes (metadata and text via PalmDOC) |
| PDF | yes | experimental (text fixed to page layout, no reflow, search, notes or selection; password-protected files fail; `pdfx` / Android PdfRenderer) |
| CBZ, CBR, ZIP, 7Z | yes | yes (`koni_archive`) |
| DJVU | yes | no (shown as unsupported in the reader) |

## Requirements

- Flutter 3.47.x with Dart 3.13.5 or newer (`pubspec.yaml` requires `sdk: ^3.13.5`).
- For an Android build: JDK 17 or newer and an Android SDK with a platform and build-tools installed.
  The app uses `compileSdk`, `targetSdk` and `minSdk` from the Flutter SDK defaults, Java 17 bytecode, Gradle 9.3.1 and Android Gradle Plugin 9.1.0.
- For Community chat: Node.js 20 or newer and a server address set at build time.
- No secret key is stored in the app or in the repository. Server settings use placeholders in `server/chat/.env.example`.

## Setup

```bash
flutter pub get
```

The `freezed` model files (`*.freezed.dart`) are checked in. If you change a model in `lib/features/**/domain/`, regenerate them:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Local profiles

Profiles stay on the device. Open the app, tap **Create a profile**, and enter a username. A password is optional. If you add a password, you enter it to sign in again. If **Remember this device** is on, the app opens the remembered profile on the next launch. No server or email service is needed.

### Community server (optional)

Community chat needs your own server address. See [docs/COMMUNITY.md](docs/COMMUNITY.md) for the server steps and the `CHAT_SERVER_URL` build setting. Without this setting, the Community tab shows a setup message and the rest of the app still works.

## Run

```bash
flutter devices
flutter run -d <device-id>
```

Connect an Android phone with USB debugging on, or start an emulator. MyReader needs Android; there is no web, iOS, desktop or Linux target in this repository.

For Community chat, pass the server address:

```bash
flutter run -d <device-id> --dart-define=CHAT_SERVER_URL=https://chat.example.org
```

## Build an APK

```bash
flutter build apk --debug
# or
flutter build apk --release
```

The output is in `build/app/outputs/flutter-apk/`.

## Test and analyze

```bash
flutter analyze --fatal-infos lib test
flutter test
```

`flutter test` runs the unit and widget tests and the architecture check.
The widget tests use an in-memory library and fake providers. They do not need a device, emulator, server or network.

## Architecture and the rule of 30

- **Rule of 30:** every function, method, widget `build` block, test callback and helper is 30 lines or fewer (braces included). Generated `*.freezed.dart` and `*.g.dart` files are excluded. `test/architecture/rule_of_30_test.dart` checks every `.dart` file in `lib/` and `test/` and fails the build on a longer block. To stay under the limit, split long build methods into small private widgets and extract test bodies into top-level helper functions.
- Feature folders: `lib/features/<name>/{data,domain,presentation}`. Shared code is in `lib/core/`.
- State: Riverpod (`flutter_riverpod` 3) with `Notifier`/`AsyncNotifier` providers. Routing: `go_router`. Models: `freezed` with JSON maps.
- Storage: a JSON file (`library.json`) in the app's private folder, plus a `files/` folder for copies and a `covers/` folder for cover images. Writes go to a temporary file first, then rename. Preferences use `shared_preferences`.
- File pickers: Android Storage Access Framework (`saf`) with a `file_picker` fallback.
- Readers: EPUB/FB2/MOBI parsing and comic archive reading are in `lib/core/formats/`. PDF uses `lib/core/formats/pdf_ops.dart` and `PdfViewPinch` from `pdfx`.
- Community server: `server/chat/` is a small Node.js HTTP and WebSocket server. Settings are in `server/chat/.env.example`.

## Privacy

MyReader has no analytics, crash reporting or ads. Books, covers, reading progress, settings and local profiles stay in the app's private folder on the device. Removing a book from the shelf deletes MyReader's copy, cover and progress. It does not touch the original file you picked.

The network requests are:

- **Update check:** a read-only call to `https://api.github.com/repos/joyboy64209/MyReader/releases/latest` when the app opens. If the phone is offline, the check is skipped quietly. The **Update now** button opens the APK download URL in the browser.
- **OPDS catalogs (optional):** when you browse or download from a catalog, the app requests the OPDS feed and the file you chose from that catalog's server. Download starts only when you tap the button.
- **Community (optional):** when you connect, the app sends your chosen community username, device id and chat messages to your community server. Without a configured server, the app sends no community requests.
- **WebDAV sync (optional):** only when you set a server URL and tap **Sync now**.

## DeepL translation proxy (optional)

The app never stores a DeepL API key. Translation calls a small proxy that you host, for example a Cloudflare Worker. See [docs/DEEPL_PROXY.md](docs/DEEPL_PROXY.md).

1. Deploy `server/deepl_proxy.js` to a Cloudflare Worker.
2. Add the Worker secret `DEEPL_AUTH_KEY` in the Cloudflare dashboard (Worker settings > Variables and Secrets). Add `DEEPL_API_URL` only for DeepL Pro (`https://api.deepl.com/v2/translate`).
3. In MyReader open **Settings > DeepL translation proxy** and enter the Worker URL (`https://<name>.<account>.workers.dev`).

Without this URL the Translate action shows a setup message. Dictionary and Wikipedia lookup work without setup.

## WebDAV sync (optional)

MyReader supports Android only, so sync covers Android phones and tablets. It uses your own WebDAV folder; no MyReader account or server is involved. See [docs/SYNC.md](docs/SYNC.md).

1. Create a folder in a WebDAV service (for example Nextcloud at `https://cloud.example.com/remote.php/dav/files/<user>/MyReader`).
2. Create an app password in that service.
3. In MyReader open **Settings > WebDAV sync server**, enter the folder URL, username and app password, then tap **Sync now**.

The folder URL, username and password are stored locally in the app's preferences on the device. Use an app password, not your main password. Without setup, sync is off and the app stays local.

## Release notes

See [CHANGELOG.md](CHANGELOG.md). Version 1.4.1 removes the last leftover email login-code code and adds focused tests. Version 1.4.0 adds local profiles with optional passwords, OPDS browse and download, metadata suggestions, alternate-format grouping, sharing, and optional Community chat through a self-hosted server. Existing library files and settings stay compatible.

## Manual setup tasks

Steps done on the machine by hand, not in code:

1. **Android toolchain (for `flutter build apk` and `flutter run`):** install the Android SDK (Android Studio or the command-line tools) with a platform and build-tools, then run `flutter doctor --android-licenses` and accept the licenses. Set `ANDROID_HOME` (or `ANDROID_SDK_ROOT`) to the SDK path.
2. **JDK:** install JDK 17 or newer (the JDK bundled with Android Studio works) and make `java` available on `PATH`. Check with `flutter doctor`.
3. **Device or emulator:** for a real phone, turn on developer options and USB debugging and accept the computer's RSA key on the phone. For an emulator, create a virtual device in Android Studio's Device Manager.
4. **Releases and updates:** set `version:` in `pubspec.yaml` to the new version (for example `1.4.1+7`), then push the matching tag (for example `v1.4.1`) to trigger the workflow. The workflow builds the APK and publishes a GitHub release with `app-release.apk` attached. Any installed MyReader with a lower version shows the update prompt the next time it opens. The app compares its `pubspec.yaml` version with the latest release tag, so keep them equal for each release.
5. **Release signing:** the release key is the PKCS12 keystore `.signing/myreader-release.p12` with its passwords in `.signing/credentials.txt`. The `.signing/` folder is git-ignored; back it up and keep it private. If the key is lost, installed apps cannot be updated. CI reads it from the GitHub Actions secrets `ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD` and `KEY_ALIAS`. The workflow verifies the signer certificate against the release certificate fingerprint and refuses to publish a tag build without the release key. APKs from v1.1.0 and older were signed with the debug key, so uninstall the old app once before you install v1.2.1; releases from v1.2.1 install over each other. The v1.2.0 APK used an openssl certificate that Android rejected; do not use it. The `applicationId` is still the placeholder `com.myreader.myreader`; change it before publishing.
6. **Icon and app name:** the launcher icon comes from `assets/icon/app_icon.png`. If you change it, regenerate the Android launcher icons (for example with `flutter_launcher_icons`, which is not added to the project yet).
7. **Community server:** copy `server/chat/.env.example` to `server/chat/.env`, replace the placeholder values, run `npm install` and `npm start`, then build the app with `--dart-define=CHAT_SERVER_URL=https://...`. See [docs/COMMUNITY.md](docs/COMMUNITY.md).
