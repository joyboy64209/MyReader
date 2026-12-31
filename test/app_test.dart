import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/app.dart';
import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

import 'helpers/test_helpers.dart';

void main() {
  testWidgets('app opens on the empty library and settings can switch to dark', (WidgetTester tester) async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        preferencesStoreProvider.overrideWithValue(FakePreferencesStore()),
        libraryRepositoryProvider.overrideWithValue(InMemoryLibraryRepository()),
        libraryImporterProvider.overrideWithValue(dummyImporter()),
        importSourceProvider.overrideWithValue(FakeImportSource()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const MyReaderApp()));
    await tester.pumpAndSettle();

    expect(find.text('MyReader'), findsOneWidget);
    expect(find.text('Your shelf is empty'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).themeMode, ThemeMode.dark);

    await tester.scrollUntilVisible(find.text('Local and private'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Local and private'), findsOneWidget);
  });
}
