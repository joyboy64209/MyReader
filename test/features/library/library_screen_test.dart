import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_arrangement.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

import '../../helpers/test_helpers.dart';

void main() {
  _emptyShelfTest();
  _filterTest();
  _searchTest();
  _sortTest();
  _themeTest();
  _longPressTest();
  _finishedCountTest();
}

Finder _bookCard(String id) => find.byKey(ValueKey<String>('book_$id'));

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _emptyShelfTest() {
  testWidgets('empty shelf shows the empty state with add buttons', (WidgetTester tester) async {
    await pumpLibraryScreen(tester);

    expect(find.text('Your shelf is empty'), findsOneWidget);
    expect(find.text('Add files'), findsOneWidget);
    expect(find.text('Add folder'), findsOneWidget);
    expect(find.byKey(const Key('add_books_fab')), findsOneWidget);
  });
}

void _filterTest() {
  testWidgets('shows shelf books and filters them with the category menu', (WidgetTester tester) async {
    final ProviderContainer container = await pumpLibraryScreen(
      tester,
      items: <BookItem>[
        makeBook(title: 'Dune', author: 'Frank Herbert', category: BookCategory.books),
        makeBook(title: 'Berserk', author: 'Kentaro Miura', category: BookCategory.manga, format: BookFormat.cbz),
      ],
    );

    expect(_bookCard('dune'), findsOneWidget);
    expect(_bookCard('berserk'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category_filter_menu')));
    await tester.pumpAndSettle();
    expect(find.text('Comics'), findsOneWidget);
    await tester.tap(find.text('Manga'));
    await tester.pumpAndSettle();

    expect(_bookCard('berserk'), findsOneWidget);
    expect(_bookCard('dune'), findsNothing);
    expect(container.read(libraryFilterProvider).category, BookCategory.manga);
  });
}

void _searchTest() {
  testWidgets('search with no matches shows the no-match state and can be cleared', (WidgetTester tester) async {
    await pumpLibraryScreen(tester, items: <BookItem>[makeBook(title: 'Dune')]);

    await tester.enterText(find.byKey(const Key('library_search_field')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No books match'), findsOneWidget);

    await tester.tap(find.text('Clear filters and search'));
    await tester.pumpAndSettle();
    expect(_bookCard('dune'), findsOneWidget);
  });
}

void _sortTest() {
  testWidgets('sort sheet applies a grouped arrangement and saves it', (WidgetTester tester) async {
    final FakePreferencesStore preferences = FakePreferencesStore();
    final ProviderContainer container = await pumpLibraryScreen(
      tester,
      preferences: preferences,
      items: <BookItem>[
        makeBook(title: 'Dune', author: 'Frank Herbert', year: 1965),
        makeBook(title: 'Dune Messiah', author: 'Frank Herbert', year: 1969),
        makeBook(title: 'Anonymous', author: null, year: 2000),
      ],
    );

    await tester.tap(find.byKey(const Key('sort_button')));
    await tester.pumpAndSettle();
    expect(find.text('Sort & group'), findsOneWidget);

    await _tapVisible(tester, find.text('Author → Year'));

    expect(container.read(libraryFilterProvider).arrangement, LibraryArrangement.authorYear);
    expect(preferences.raw('library_arrangement'), 'authorYear');
    expect(find.text('Frank Herbert'), findsWidgets);
    expect(find.text('Unknown author'), findsWidgets);
  });
}

void _themeTest() {
  testWidgets('theme toggle switches to dark and stores the choice', (WidgetTester tester) async {
    final FakePreferencesStore preferences = FakePreferencesStore();
    final ProviderContainer container = await pumpLibraryScreen(tester, preferences: preferences);

    expect(container.read(settingsProvider).themeMode, ThemeMode.system);
    await tester.tap(find.byKey(const Key('theme_toggle')));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
    expect(preferences.raw('settings_theme_mode'), 'dark');
  });
}

void _finishedCountTest() {
  testWidgets('shelf shows the count of finished books', (WidgetTester tester) async {
    final ReadingProgress done = ReadingProgress(page: 1, total: 1, lastReadAt: DateTime(2025), finished: true);
    await pumpLibraryScreen(
      tester,
      items: <BookItem>[
        makeBook(title: 'Dune', progress: done),
        makeBook(title: 'Emma', progress: done),
        makeBook(title: 'Ulysses'),
      ],
    );

    expect(find.text('2 of 3 finished'), findsOneWidget);
    expect(find.byKey(const Key('finished_count')), findsOneWidget);
  });
}

void _longPressTest() {
  testWidgets('long press opens actions and lets the user correct the category', (WidgetTester tester) async {
    final InMemoryLibraryRepository repo = InMemoryLibraryRepository(<BookItem>[
      makeBook(title: 'Dune', category: BookCategory.books),
    ]);
    final ProviderContainer container = await pumpLibraryScreen(tester, repository: repo);

    await tester.longPress(_bookCard('dune'));
    await tester.pumpAndSettle();
    expect(find.text('Edit details'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Manga'));
    await tester.pumpAndSettle();

    final BookItem updated = container.read(libraryControllerProvider).value!.single;
    expect(updated.category, BookCategory.manga);
    expect(updated.categoryEdited, isTrue);
    expect(find.text('Moved to Manga.'), findsOneWidget);
  });
}
