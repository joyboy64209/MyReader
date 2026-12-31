import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_repository.dart';

/// In-memory library used by tests and previews.
class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository([List<BookItem>? initial])
      : _items = List<BookItem>.from(initial ?? const <BookItem>[]);

  List<BookItem> _items;
  int saveCount = 0;

  @override
  Future<List<BookItem>> loadAll() async => List<BookItem>.unmodifiable(_items);

  @override
  Future<void> replaceAll(List<BookItem> items) async {
    _items = List<BookItem>.from(items);
    saveCount++;
  }
}
