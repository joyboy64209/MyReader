import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/widgets/category_icons.dart';

/// Dropdown menu with All, Books, Manga, Comics, Documents and Other.
class CategoryFilterMenu extends ConsumerWidget {
  const CategoryFilterMenu({required this.counts, super.key});

  final List<int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BookCategory? selected = ref.watch(libraryFilterProvider).category;
    final ThemeData theme = Theme.of(context);
    final bool active = selected != null;
    final Color background = active ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest;
    final Color foreground = active ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurfaceVariant;
    return PopupMenuButton<_CategoryChoice>(
      key: const Key('category_filter_menu'),
      tooltip: 'Filter by category',
      onSelected: (choice) => ref.read(libraryFilterProvider.notifier).setCategory(choice.category),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_CategoryChoice>>[
        _item(context, null, 'All', counts.fold<int>(0, (int sum, int value) => sum + value), selected),
        for (final BookCategory category in BookCategory.values)
          _item(context, category, category.label, counts[category.index], selected),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.filter_list_rounded, size: 18, color: foreground),
            const SizedBox(width: 4),
            Text(selected?.label ?? 'All', style: theme.textTheme.labelLarge?.copyWith(color: foreground)),
            Icon(Icons.arrow_drop_down_rounded, color: foreground),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_CategoryChoice> _item(
    BuildContext context,
    BookCategory? category,
    String label,
    int count,
    BookCategory? selected,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return PopupMenuItem<_CategoryChoice>(
      value: _CategoryChoice(category),
      child: Row(
        children: [
          Icon(
            category == null ? Icons.apps_rounded : iconForCategory(category),
            size: 18,
            color: selected == category ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: selected == category ? FontWeight.w700 : FontWeight.w400),
            ),
          ),
          const SizedBox(width: 8),
          Text('$count', style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _CategoryChoice {
  const _CategoryChoice(this.category);

  final BookCategory? category;

  @override
  bool operator ==(Object other) => other is _CategoryChoice && other.category == category;

  @override
  int get hashCode => category.hashCode;
}
