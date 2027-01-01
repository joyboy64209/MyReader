/// File formats the library knows about.
enum BookFormat {
  epub('EPUB', ['epub']),
  txt('TXT', ['txt']),
  fb2('FB2', ['fb2']),
  mobi('MOBI', ['mobi', 'prc']),
  azw3('AZW3', ['azw3', 'azw']),
  pdf('PDF', ['pdf']),
  djvu('DJVU', ['djvu', 'djv']),
  cbz('CBZ', ['cbz']),
  cbr('CBR', ['cbr']),
  zip('ZIP', ['zip']),
  sevenZ('7Z', ['7z', 'cb7']),
  unknown('File', []);

  const BookFormat(this.label, this.extensions);

  final String label;
  final List<String> extensions;

  bool get isEbook => this == epub || this == txt || this == fb2 || this == mobi || this == azw3;

  bool get isComicArchive => this == cbz || this == cbr || this == zip || this == sevenZ;

  bool get isPdf => this == pdf;

  /// True when the reader can display this format.
  bool get isReadable => isEbook || isComicArchive || isPdf;

  static List<String> get supportedExtensions => [
    for (final BookFormat format in values) ...format.extensions,
  ];

  static BookFormat fromFileName(String fileName) {
    final String lower = fileName.trim().toLowerCase();
    final int dot = lower.lastIndexOf('.');
    if (dot < 0) return BookFormat.unknown;
    final String ext = lower.substring(dot + 1);
    for (final BookFormat format in values) {
      if (format.extensions.contains(ext)) return format;
    }
    return BookFormat.unknown;
  }
}
