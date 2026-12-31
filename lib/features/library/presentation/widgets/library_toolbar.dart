import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/widgets/category_filter_menu.dart';
import 'package:myreader/features/library/presentation/widgets/library_search_field.dart';
import 'package:myreader/features/library/presentation/widgets/sort_sheet.dart';

/// Search field, category filter menu and sort button above the shelf.
class LibraryToolbar extends ConsumerWidget {
  const LibraryToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<int> counts = ref.watch(libraryViewProvider)?.counts ??
        List<int>.filled(BookCategory.values.length, 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
      child: Row(
        children: [
          const Expanded(child: LibrarySearchField()),
          const SizedBox(width: 8),
          CategoryFilterMenu(counts: counts),
          const SizedBox(width: 2),
          IconButton.filledTonal(
            key: const Key('sort_button'),
            tooltip: 'Sort and group',
            icon: const Icon(Icons.sort_rounded),
            onPressed: () => showSortSheet(context),
          ),
        ],
      ),
    );
  }
}
