import 'package:myreader/core/utils/natural_compare.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_arrangement.dart';
import 'package:myreader/features/library/domain/library_group.dart';

typedef ItemComparator = int Function(BookItem a, BookItem b);

/// Orders and groups [items] for the shelf.
///
/// Simple sorts return one unnamed group. "Author → Year", "Author → Series"
/// and "Series → Year" return one group per first key with headers.
List<LibraryGroup> arrangeLibrary(
  List<BookItem> items,
  LibraryArrangement arrangement,
  bool ascending,
) {
  final bool asc = ascending;
  switch (arrangement) {
    case LibraryArrangement.title:
      return [_flat(items, _byTitle(asc))];
    case LibraryArrangement.author:
      return [_flat(items, _chain([_byAuthor(asc), _byTitle(asc)]))];
    case LibraryArrangement.series:
      return [_flat(items, _chain([_bySeries(asc), _byVolume, _byTitle(asc)]))];
    case LibraryArrangement.year:
      return [_flat(items, _chain([_byYear(asc), _byTitle(asc)]))];
    case LibraryArrangement.lastRead:
      return [_flat(items, _byLastRead(asc))];
    case LibraryArrangement.authorYear:
      return _group(items, (BookItem i) => i.author, 'Unknown author', asc, [_byYear(asc), _byTitle(asc)]);
    case LibraryArrangement.authorSeries:
      return _group(items, (BookItem i) => i.author, 'Unknown author', asc, [_bySeries(asc), _byVolume, _byTitle(asc)]);
    case LibraryArrangement.seriesYear:
      return _group(items, (BookItem i) => i.series, 'No series', asc, [_byYear(asc), _byVolume, _byTitle(asc)]);
  }
}

ItemComparator _byTitle(bool asc) {
  return (BookItem a, BookItem b) => _directedText(a.title, b.title, asc);
}

ItemComparator _byAuthor(bool asc) {
  return (BookItem a, BookItem b) => _directedText(a.author, b.author, asc);
}

ItemComparator _bySeries(bool asc) {
  return (BookItem a, BookItem b) => _directedText(a.series, b.series, asc);
}

ItemComparator _byYear(bool asc) {
  return (BookItem a, BookItem b) => _directedYear(a.year, b.year, asc);
}

int _byVolume(BookItem a, BookItem b) {
  final int? left = volumeNumber(a.volume);
  final int? right = volumeNumber(b.volume);
  if (left == null || right == null) {
    final int missing = _missingLast(left == null, right == null);
    if (missing != 0) return missing;
    return naturalCompare(a.volume ?? '', b.volume ?? '');
  }
  return left.compareTo(right);
}

ItemComparator _byLastRead(bool asc) {
  return (BookItem a, BookItem b) {
    final DateTime? left = a.progress.lastReadAt;
    final DateTime? right = b.progress.lastReadAt;
    if (left == null || right == null) return _missingLast(left == null, right == null);
    return asc ? left.compareTo(right) : right.compareTo(left);
  };
}

int _directedText(String? a, String? b, bool asc) {
  final String left = (a ?? '').trim();
  final String right = (b ?? '').trim();
  if (left.isEmpty || right.isEmpty) return _missingLast(left.isEmpty, right.isEmpty);
  final int result = naturalCompare(left, right);
  return asc ? result : -result;
}

int _directedYear(int? a, int? b, bool asc) {
  if (a == null || b == null) return _missingLast(a == null, b == null);
  return asc ? a.compareTo(b) : b.compareTo(a);
}

int _missingLast(bool aMissing, bool bMissing) {
  if (aMissing && bMissing) return 0;
  return aMissing ? 1 : -1;
}

ItemComparator _chain(List<ItemComparator> comparisons) {
  return (BookItem a, BookItem b) {
    for (final ItemComparator compare in comparisons) {
      final int result = compare(a, b);
      if (result != 0) return result;
    }
    return 0;
  };
}

LibraryGroup _flat(List<BookItem> items, ItemComparator compare) {
  return LibraryGroup(title: '', items: [...items]..sort(compare));
}

List<LibraryGroup> _group(
  List<BookItem> items,
  String? Function(BookItem) keyOf,
  String missingLabel,
  bool asc,
  List<ItemComparator> within,
) {
  final Map<String, List<BookItem>> buckets = <String, List<BookItem>>{};
  for (final BookItem item in items) {
    final String key = (keyOf(item) ?? '').trim();
    buckets.putIfAbsent(key, () => <BookItem>[]).add(item);
  }
  final List<String> keys = buckets.keys.toList()
    ..sort((String a, String b) => _directedText(a, b, asc));
  final ItemComparator compare = _chain(within);
  return [
    for (final String key in keys)
      LibraryGroup(
        title: key.isEmpty ? missingLabel : key,
        items: [...buckets[key]!]..sort(compare),
      ),
  ];
}
