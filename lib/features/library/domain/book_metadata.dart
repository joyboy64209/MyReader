import 'dart:typed_data';

/// Metadata read from a book file, its archive tags or its file name.
/// Every field is optional because files are often incomplete.
class BookMetadata {
  const BookMetadata({
    this.title,
    this.author,
    this.series,
    this.year,
    this.volume,
    this.publisher,
    this.description,
    this.genres = const <String>[],
    this.language,
    this.pageCount,
    this.coverBytes,
    this.mangaHint,
  });

  final String? title;
  final String? author;
  final String? series;
  final int? year;
  final String? volume;
  final String? publisher;
  final String? description;
  final List<String> genres;
  final String? language;
  final int? pageCount;
  final Uint8List? coverBytes;

  /// Raw `Manga` value from ComicInfo.xml, e.g. "YesAndRightToLeft".
  final String? mangaHint;
}
