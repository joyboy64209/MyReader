import 'package:myreader/core/formats/book_chapter.dart';

/// One full-text search match inside an opened ebook.
class SearchHit {
  const SearchHit({
    required this.chapterIndex,
    required this.blockIndex,
    required this.snippet,
    required this.chapterTitle,
  });

  final int chapterIndex;
  final int blockIndex;
  final String snippet;
  final String chapterTitle;

  /// Approximate scroll fraction for jumping to this block.
  double fractionFor(List<BookChapter> chapters) {
    final int count = chapters[chapterIndex].blocks.length;
    return count <= 1 ? 0 : (blockIndex / count).clamp(0.0, 1.0);
  }
}

/// Finds [query] in chapter titles and text blocks (case-insensitive).
List<SearchHit> searchChapters(List<BookChapter> chapters, String query, {int limit = 100}) {
  final String needle = query.trim().toLowerCase();
  if (needle.isEmpty) return const <SearchHit>[];
  final List<SearchHit> hits = <SearchHit>[];
  for (var c = 0; c < chapters.length && hits.length < limit; c++) {
    final BookChapter chapter = chapters[c];
    for (var b = 0; b < chapter.blocks.length && hits.length < limit; b++) {
      final String text = chapter.blocks[b].text;
      final int at = text.toLowerCase().indexOf(needle);
      if (at < 0) continue;
      hits.add(SearchHit(
        chapterIndex: c,
        blockIndex: b,
        chapterTitle: chapter.title,
        snippet: _snippet(text, at, needle.length),
      ));
    }
  }
  return hits;
}

String _snippet(String text, int at, int length) {
  final int start = (at - 40).clamp(0, text.length);
  final int end = (at + length + 60).clamp(0, text.length);
  final String part = text.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
  return '${start > 0 ? '…' : ''}$part${end < text.length ? '…' : ''}';
}
