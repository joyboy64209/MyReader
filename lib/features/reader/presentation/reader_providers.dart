import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/reader/data/ebook_content_loader.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Loads ebook chapters in a background isolate.
final ebookContentLoaderProvider = Provider<EbookContentLoader>((ref) {
  return const EbookContentLoader();
});

/// Picks the reading mode for an item: its own override first, then the
/// category default, then the user's preferred default for comics.
ReadingMode resolveReadingMode(BookItem item, AppSettings settings) {
  if (item.readingMode != null) return item.readingMode!;
  if (item.category == BookCategory.manga) return ReadingMode.rightToLeft;
  if (item.category == BookCategory.comics) return settings.comicReadingMode;
  return ReadingMode.leftToRight;
}

/// Next mode when the reader's direction button is tapped.
ReadingMode nextReadingMode(ReadingMode current) {
  const List<ReadingMode> modes = ReadingMode.values;
  return modes[(modes.indexOf(current) + 1) % modes.length];
}
