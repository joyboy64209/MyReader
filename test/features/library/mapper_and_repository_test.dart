import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/library/data/book_mapper.dart';
import 'package:myreader/features/library/data/json_library_repository.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';

import '../../helpers/test_helpers.dart';

void main() {
  _mapperTests();
  _progressTests();
  _repositoryTests();
}

BookItem _fullItem() {
  return BookItem(
    id: 'abc123',
    title: 'Solo Leveling',
    filePath: '/lib/files/abc123.cbz',
    fileName: 'Solo Leveling v01.cbz',
    format: BookFormat.cbz,
    category: BookCategory.manga,
    categoryEdited: true,
    addedAt: DateTime(2025, 1, 1),
    author: 'Chugong',
    series: 'Solo Leveling',
    year: 2019,
    volume: 'Vol. 1',
    publisher: 'D&C Webtoon',
    description: 'A hunter rises.',
    genres: const <String>['Action', 'Fantasy'],
    language: 'en',
    coverPath: '/lib/covers/abc123.cover',
    pageCount: 42,
    readingMode: ReadingMode.vertical,
    fileSize: 12345,
    progress: ReadingProgress(page: 5, total: 42, lastReadAt: DateTime(2025, 2, 3, 10, 30), finished: true),
  );
}

void _mapperTests() {
  test('BookMapper round-trips every field including progress and reading mode', () {
    final BookItem item = _fullItem();
    final BookItem copy = BookMapper.fromMap(BookMapper.toMap(item));
    expect(copy, item);
  });

  test('BookMapper tolerates missing and malformed fields', () {
    final BookItem item = BookMapper.fromMap(<String, dynamic>{
      'id': 'x',
      'title': 'Partial',
      'format': 'not-a-format',
      'category': 'manga',
      'year': '2019',
      'progress': <String, dynamic>{'page': '3', 'scroll': '0.5'},
    });

    expect(item.format, BookFormat.unknown);
    expect(item.category, BookCategory.manga);
    expect(item.year, 2019);
    expect(item.progress.page, 3);
    expect(item.progress.scroll, 0.5);
    expect(item.progress.total, 0);
    expect(item.genres, isEmpty);
    expect(item.author, isNull);
  });
}

void _progressTests() {
  test('ReadingProgress.fraction and percentLabel handle edge cases', () {
    expect(ReadingProgress.none.fraction, 0);
    expect(const ReadingProgress(page: 2, total: 4).percentLabel, '50%');
    expect(const ReadingProgress(page: 1, total: 4, scroll: 0.5).fraction, closeTo(0.375, 0.0001));
    expect(const ReadingProgress(page: 99, total: 4).fraction, 1);
  });
}

File _tempLibraryFile(String relativeName) {
  final Directory tempDir = Directory.systemTemp.createTempSync('myreader_repo_test');
  addTearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });
  return File(p.join(tempDir.path, relativeName));
}

void _repositoryTests() {
  test('loads an empty list when no file exists yet', () async {
    final JsonLibraryRepository repository = JsonLibraryRepository(_tempLibraryFile('library.json'));
    expect(await repository.loadAll(), isEmpty);
  });

  test('saves and reloads items', () async {
    final File file = _tempLibraryFile(p.join('nested', 'library.json'));
    final JsonLibraryRepository repository = JsonLibraryRepository(file);
    final List<BookItem> items = <BookItem>[
      makeBook(title: 'Dune', author: 'Frank Herbert', year: 1965),
      makeBook(title: 'Berserk', category: BookCategory.manga, format: BookFormat.cbz, progress: const ReadingProgress(page: 2, total: 9)),
    ];

    await repository.replaceAll(items);
    final List<BookItem> loaded = await repository.loadAll();

    expect(loaded, items);
    expect(file.existsSync(), isTrue);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('throws StorageException when the library file is damaged', () async {
    final File file = _tempLibraryFile('library.json');
    await file.writeAsString('{not json');
    final JsonLibraryRepository repository = JsonLibraryRepository(file);

    expect(repository.loadAll, throwsA(isA<StorageException>()));
  });
}
