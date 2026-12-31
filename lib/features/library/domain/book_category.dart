/// Shelf categories shown in the library filter menu.
enum BookCategory {
  books('Books'),
  manga('Manga'),
  comics('Comics'),
  documents('Documents'),
  other('Other');

  const BookCategory(this.label);

  final String label;

  static BookCategory? fromName(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final BookCategory category in values) {
      if (category.name == name) return category;
    }
    return null;
  }
}
