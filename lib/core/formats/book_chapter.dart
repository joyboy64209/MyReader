/// A block of text inside an ebook chapter.
enum TextBlockType { paragraph, heading }

class TextBlock {
  const TextBlock(this.text, {this.type = TextBlockType.paragraph});

  final String text;
  final TextBlockType type;
}

/// One chapter of an ebook, ready to display.
class BookChapter {
  const BookChapter({required this.title, required this.blocks});

  final String title;
  final List<TextBlock> blocks;

  bool get isEmpty => blocks.isEmpty;
}
