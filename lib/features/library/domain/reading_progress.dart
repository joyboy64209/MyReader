import 'package:freezed_annotation/freezed_annotation.dart';

part 'reading_progress.freezed.dart';

/// Saved position in a book.
///
/// For comic archives and PDFs, [page] is the zero-based page index.
/// For ebooks, [page] is the zero-based chapter index and [scroll] is the
/// scroll position inside that chapter (0..1).
@freezed
abstract class ReadingProgress with _$ReadingProgress {
  const ReadingProgress._();

  const factory ReadingProgress({
    @Default(0) int page,
    @Default(0) int total,
    @Default(0.0) double scroll,
    DateTime? lastReadAt,
    @Default(false) bool finished,
  }) = _ReadingProgress;

  static const ReadingProgress none = ReadingProgress();

  bool get hasStarted => lastReadAt != null;

  /// Overall completion between 0 and 1.
  double get fraction {
    if (total <= 0) return 0;
    final double safeScroll = scroll.clamp(0.0, 1.0);
    final int safePage = page.clamp(0, total);
    return ((safePage + safeScroll) / total).clamp(0.0, 1.0);
  }

  /// Human readable percentage, e.g. "42%".
  String get percentLabel => '${(fraction * 100).round()}%';
}
