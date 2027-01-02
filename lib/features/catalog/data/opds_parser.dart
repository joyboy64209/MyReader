import 'package:xml/xml.dart';

import 'package:myreader/features/catalog/domain/catalog_entry.dart';
import 'package:myreader/features/library/domain/book_format.dart';

/// Turns an OPDS Atom XML document into an [OpdsFeed].
class OpdsParser {
  const OpdsParser._();

  static OpdsFeed parse(String xml, String baseUrl) {
    final XmlDocument document = XmlDocument.parse(xml);
    final XmlElement? feed = _first(document, 'feed');
    final List<CatalogEntry> entries = <CatalogEntry>[];
    final List<CatalogLink> navigation = <CatalogLink>[];
    String? nextUrl;
    if (feed == null) return OpdsFeed(title: 'Catalog', entries: entries);
    for (final XmlElement child in feed.childElements) {
      if (child.name.local == 'entry') entries.add(_entry(child, baseUrl));
      if (child.name.local == 'link') _feedLink(child, baseUrl, navigation, (String url) => nextUrl = url);
    }
    return OpdsFeed(
      title: _text(feed, 'title') ?? 'Catalog',
      entries: entries,
      navigation: navigation,
      nextUrl: nextUrl,
    );
  }

  static CatalogEntry _entry(XmlElement element, String baseUrl) {
    final List<CatalogLink> links = _links(element, baseUrl);
    final String? cover = _cover(links);
    final CatalogLink? download = _download(links);
    return CatalogEntry(
      id: _text(element, 'id') ?? _text(element, 'title') ?? '',
      title: _text(element, 'title') ?? 'Untitled',
      author: _author(element) ?? '',
      summary: _text(element, 'summary') ?? _text(element, 'content') ?? '',
      coverUrl: cover,
      downloadUrl: download?.href,
      entryUrl: _entryUrl(links, baseUrl),
      format: _format(download),
    );
  }

  static List<CatalogLink> _links(XmlElement element, String baseUrl) {
    final List<CatalogLink> links = <CatalogLink>[];
    for (final XmlElement link in element.findElements('link')) {
      final String? href = link.getAttribute('href');
      if (href == null || href.trim().isEmpty) continue;
      final String? resolved = _resolve(baseUrl, href.trim());
      if (resolved == null) continue;
      links.add(CatalogLink(
        rel: link.getAttribute('rel') ?? '',
        href: resolved,
        title: link.getAttribute('title') ?? '',
      ));
    }
    return links;
  }

  static void _feedLink(
    XmlElement link,
    String baseUrl,
    List<CatalogLink> navigation,
    void Function(String url) setNext,
  ) {
    final String? href = link.getAttribute('href');
    if (href == null) return;
    final String? resolved = _resolve(baseUrl, href.trim());
    if (resolved == null) return;
    final String rel = link.getAttribute('rel') ?? '';
    final String type = link.getAttribute('type') ?? '';
    if (rel == 'next') setNext(resolved);
    if (rel == 'subsection' || (type.contains('opds-catalog') && rel != 'self' && rel != 'next')) {
      navigation.add(CatalogLink(rel: rel, href: resolved, title: link.getAttribute('title') ?? 'Section'));
    }
  }

  static String? _cover(List<CatalogLink> links) {
    for (final CatalogLink link in links) {
      if (link.rel.contains('/image') || link.rel.contains('/thumbnail')) return link.href;
    }
    return null;
  }

  static CatalogLink? _download(List<CatalogLink> links) {
    for (final CatalogLink link in links) {
      if (link.href.toLowerCase().endsWith('.epub')) return link;
    }
    for (final CatalogLink link in links) {
      final String rel = link.rel;
      if (rel.contains('acquisition') || rel == 'enclosure') return link;
    }
    return null;
  }

  static String? _entryUrl(List<CatalogLink> links, String baseUrl) {
    for (final CatalogLink link in links) {
      if (link.rel == 'alternate') return link.href;
    }
    return baseUrl;
  }

  static BookFormat _format(CatalogLink? link) {
    if (link == null) return BookFormat.unknown;
    final String href = link.href.toLowerCase();
    final int query = href.indexOf('?');
    final String path = query < 0 ? href : href.substring(0, query);
    for (final BookFormat format in BookFormat.values) {
      for (final String ext in format.extensions) {
        if (path.endsWith('.$ext')) return format;
      }
    }
    return BookFormat.unknown;
  }

  static String? _author(XmlElement entry) {
    final Iterable<XmlElement> authors = entry.findElements('author');
    final List<String> names = <String>[];
    for (final XmlElement author in authors) {
      final String? name = _text(author, 'name');
      if (name != null && name.isNotEmpty) names.add(name);
    }
    return names.isEmpty ? null : names.join(', ');
  }

  static XmlElement? _first(XmlDocument document, String localName) {
    for (final XmlElement element in document.descendants.whereType<XmlElement>()) {
      if (element.name.local == localName) return element;
    }
    return null;
  }

  static String? _text(XmlElement parent, String localName) {
    for (final XmlElement child in parent.childElements) {
      if (child.name.local == localName) {
        final String value = child.innerText.trim();
        return value.isEmpty ? null : value;
      }
    }
    return null;
  }

  static String? _resolve(String baseUrl, String href) {
    try {
      return Uri.parse(baseUrl).resolve(href).toString();
    } catch (_) {
      return null;
    }
  }
}
