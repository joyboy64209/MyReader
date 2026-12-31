import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_category.dart';

/// Icon shown for a shelf category.
IconData iconForCategory(BookCategory category) {
  return switch (category) {
    BookCategory.books => Icons.menu_book_rounded,
    BookCategory.manga => Icons.auto_stories_rounded,
    BookCategory.comics => Icons.collections_bookmark_rounded,
    BookCategory.documents => Icons.description_rounded,
    BookCategory.other => Icons.book_rounded,
  };
}
