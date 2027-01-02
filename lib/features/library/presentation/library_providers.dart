import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/data/book_importer.dart';
import 'package:myreader/features/library/data/import/file_picker_import_source.dart';
import 'package:myreader/features/library/data/import/picked_book_file.dart';
import 'package:myreader/features/library/data/import/saf_import_source.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_repository.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/presentation/import_progress_provider.dart';

/// Overridden in `main.dart` with the JSON file repository.
final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  throw UnimplementedError('libraryRepositoryProvider must be overridden.');
});

/// Overridden in `main.dart` with an importer that knows the app folders.
final libraryImporterProvider = Provider<BookImporter>((ref) {
  throw UnimplementedError('libraryImporterProvider must be overridden.');
});

/// Android uses the SAF pickers; other platforms use the file picker plugin.
final importSourceProvider = Provider<ImportSource>((ref) {
  return Platform.isAndroid ? SafImportSource() : const FilePickerImportSource();
});

/// Summary shown after an import finishes.
class ImportSummary {
  const ImportSummary({this.added = 0, this.skipped = 0, this.failed = 0, this.errors = const <String>[]});

  final int added;
  final int skipped;
  final int failed;
  final List<String> errors;

  bool get isEmpty => added == 0 && skipped == 0 && failed == 0;

  String get message {
    final List<String> parts = <String>[];
    if (added > 0) parts.add('$added added');
    if (skipped > 0) parts.add('$skipped already on the shelf');
    if (failed > 0) parts.add('$failed failed');
    return parts.isEmpty ? 'Nothing was added.' : parts.join(', ');
  }
}

/// Holds the library list and saves every change to the local repository.
class LibraryNotifier extends AsyncNotifier<List<BookItem>> {
  Future<void> _saveQueue = Future<void>.value();

  @override
  Future<List<BookItem>> build() {
    return ref.watch(libraryRepositoryProvider).loadAll();
  }

  List<BookItem> get _items => state.value ?? const <BookItem>[];

  /// Re-reads the library from storage, e.g. after an error.
  Future<void> reload() async {
    state = const AsyncLoading<List<BookItem>>();
    state = await AsyncValue.guard<List<BookItem>>(
      () => ref.read(libraryRepositoryProvider).loadAll(),
    );
  }

  /// Lets the user pick files or a folder and adds the supported books.
  Future<ImportSummary> importBooks({required bool folder}) async {
    final List<PickedBookFile> picked = await _pick(folder);
    if (picked.isEmpty) return const ImportSummary();
    final ImportProgressNotifier progress = ref.read(importProgressProvider.notifier)..start(picked.length);
    final List<BookItem> next = List<BookItem>.from(_items);
    final Set<String> known = <String>{for (final BookItem item in next) item.id};
    final _Tally tally = _Tally();
    final BookImporter importer = ref.read(libraryImporterProvider);
    for (final PickedBookFile file in picked) {
      progress.advance(file.name);
      await _importOne(importer, file, next, known, tally);
    }
    progress.finish();
    if (tally.added > 0) _setItems(next);
    return tally.toSummary();
  }

  /// Imports a downloaded catalog book and records where it came from.
  Future<ImportSummary> importDownloadedFile({
    required String fileName,
    required Future<void> Function(String destPath) copyTo,
    String? sourceName,
    String? sourceUrl,
    List<int>? coverBytes,
  }) async {
    final List<BookItem> next = List<BookItem>.from(_items);
    final Set<String> known = <String>{for (final BookItem item in next) item.id};
    final _Tally tally = _Tally();
    final PickedBookFile file = PickedBookFile(name: fileName, copyTo: copyTo);
    final ImportResult result = await ref.read(libraryImporterProvider).importFile(
          fileName,
          file.copyTo,
          sourceName: sourceName,
          sourceUrl: sourceUrl,
          coverBytes: coverBytes,
        );
    final BookItem? item = result.item;
    if (item == null) {
      tally.failed++;
      if (result.error != null) tally.errors.add(result.error!);
    } else if (known.add(item.id)) {
      next.add(item);
      tally.added++;
    } else {
      tally.skipped++;
    }
    if (tally.added > 0) _setItems(next);
    return tally.toSummary();
  }

  /// Imports a file that Android handed to the app through "Open with".
  Future<ImportSummary> importLocalFile(String fileName, String sourcePath) async {
    final List<BookItem> next = List<BookItem>.from(_items);
    final Set<String> known = <String>{for (final BookItem item in next) item.id};
    final _Tally tally = _Tally();
    final PickedBookFile file = PickedBookFile(
      name: fileName,
      copyTo: (String dest) => File(sourcePath).copy(dest),
    );
    await _importOne(ref.read(libraryImporterProvider), file, next, known, tally);
    if (tally.added > 0) _setItems(next);
    return tally.toSummary();
  }

  Future<List<PickedBookFile>> _pick(bool folder) async {
    try {
      final ImportSource source = ref.read(importSourceProvider);
      return folder ? await source.pickFolder() : await source.pickFiles();
    } catch (_) {
      return <PickedBookFile>[];
    }
  }

  Future<void> _importOne(
    BookImporter importer,
    PickedBookFile file,
    List<BookItem> next,
    Set<String> known,
    _Tally tally,
  ) async {
    final ImportResult result = await importer.importFile(file.name, file.copyTo);
    final BookItem? item = result.item;
    if (item == null) {
      tally.failed++;
      if (tally.errors.length < 3 && result.error != null) tally.errors.add(result.error!);
      return;
    }
    if (!known.add(item.id)) {
      tally.skipped++;
      return;
    }
    next.add(item);
    tally.added++;
  }

  void updateItem(BookItem updated) {
    _setItems(<BookItem>[
      for (final BookItem item in _items) item.id == updated.id ? updated : item,
    ]);
  }

  /// Merges the files of two entries under one grouped book.
  void mergeBooks(String firstId, String secondId) {
    if (firstId == secondId) return;
    final String key = 'manual:$firstId';
    _setItems(<BookItem>[
      for (final BookItem item in _items)
        item.id == firstId || item.id == secondId || item.groupOverride == key
            ? item.copyWith(groupOverride: key, groupSeparated: false)
            : item,
    ]);
  }

  /// Takes one file out of its format group.
  void separateBook(String id) {
    updateItem(bookById(id)!.copyWith(groupSeparated: true, groupOverride: null));
  }

  /// Applies metadata details that the user approved in the review sheet.
  void applySuggestions(BookItem updated, Iterable<String> fields) {
    final Set<String> edited = <String>{...updated.editedFields, ...fields};
    updateItem(updated.copyWith(editedFields: edited.toList()));
  }

  /// Applies a manual category correction from the user.
  void changeCategory(String id, BookCategory category) {
    final BookItem? item = bookById(id);
    if (item == null) return;
    updateItem(item.copyWith(category: category, categoryEdited: true));
  }

  /// Saves reading position without flagging the item as edited.
  void updateProgress(String id, ReadingProgress progress) {
    final List<BookItem> next = <BookItem>[
      for (final BookItem item in _items) item.id == id ? item.copyWith(progress: progress) : item,
    ];
    state = AsyncData<List<BookItem>>(List<BookItem>.unmodifiable(next));
    _persist(next);
  }

  /// Removes an item from the shelf and deletes its local copy and cover.
  Future<void> removeItem(String id) async {
    final BookItem? item = bookById(id);
    if (item == null) return;
    await _deleteQuietly(item.filePath);
    if (item.coverPath != null) await _deleteQuietly(item.coverPath!);
    _setItems(_items.where((BookItem entry) => entry.id != id).toList());
  }

  BookItem? bookById(String id) {
    for (final BookItem item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _setItems(List<BookItem> items) {
    state = AsyncData<List<BookItem>>(List<BookItem>.unmodifiable(items));
    _persist(items);
  }

  void _persist(List<BookItem> items) {
    final LibraryRepository repository = ref.read(libraryRepositoryProvider);
    final List<BookItem> snapshot = List<BookItem>.from(items);
    _saveQueue = _saveQueue.then((_) async {
      try {
        await repository.replaceAll(snapshot);
      } catch (_) {
        // Keep the in-memory shelf usable; the next change retries the save.
      }
    });
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A missing file should not block removing the item from the shelf.
    }
  }
}

class _Tally {
  int added = 0;
  int skipped = 0;
  int failed = 0;
  final List<String> errors = <String>[];

  ImportSummary toSummary() {
    return ImportSummary(added: added, skipped: skipped, failed: failed, errors: errors);
  }
}

final libraryControllerProvider =
    AsyncNotifierProvider<LibraryNotifier, List<BookItem>>(LibraryNotifier.new);

/// One book by id, or null when it was removed.
final bookByIdProvider = Provider.family<BookItem?, String>((ref, String id) {
  final List<BookItem> items = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
  for (final BookItem item in items) {
    if (item.id == id) return item;
  }
  return null;
});
