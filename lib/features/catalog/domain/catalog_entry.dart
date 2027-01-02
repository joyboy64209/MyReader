import 'package:myreader/features/library/domain/book_format.dart';

/// One book entry in an OPDS catalog feed.
class CatalogEntry {
  const CatalogEntry({
    required this.id,
    required this.title,
    required this.author,
    this.summary = '',
    this.coverUrl,
    this.downloadUrl,
    this.entryUrl,
    this.format = BookFormat.unknown,
  });

  final String id;
  final String title;
  final String author;
  final String summary;
  final String? coverUrl;
  final String? downloadUrl;
  final String? entryUrl;
  final BookFormat format;

  String get authorLabel => author.trim().isEmpty ? 'Unknown author' : author;
}

/// A link inside an OPDS feed: a section, next page or a file.
class CatalogLink {
  const CatalogLink({required this.rel, required this.href, this.title = ''});

  final String rel;
  final String href;
  final String title;
}

/// Parsed OPDS Atom feed.
class OpdsFeed {
  const OpdsFeed({
    required this.title,
    required this.entries,
    this.navigation = const <CatalogLink>[],
    this.nextUrl,
  });

  final String title;
  final List<CatalogEntry> entries;
  final List<CatalogLink> navigation;
  final String? nextUrl;
}
