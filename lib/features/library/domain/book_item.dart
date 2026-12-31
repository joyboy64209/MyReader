import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';

part 'book_item.freezed.dart';

/// One book, manga volume, comic issue or document on the shelf.
@freezed
abstract class BookItem with _$BookItem {
  const BookItem._();

  const factory BookItem({
    required String id,
    required String title,
    required String filePath,
    required String fileName,
    required BookFormat format,
    required BookCategory category,
    required DateTime addedAt,
    @Default(false) bool categoryEdited,
    String? author,
    String? series,
    int? year,
    String? volume,
    String? publisher,
    String? description,
    @Default(<String>[]) List<String> genres,
    String? language,
    String? coverPath,
    int? pageCount,
    ReadingMode? readingMode,
    @Default(0) int fileSize,
    @Default(ReadingProgress.none) ReadingProgress progress,
  }) = _BookItem;

  String get authorLabel => _textOr(author, 'Unknown author');

  String get seriesLabel => _textOr(series, 'No series');

  String get yearLabel => year?.toString() ?? 'Year unknown';

  String get genreText => genres.join(' ');

  /// True while the item is part-way through and not finished yet.
  bool get isInProgress => progress.hasStarted && !progress.finished;

  /// Reading mode the reader uses, honoring the per-item override.
  ReadingMode get effectiveReadingMode {
    return readingMode ?? ReadingMode.defaultFor(category);
  }

  String _textOr(String? value, String fallback) {
    final String trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }
}
