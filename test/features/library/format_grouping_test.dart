import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_grouping.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/format_group.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

import '../../helpers/test_helpers.dart';

void main() {
  test('same book in two formats groups under one entry', _autoGroupsFormats);
  test('different authors or years keep separate entries', _separatesMismatches);
  test('preferred format wins and falls back when unavailable', _preferredFormatFallback);
  test('manual override and separated flag control grouping', _manualGrouping);
  test('library merge and separate actions update group fields', _controllerMergeSeparate);
}

List<BookItem> _sameBook() {
  return <BookItem>[
    makeBook(id: 'epub', title: 'Shared', format: BookFormat.epub, year: 2001),
    makeBook(id: 'fb2', title: 'Shared', format: BookFormat.fb2, year: 2001),
  ];
}

void _autoGroupsFormats() {
  final List<FormatGroup> groups = BookGrouping.group(_sameBook());
  expect(groups, hasLength(1));
  expect(groups.single.isGrouped, isTrue);
  expect(groups.single.items.map((BookItem item) => item.id), <String>['epub', 'fb2']);
  expect(groups.single.formats, <BookFormat>[BookFormat.epub, BookFormat.fb2]);
}

void _separatesMismatches() {
  final List<BookItem> items = <BookItem>[
    makeBook(id: 'a', title: 'Shared', author: 'Jane Writer', format: BookFormat.epub, year: 2001),
    makeBook(id: 'b', title: 'Shared', author: 'Other Writer', format: BookFormat.fb2, year: 2001),
    makeBook(id: 'c', title: 'Shared', author: 'Jane Writer', format: BookFormat.pdf, year: 2005),
  ];
  final List<FormatGroup> groups = BookGrouping.group(items);
  expect(groups, hasLength(3));
  expect(groups.every((FormatGroup group) => group.items.length == 1), isTrue);
}

void _preferredFormatFallback() {
  final FormatGroup group = FormatGroup(
    key: 'test',
    items: <BookItem>[
      makeBook(id: 'epub', title: 'Shared', format: BookFormat.epub),
      makeBook(id: 'pdf', title: 'Shared', format: BookFormat.pdf),
    ],
  );
  expect(BookGrouping.preferred(group, BookFormat.pdf).id, 'pdf');
  expect(BookGrouping.preferred(group, BookFormat.pdf, isAvailable: (BookItem item) => item.format != BookFormat.pdf).id, 'epub');
  expect(BookGrouping.preferred(group, BookFormat.mobi).id, 'epub');
}

void _manualGrouping() {
  final List<BookItem> items = <BookItem>[
    makeBook(id: 'a', title: 'One', author: 'A', format: BookFormat.epub).copyWith(groupOverride: 'manual:1'),
    makeBook(id: 'b', title: 'Two', author: 'B', format: BookFormat.fb2).copyWith(groupOverride: 'manual:1'),
    makeBook(id: 'c', title: 'Separate', author: 'C', format: BookFormat.epub).copyWith(groupSeparated: true),
  ];
  final List<FormatGroup> groups = BookGrouping.group(items);
  expect(groups, hasLength(2));
  expect(groups.any((FormatGroup group) => group.items.length == 2), isTrue);
  final Map<String, FormatGroup> byId = BookGrouping.byBookId(items);
  expect(byId['a']!.contains('b'), isTrue);
  expect(byId['c']!.items.single.id, 'c');
}

Future<void> _controllerMergeSeparate() async {
  final BookItem first = makeBook(id: 'one', title: 'One', format: BookFormat.epub);
  final BookItem second = makeBook(id: 'two', title: 'Two', format: BookFormat.fb2);
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(FakePreferencesStore()),
      libraryRepositoryProvider.overrideWithValue(InMemoryLibraryRepository(<BookItem>[first, second])),
      libraryImporterProvider.overrideWithValue(dummyImporter()),
      importSourceProvider.overrideWithValue(FakeImportSource()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(libraryControllerProvider.future);
  final LibraryNotifier notifier = container.read(libraryControllerProvider.notifier);
  notifier.mergeBooks('one', 'two');
  expect(BookGrouping.group(container.read(libraryControllerProvider).value!).single.items, hasLength(2));
  notifier.separateBook('one');
  expect(BookGrouping.group(container.read(libraryControllerProvider).value!), hasLength(2));
}
