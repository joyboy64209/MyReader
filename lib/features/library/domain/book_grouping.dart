import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/format_group.dart';

/// Groups different files of the same book using metadata and manual choices.
///
/// Automatic grouping needs the same title, author and category, different
/// formats, and compatible years. Similar titles alone never merge.
class BookGrouping {
  const BookGrouping._();

  static const List<BookFormat> preferenceOrder = <BookFormat>[
    BookFormat.epub,
    BookFormat.fb2,
    BookFormat.azw3,
    BookFormat.mobi,
    BookFormat.txt,
    BookFormat.pdf,
    BookFormat.cbz,
    BookFormat.cbr,
    BookFormat.zip,
    BookFormat.sevenZ,
    BookFormat.djvu,
    BookFormat.unknown,
  ];

  static List<FormatGroup> group(List<BookItem> items) {
    final Map<String, List<BookItem>> overrides = <String, List<BookItem>>{};
    final Map<String, List<BookItem>> buckets = <String, List<BookItem>>{};
    final List<FormatGroup> groups = <FormatGroup>[];
    for (final BookItem item in items) {
      if (item.groupSeparated) {
        groups.add(FormatGroup(key: 'single:${item.id}', items: <BookItem>[item]));
      } else if (item.groupOverride != null) {
        overrides.putIfAbsent(item.groupOverride!, () => <BookItem>[]).add(item);
      } else {
        final String? key = autoKey(item);
        if (key == null) {
          groups.add(FormatGroup(key: 'single:${item.id}', items: <BookItem>[item]));
        } else {
          buckets.putIfAbsent(key, () => <BookItem>[]).add(item);
        }
      }
    }
    for (final MapEntry<String, List<BookItem>> entry in overrides.entries) {
      groups.add(FormatGroup(key: 'override:${entry.key}', items: _sorted(entry.value)));
    }
    for (final MapEntry<String, List<BookItem>> entry in buckets.entries) {
      groups.addAll(_splitBucket(entry.key, _sorted(entry.value)));
    }
    return groups;
  }

  static Map<String, FormatGroup> byBookId(List<BookItem> items) {
    final Map<String, FormatGroup> result = <String, FormatGroup>{};
    for (final FormatGroup group in group(items)) {
      for (final BookItem item in group.items) {
        result[item.id] = group;
      }
    }
    return result;
  }

  /// Picks the user's preferred format when it can open, else another one.
  static BookItem preferred(
    FormatGroup group,
    BookFormat? preferredFormat, {
    bool Function(BookItem)? isAvailable,
  }) {
    final bool Function(BookItem) available = isAvailable ?? _always;
    if (preferredFormat != null) {
      for (final BookItem item in group.items) {
        if (item.format == preferredFormat && available(item)) return item;
      }
    }
    for (final BookFormat format in preferenceOrder) {
      for (final BookItem item in group.items) {
        if (item.format == format && available(item)) return item;
      }
    }
    return group.primary;
  }

  static String? autoKey(BookItem item) {
    final String title = normalizeTitle(item.title);
    final String author = normalizeAuthor(item.author);
    if (title.isEmpty || author.isEmpty) return null;
    return '$title|$author|${item.category.name}';
  }

  static String normalizeTitle(String? raw) {
    return (raw ?? '').toLowerCase().replaceAll(RegExp(r'[\s\-_:,.;()\[\]{}]+'), '');
  }

  static String normalizeAuthor(String? raw) {
    return (raw ?? '').toLowerCase().replaceAll(RegExp(r'[\s\-.]+'), ' ').trim();
  }

  static List<FormatGroup> _splitBucket(String key, List<BookItem> items) {
    final List<List<BookItem>> parts = <List<BookItem>>[];
    for (final BookItem item in items) {
      final List<BookItem>? target = _findPart(parts, item);
      if (target == null) {
        parts.add(<BookItem>[item]);
      } else {
        target.add(item);
      }
    }
    return <FormatGroup>[
      for (var index = 0; index < parts.length; index++)
        FormatGroup(key: 'auto:$key:$index', items: parts[index]),
    ];
  }

  static List<BookItem>? _findPart(List<List<BookItem>> parts, BookItem item) {
    for (final List<BookItem> part in parts) {
      final bool sameFormat = part.any((BookItem other) => other.format == item.format);
      final bool yearOk = part.every((BookItem other) => _yearsOk(other, item));
      if (!sameFormat && yearOk) return part;
    }
    return null;
  }

  static bool _yearsOk(BookItem a, BookItem b) {
    if (a.year == null || b.year == null) return true;
    return a.year == b.year;
  }

  static List<BookItem> _sorted(List<BookItem> items) {
    final List<BookItem> copy = List<BookItem>.from(items);
    copy.sort((BookItem a, BookItem b) {
      return preferenceOrder.indexOf(a.format).compareTo(preferenceOrder.indexOf(b.format));
    });
    return copy;
  }

  static bool _always(BookItem item) => true;
}
