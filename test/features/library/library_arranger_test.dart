import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_arrangement.dart';
import 'package:myreader/features/library/domain/library_arranger.dart';
import 'package:myreader/features/library/domain/library_filter.dart';
import 'package:myreader/features/library/domain/library_group.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';

import '../../helpers/test_helpers.dart';

final List<BookItem> _filterItems = <BookItem>[
  makeBook(title: 'Dune', author: 'Frank Herbert', category: BookCategory.books),
  makeBook(title: 'Berserk Vol 2', author: 'Kentaro Miura', category: BookCategory.manga, format: BookFormat.cbz),
  makeBook(title: 'Spider-Man', author: 'Stan Lee', category: BookCategory.comics, format: BookFormat.cbz),
  makeBook(title: 'Untitled Notes', author: null, category: BookCategory.other),
];

final List<BookItem> _shelfItems = <BookItem>[
  makeBook(title: 'Book 10', author: 'Alice', series: 'Saga', year: 2019, volume: 'Vol. 10'),
  makeBook(title: 'Book 2', author: 'Alice', series: 'Saga', year: 2015, volume: 'Vol. 2'),
  makeBook(title: 'Loose Story', author: 'Alice', series: null, year: null, volume: null),
  makeBook(title: 'Zeta', author: 'Bob', series: 'Alpha', year: 2021, volume: 'Vol. 1'),
  makeBook(title: 'Anonymous', author: null, series: null, year: 2010),
];

void main() {
  _filterTests();
  _flatSortTests();
  _groupedSortTests();
  _dateSortTests();
}

void _filterTests() {
  test('filters by category and keeps everything for All', () {
    expect(filterLibrary(_filterItems, category: BookCategory.manga).map((BookItem b) => b.title), <String>['Berserk Vol 2']);
    expect(filterLibrary(_filterItems, category: null), hasLength(4));
  });

  test('searches title, author and file name with all words matching', () {
    expect(filterLibrary(_filterItems, query: 'herbert').single.title, 'Dune');
    expect(filterLibrary(_filterItems, query: 'spider stan').single.title, 'Spider-Man');
    expect(filterLibrary(_filterItems, query: 'zzz'), isEmpty);
  });

  test('counts items per category', () {
    final List<int> counts = categoryCounts(_filterItems);
    expect(counts[BookCategory.books.index], 1);
    expect(counts[BookCategory.manga.index], 1);
    expect(counts[BookCategory.comics.index], 1);
    expect(counts[BookCategory.other.index], 1);
  });
}

void _flatSortTests() {
  test('title sort is flat and natural (Vol 2 before Vol 10)', () {
    final List<LibraryGroup> groups = arrangeLibrary(_shelfItems, LibraryArrangement.title, true);
    expect(groups, hasLength(1));
    expect(groups.single.hasHeader, isFalse);
    expect(groups.single.items.map((BookItem b) => b.title), <String>['Anonymous', 'Book 2', 'Book 10', 'Loose Story', 'Zeta']);
  });

  test('author sort keeps missing authors last in both directions', () {
    final List<BookItem> asc = arrangeLibrary(_shelfItems, LibraryArrangement.author, true).single.items;
    final List<BookItem> desc = arrangeLibrary(_shelfItems, LibraryArrangement.author, false).single.items;
    expect(asc.last.author, isNull);
    expect(desc.last.author, isNull);
    expect(desc.first.author, 'Bob');
  });
}

void _groupedSortTests() {
  test('series, year and volume order inside groups with missing values last', () {
    final List<LibraryGroup> groups = arrangeLibrary(_shelfItems, LibraryArrangement.seriesYear, true);
    expect(groups.map((LibraryGroup g) => g.title), <String>['Alpha', 'Saga', 'No series']);
    expect(groups[1].items.map((BookItem b) => b.year), <int?>[2015, 2019]);
    expect(groups[2].items.map((BookItem b) => b.year), <int?>[2010, null]);
  });

  test('author -> series groups by author and orders by series then volume', () {
    final List<LibraryGroup> groups = arrangeLibrary(_shelfItems, LibraryArrangement.authorSeries, true);
    expect(groups.map((LibraryGroup g) => g.title), <String>['Alice', 'Bob', 'Unknown author']);
    final List<BookItem> alice = groups.first.items;
    expect(alice.map((BookItem b) => b.volume), <String?>['Vol. 2', 'Vol. 10', null]);
    expect(alice.last.title, 'Loose Story');
  });

  test('author -> year groups by author and orders by year', () {
    final List<LibraryGroup> groups = arrangeLibrary(_shelfItems, LibraryArrangement.authorYear, true);
    expect(groups.first.title, 'Alice');
    expect(groups.first.items.map((BookItem b) => b.year), <int?>[2015, 2019, null]);
    expect(groups.last.title, 'Unknown author');
  });
}

void _dateSortTests() {
  test('year sort puts unknown years last and respects descending order', () {
    final List<BookItem> asc = arrangeLibrary(_shelfItems, LibraryArrangement.year, true).single.items;
    final List<BookItem> desc = arrangeLibrary(_shelfItems, LibraryArrangement.year, false).single.items;
    expect(asc.last.year, isNull);
    expect(desc.last.year, isNull);
    expect(asc.first.year, 2010);
    expect(desc.first.year, 2021);
  });

  test('last read sort puts the most recent first and never-read items last', () {
    final DateTime now = DateTime(2025, 1, 1);
    final List<BookItem> read = <BookItem>[
      makeBook(title: 'Never'),
      makeBook(title: 'Old', progress: ReadingProgress(page: 1, total: 10, lastReadAt: now.subtract(const Duration(days: 3)))),
      makeBook(title: 'New', progress: ReadingProgress(page: 1, total: 10, lastReadAt: now)),
    ];
    final List<BookItem> sorted = arrangeLibrary(read, LibraryArrangement.lastRead, false).single.items;
    expect(sorted.map((BookItem b) => b.title), <String>['New', 'Old', 'Never']);
  });
}
