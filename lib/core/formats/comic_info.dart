import 'package:xml/xml.dart';

/// Metadata from a comic archive's ComicInfo.xml (ComicRack format).
class ComicInfo {
  const ComicInfo({
    this.series,
    this.title,
    this.number,
    this.volume,
    this.writer,
    this.artist,
    this.publisher,
    this.year,
    this.summary,
    this.genres = const <String>[],
    this.manga,
  });

  final String? series;
  final String? title;
  final String? number;
  final String? volume;
  final String? writer;
  final String? artist;
  final String? publisher;
  final int? year;
  final String? summary;
  final List<String> genres;
  final String? manga;

  bool get isEmpty {
    return series == null &&
        title == null &&
        number == null &&
        volume == null &&
        writer == null &&
        artist == null &&
        publisher == null &&
        year == null &&
        summary == null &&
        genres.isEmpty &&
        manga == null;
  }

  /// Parses ComicInfo.xml text. Returns null when it is malformed or empty.
  static ComicInfo? parse(String xmlText) {
    try {
      final XmlDocument document = XmlDocument.parse(xmlText);
      final Map<String, String> values = <String, String>{};
      for (final XmlElement element in document.rootElement.childElements) {
        final String text = element.innerText.trim();
        if (text.isNotEmpty) values[element.name.local.toLowerCase()] = text;
      }
      final ComicInfo info = ComicInfo(
        series: values['series'],
        title: values['title'],
        number: values['number'],
        volume: values['volume'],
        writer: values['writer'],
        artist: values['penciller'] ?? values['inker'] ?? values['artist'],
        publisher: values['publisher'],
        year: _year(values),
        summary: values['summary'],
        genres: _genres(values),
        manga: values['manga'],
      );
      return info.isEmpty ? null : info;
    } catch (_) {
      return null;
    }
  }

  static int? _year(Map<String, String> values) {
    final int? year = int.tryParse(values['year'] ?? '');
    return year != null && year > 0 ? year : null;
  }

  static List<String> _genres(Map<String, String> values) {
    final List<String> result = <String>[];
    for (final String key in const <String>['genre', 'tags']) {
      final List<String> parts = (values[key] ?? '').split(RegExp('[,;]'));
      for (final String part in parts) {
        final String value = part.trim();
        if (value.isNotEmpty && !result.any((String g) => g.toLowerCase() == value.toLowerCase())) {
          result.add(value);
        }
      }
    }
    return result;
  }
}
