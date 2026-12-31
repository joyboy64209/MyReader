import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/app.dart';
import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/updates/data/release_checker.dart';
import 'package:myreader/features/updates/domain/app_release.dart';
import 'package:myreader/features/updates/presentation/update_service.dart';

import '../../helpers/test_helpers.dart';

void _expectVersionOrder() {
  expect(compareAppVersions('1.0.0', '1.0.0'), 0);
  expect(compareAppVersions('v1.2.0', '1.0.9'), 1);
  expect(compareAppVersions('1.0.0', '1.0.1'), -1);
  expect(compareAppVersions('1.1', '1.1.0'), 0);
}

void _expectReleaseParsing() {
  final AppRelease? release = parseLatestRelease(<String, dynamic>{
    'tag_name': 'v1.2.0',
    'html_url': 'https://github.com/joyboy64209/MyReader/releases/tag/v1.2.0',
    'body': 'Notes',
    'assets': <Map<String, String>>[
      <String, String>{'name': 'app-release.apk', 'browser_download_url': 'https://example.com/app-release.apk'},
    ],
  });
  expect(release?.version, '1.2.0');
  expect(release?.apkUrl, 'https://example.com/app-release.apk');
}

void _expectEmptyRelease() {
  expect(parseLatestRelease(null), isNull);
  expect(parseLatestRelease(<String, dynamic>{'tag_name': ''}), isNull);
  expect(const ReleaseChecker().owner, 'joyboy64209');
}

Future<void> _expectUpdatePrompt(WidgetTester tester) async {
  const UpdateOffer offer = UpdateOffer(
    currentVersion: '1.0.0',
    release: AppRelease(version: '1.2.0', pageUrl: 'https://example.com', apkUrl: 'https://example.com/app-release.apk'),
  );
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(rememberedPrefs()),
      libraryRepositoryProvider.overrideWithValue(InMemoryLibraryRepository()),
      libraryImporterProvider.overrideWithValue(dummyImporter()),
      importSourceProvider.overrideWithValue(FakeImportSource()),
      updateOfferProvider.overrideWith((Ref ref) async => offer),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const MyReaderApp()));
  await tester.pumpAndSettle();

  expect(find.text('Update available'), findsOneWidget);
  expect(find.text('Update now'), findsOneWidget);
  await tester.tap(find.text('Later'));
  await tester.pumpAndSettle();
  expect(find.text('Update available'), findsNothing);
}

void main() {
  test('compares app versions', _expectVersionOrder);
  test('parses the latest release and picks the APK asset', _expectReleaseParsing);
  test('missing or empty release data returns null', _expectEmptyRelease);
  testWidgets('shows an update prompt when a newer release exists', _expectUpdatePrompt);
}
