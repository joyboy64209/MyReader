import 'package:myreader/features/library/domain/book_grouping.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/title_cleaner.dart';
import 'package:myreader/features/metadata/domain/metadata_suggestion.dart';

/// Builds local metadata suggestions from related library entries, the file
/// name and the parsed title. It never changes a book by itself.
class MetadataSuggester {
  const MetadataSuggester._();

  static List<MetadataSuggestion> suggest(BookItem book, List<BookItem> library) {
    final List<MetadataSuggestion> result = <MetadataSuggestion>[];
    _fromRelated(book, library, result);
    _fromFileName(book, result);
    return _unique(result);
  }

  static void _fromRelated(BookItem book, List<BookItem> library, List<MetadataSuggestion> out) {
    for (final BookItem other in library) {
      if (other.id == book.id || !_isRelated(book, other)) continue;
      _addText(out, book, 'author', 'Author', book.author, other.author, 'Related book in your library');
      _addText(out, book, 'series', 'Series', book.series, other.series, 'Related book in your library');
      _addText(out, book, 'volume', 'Volume', book.volume, other.volume, 'Related book in your library');
      _addText(out, book, 'publisher', 'Publisher', book.publisher, other.publisher, 'Related book in your library');
      _addText(out, book, 'language', 'Language', book.language, other.language, 'Related book in your library');
      _addText(out, book, 'description', 'Description', book.description, other.description, 'Related book in your library');
      if (book.year == null && other.year != null) {
        out.add(MetadataSuggestion(
          field: 'year',
          label: 'Year',
          currentValue: book.yearLabel,
          suggestedValue: '${other.year}',
          source: 'Related book in your library',
        ));
      }
    }
  }

  static void _fromFileName(BookItem book, List<MetadataSuggestion> out) {
    _suggestYear(book, out);
    _suggestVolume(book, out);
    _suggestTitle(book, out);
  }

  static void _suggestYear(BookItem book, List<MetadataSuggestion> out) {
    final int? year = TitleCleaner.yearFrom(book.fileName);
    if (book.year == null && year != null) {
      out.add(MetadataSuggestion(
        field: 'year',
        label: 'Year',
        currentValue: book.yearLabel,
        suggestedValue: '$year',
        source: 'File name',
      ));
    }
  }

  static void _suggestVolume(BookItem book, List<MetadataSuggestion> out) {
    final String? volume = TitleCleaner.volumeFrom(book.fileName);
    if ((book.volume ?? '').trim().isEmpty && volume != null) {
      out.add(MetadataSuggestion(
        field: 'volume',
        label: 'Volume',
        currentValue: 'Not set',
        suggestedValue: volume,
        source: 'File name',
      ));
    }
  }

  static void _suggestTitle(BookItem book, List<MetadataSuggestion> out) {
    final String cleaned = TitleCleaner.cleanTitle(book.fileName);
    if (cleaned.isNotEmpty && _looksUncertain(book)) {
      out.add(MetadataSuggestion(
        field: 'title',
        label: 'Title',
        currentValue: book.title,
        suggestedValue: cleaned,
        source: 'File name',
      ));
    }
  }

  static bool _isRelated(BookItem a, BookItem b) {
    final String titleA = BookGrouping.normalizeTitle(a.title);
    final String titleB = BookGrouping.normalizeTitle(b.title);
    if (titleA.isNotEmpty && titleA == titleB) return true;
    return _sameSeriesVolume(a, b);
  }

  static bool _sameSeriesVolume(BookItem a, BookItem b) {
    final String? seriesA = _norm(a.series);
    final String? seriesB = _norm(b.series);
    final String? volumeA = _norm(a.volume);
    return seriesA != null && seriesA == seriesB && volumeA != null && volumeA == _norm(b.volume);
  }

  static bool _looksUncertain(BookItem book) {
    return book.title.trim().isEmpty || book.title == book.fileName || book.title.toLowerCase() == 'untitled';
  }

  static void _addText(
    List<MetadataSuggestion> out,
    BookItem book,
    String field,
    String label,
    String? current,
    String? candidate,
    String source,
  ) {
    final String? value = _norm(candidate);
    if (value == null) return;
    final String old = (current ?? '').trim();
    if (old == value) return;
    out.add(MetadataSuggestion(
      field: field,
      label: label,
      currentValue: old.isEmpty ? 'Not set' : old,
      suggestedValue: value,
      source: source,
    ));
  }

  static List<MetadataSuggestion> _unique(List<MetadataSuggestion> items) {
    final Set<String> seen = <String>{};
    final List<MetadataSuggestion> result = <MetadataSuggestion>[];
    for (final MetadataSuggestion item in items) {
      final String key = '${item.field}=${item.suggestedValue.toLowerCase()}';
      if (seen.add(key)) result.add(item);
    }
    return result;
  }

  static String? _norm(String? value) {
    final String trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
