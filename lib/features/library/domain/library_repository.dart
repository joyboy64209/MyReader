import 'package:myreader/features/library/domain/book_item.dart';

/// Contract for storing the local library (items, metadata and progress).
abstract interface class LibraryRepository {
  /// Loads every saved item. Returns an empty list for a fresh install.
  Future<List<BookItem>> loadAll();

  /// Replaces the saved library with [items].
  Future<void> replaceAll(List<BookItem> items);
}
