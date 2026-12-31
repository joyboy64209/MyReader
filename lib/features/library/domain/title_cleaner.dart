/// Turns file names like "Solo_Leveling_Vol_3_(2019)_(Digital).cbz" into
/// readable title, year and volume values.
class TitleCleaner {
  const TitleCleaner._();

  static final RegExp _bracketed = RegExp(r'\([^)]*\)|\[[^\]]*\]|\{[^}]*\}');
  static final RegExp _year = RegExp(r'[(\[]\s*((?:19|20)\d{2})\s*[)\]]');
  static final RegExp _volume = RegExp(
    r'\b(?:volume|vol\.?|book|v|#)\s*[-_.]?\s*(\d+)(?:\.\d+)?\b.*$',
    caseSensitive: false,
  );
  static final RegExp _chapter = RegExp(
    r'\b(?:chapter|ch\.?|c)\s*[-_.]?\s*\d+.*$',
    caseSensitive: false,
  );
  static final RegExp _spaces = RegExp(r'\s+');

  static String stripExtension(String fileName) {
    final int dot = fileName.lastIndexOf('.');
    return dot <= 0 ? fileName : fileName.substring(0, dot);
  }

  static String cleanTitle(String fileName) {
    final String base = stripExtension(fileName).trim();
    var title = base.replaceAll('_', ' ');
    if (!title.contains(' ')) title = title.replaceAll('.', ' ');
    title = title.replaceAll(_bracketed, ' ');
    title = title.replaceAll(_volume, ' ').replaceAll(_chapter, ' ');
    title = _trimEdges(title.replaceAll(_spaces, ' ').trim());
    return title.isEmpty ? base : title;
  }

  static int? yearFrom(String fileName) {
    final RegExpMatch? match = _year.firstMatch(fileName);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static String? volumeFrom(String fileName) {
    final String normalized = stripExtension(fileName).replaceAll('_', ' ');
    final RegExpMatch? match = _volume.firstMatch(normalized);
    return match?.group(1);
  }

  static String _trimEdges(String text) {
    return text.replaceFirst(RegExp(r'^[\s\-–—:,]+'), '').replaceFirst(
      RegExp(r'[\s\-–—:,]+$'),
      '',
    );
  }
}
