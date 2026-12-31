import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/book_importer.dart';
import 'package:myreader/features/library/data/import/picked_book_file.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/data/metadata/book_metadata_reader.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/presentation/import_progress_provider.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

import '../../helpers/test_helpers.dart';
import '../formats/formats_test.dart' show fb2Xml;

void main() {
  _importTests();
  _editAndRemoveTests();
  _failureAndReloadTests();
}

Directory _tempDirForTest() {
  final Directory dir = Directory.systemTemp.createTempSync('myreader_controller_test');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

List<PickedBookFile> _starShelfFiles(Directory dir) {
  final File source = File(p.join(dir.path, 'src', 'Star Shelf.fb2'));
  source.parent.createSync(recursive: true);
  source.writeAsStringSync(fb2Xml);
  return <PickedBookFile>[PickedBookFile(name: 'Star Shelf.fb2', copyTo: (String dest) => source.copy(dest))];
}

ProviderContainer _buildContainer(Directory dir, InMemoryLibraryRepository repo, List<PickedBookFile> files) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(FakePreferencesStore()),
      libraryRepositoryProvider.overrideWithValue(repo),
      libraryImporterProvider.overrideWithValue(
        BookImporter(
          metadataReader: const BookMetadataReader(),
          filesDir: p.join(dir.path, 'lib', 'files'),
          coversDir: p.join(dir.path, 'lib', 'covers'),
        ),
      ),
      importSourceProvider.overrideWithValue(FakeImportSource(files)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void _expectStarShelfItem(BookItem item) {
  expect(item.title, 'Star Shelf');
  expect(item.author, 'Mary Writer');
  expect(item.series, 'Star Saga');
  expect(item.volume, '4');
  expect(item.year, 2021);
  expect(item.format, BookFormat.fb2);
  expect(item.category, BookCategory.books);
  expect(File(item.filePath).existsSync(), isTrue);
  expect(item.coverPath, isNotNull);
  expect(File(item.coverPath!).existsSync(), isTrue);
}

void _importTests() {
  test('imports a book, reads metadata and skips duplicates', () async {
    final Directory dir = _tempDirForTest();
    final ProviderContainer container = _buildContainer(dir, InMemoryLibraryRepository(), _starShelfFiles(dir));
    final LibraryNotifier notifier = container.read(libraryControllerProvider.notifier);
    expect(await container.read(libraryControllerProvider.future), isEmpty);

    final ImportSummary summary = await notifier.importBooks(folder: false);
    expect(summary.added, 1);
    _expectStarShelfItem(container.read(libraryControllerProvider).value!.single);

    final ImportSummary again = await notifier.importBooks(folder: true);
    expect(again.added, 0);
    expect(again.skipped, 1);
    expect(container.read(libraryControllerProvider).value, hasLength(1));
  });
}

void _editAndRemoveTests() {
  test('saves category edits, progress and removal', () async {
    final Directory dir = _tempDirForTest();
    final InMemoryLibraryRepository repo = InMemoryLibraryRepository();
    final ProviderContainer container = _buildContainer(dir, repo, _starShelfFiles(dir));
    final LibraryNotifier notifier = container.read(libraryControllerProvider.notifier);
    await notifier.importBooks(folder: false);
    final BookItem item = container.read(libraryControllerProvider).value!.single;

    notifier.changeCategory(item.id, BookCategory.manga);
    expect(container.read(libraryControllerProvider).value!.single.category, BookCategory.manga);
    expect(container.read(libraryControllerProvider).value!.single.categoryEdited, isTrue);

    notifier.updateProgress(item.id, ReadingProgress(page: 1, total: 2, lastReadAt: DateTime(2025, 1, 1)));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final List<BookItem> saved = await repo.loadAll();
    expect(saved.single.category, BookCategory.manga);
    expect(saved.single.progress.page, 1);
    expect(saved.single.progress.total, 2);

    await notifier.removeItem(item.id);
    expect(container.read(libraryControllerProvider).value, isEmpty);
    expect(File(item.filePath).existsSync(), isFalse);
    expect(File(item.coverPath!).existsSync(), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(await repo.loadAll(), isEmpty);
  });
}

void _failureAndReloadTests() {
  test('reports a failed import without crashing the shelf', () async {
    final Directory dir = _tempDirForTest();
    final List<PickedBookFile> files = <PickedBookFile>[
      PickedBookFile(name: 'Missing.epub', copyTo: (String dest) async => throw const FileSystemException('denied')),
    ];
    final ProviderContainer container = _buildContainer(dir, InMemoryLibraryRepository(), files);
    await container.read(libraryControllerProvider.future);

    final ImportSummary summary = await container.read(libraryControllerProvider.notifier).importBooks(folder: false);

    expect(summary.added, 0);
    expect(summary.failed, 1);
    expect(summary.errors, isNotEmpty);
    expect(container.read(libraryControllerProvider).value, isEmpty);
    expect(container.read(importProgressProvider), isNull);
  });

  test('reload() replaces state with what is stored', () async {
    final Directory dir = _tempDirForTest();
    final InMemoryLibraryRepository repo = InMemoryLibraryRepository(<BookItem>[makeBook(title: 'Stored')]);
    final ProviderContainer container = _buildContainer(dir, repo, <PickedBookFile>[]);

    expect((await container.read(libraryControllerProvider.future)).single.title, 'Stored');
    await repo.replaceAll(<BookItem>[makeBook(title: 'Changed outside')]);
    await container.read(libraryControllerProvider.notifier).reload();

    expect(container.read(libraryControllerProvider).value!.single.title, 'Changed outside');
  });
}
