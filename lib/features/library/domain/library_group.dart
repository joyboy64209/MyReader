import 'package:myreader/features/library/domain/book_item.dart';

/// One shelf section. A flat sort produces a single group with an empty title.
class LibraryGroup {
  const LibraryGroup({required this.title, required this.items});

  final String title;
  final List<BookItem> items;

  bool get hasHeader => title.isNotEmpty;
}
