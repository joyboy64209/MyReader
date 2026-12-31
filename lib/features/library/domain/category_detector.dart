import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';

/// Guesses the shelf category of a file from its format and metadata.
///
/// Ebooks and PDF/DJVU start as Books. Comic archives start as Manga when
/// the ComicInfo tags, genres or folder name say so, and as Comics otherwise.
/// Users can always correct the guess in the library.
BookCategory detectCategory({
  required BookFormat format,
  String? pathHint,
  List<String> genres = const <String>[],
  String? mangaHint,
}) {
  if (format.isEbook || format.isPdf || format == BookFormat.djvu) {
    return BookCategory.books;
  }
  if (format.isComicArchive) {
    return _guessComicCategory(pathHint, genres, mangaHint);
  }
  return BookCategory.other;
}

BookCategory _guessComicCategory(
  String? pathHint,
  List<String> genres,
  String? mangaHint,
) {
  final String hint = (mangaHint ?? '').trim().toLowerCase();
  if (hint.startsWith('yes')) return BookCategory.manga;
  final bool mangaGenre = genres.any(
    (String genre) => genre.toLowerCase().contains('manga'),
  );
  if (mangaGenre) return BookCategory.manga;
  final String path = (pathHint ?? '').toLowerCase();
  if (_hasWord(path, 'manga') || _hasWord(path, 'manhwa') || _hasWord(path, 'manhua')) {
    return BookCategory.manga;
  }
  return BookCategory.comics;
}

bool _hasWord(String text, String word) {
  return RegExp('(^|[^a-z0-9])$word([^a-z0-9]|\$)').hasMatch(text);
}
