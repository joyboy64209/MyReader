/// Small text helpers shared by the format readers.
abstract final class TextUtils {
  static final RegExp _tags = RegExp(r'<[^>]*>');
  static final RegExp _spaces = RegExp(r'[ \t\f\r]+');
  static final RegExp _blankLines = RegExp(r'\n\s*\n+');

  /// Plain text from a small HTML fragment (descriptions, ComicInfo summaries).
  static String stripHtml(String input) {
    final String withoutTags = input
        .replaceAll(RegExp(r'<(script|style)[^>]*>.*?</\1>', dotAll: true, caseSensitive: false), ' ')
        .replaceAll(_tags, ' ');
    return decodeEntities(withoutTags).replaceAll(_spaces, ' ').trim();
  }

  /// Basic XML/HTML entity decoding for text that was stripped of its tags.
  static String decodeEntities(String input) {
    var text = input
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'");
    text = text.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (Match m) {
      final int? code = int.tryParse(m.group(1)!, radix: 16);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
    return text.replaceAllMapped(RegExp(r'&#(\d+);'), (Match m) {
      final int? code = int.tryParse(m.group(1)!);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
  }

  /// Collapses repeated whitespace and trims.
  static String collapse(String input) {
    return decodeEntities(input).replaceAll(_spaces, ' ').replaceAll(_blankLines, '\n').trim();
  }

  /// Splits tag-stripped HTML into non-empty paragraph strings.
  static List<String> paragraphsFromHtml(String html) {
    final String marked = html
        .replaceAll(RegExp(r'<\s*(br|/p|/div|/h[1-6]|/li|/tr)[^>]*>', caseSensitive: false), '\n');
    return marked
        .split('\n')
        .map((String line) => stripHtml(line))
        .where((String line) => line.isNotEmpty)
        .toList();
  }
}
