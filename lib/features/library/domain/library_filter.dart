import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_item.dart';

/// Keeps items in [category] (null means All) that match [query].
/// Every word of the query must appear in the title, author, series or file name.
List<BookItem> filterLibrary(
  List<BookItem> items, {
  BookCategory? category,
  String query = '',
}) {
  final List<String> tokens = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((String token) => token.isNotEmpty)
      .toList();
  return items.where((BookItem item) {
    if (category != null && item.category != category) return false;
    if (tokens.isEmpty) return true;
    final String haystack = [
      item.title,
      item.author ?? '',
      item.series ?? '',
      item.fileName,
      item.genreText,
    ].join(' ').toLowerCase();
    return tokens.every(haystack.contains);
  }).toList();
}

/// Counts items per category for the filter menu. Index 0 is Books.
List<int> categoryCounts(List<BookItem> items) {
  final List<int> counts = List<int>.filled(BookCategory.values.length, 0);
  for (final BookItem item in items) {
    counts[item.category.index]++;
  }
  return counts;
}
