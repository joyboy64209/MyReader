import 'package:myreader/features/library/domain/book_category.dart';

/// Page flow used for comic archives and PDF files.
enum ReadingMode {
  leftToRight('Left to right'),
  rightToLeft('Right to left (manga)'),
  vertical('Vertical scroll');

  const ReadingMode(this.label);

  final String label;

  static ReadingMode? fromName(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final ReadingMode mode in values) {
      if (mode.name == name) return mode;
    }
    return null;
  }

  /// Manga reads right to left by default, everything else left to right.
  static ReadingMode defaultFor(BookCategory category) {
    return category == BookCategory.manga
        ? ReadingMode.rightToLeft
        : ReadingMode.leftToRight;
  }
}
