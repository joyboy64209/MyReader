/// How the shelf orders and groups its items.
enum LibraryArrangement {
  title('Title', false, true),
  author('Author', false, true),
  series('Series', false, true),
  year('Year', false, true),
  authorYear('Author → Year', true, true),
  authorSeries('Author → Series', true, true),
  seriesYear('Series → Year', true, true),
  lastRead('Last read', false, false);

  const LibraryArrangement(this.label, this.isGrouped, this.defaultAscending);

  final String label;

  /// True when the shelf shows section headers for groups.
  final bool isGrouped;

  final bool defaultAscending;

  static LibraryArrangement fromName(String? name) {
    if (name == null) return LibraryArrangement.title;
    for (final LibraryArrangement value in values) {
      if (value.name == name) return value;
    }
    return LibraryArrangement.title;
  }
}
