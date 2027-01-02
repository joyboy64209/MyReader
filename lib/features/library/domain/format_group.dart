import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';

/// Files that appear to be the same book in different formats.
class FormatGroup {
  const FormatGroup({required this.key, required this.items});

  final String key;
  final List<BookItem> items;

  bool get isGrouped => items.length > 1;

  BookItem get primary => items.first;

  List<BookFormat> get formats => <BookFormat>[for (final BookItem item in items) item.format];

  bool contains(String id) => items.any((BookItem item) => item.id == id);

  String get formatLabel => formats.map((BookFormat f) => f.label).join(' · ');

  /// Used by [BookGrouping.byBookId] to map each file to its group.
  FormatGroup get asGroup => this;
}
