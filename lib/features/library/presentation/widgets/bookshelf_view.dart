import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_group.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/widgets/bookshelf_grid.dart';
import 'package:myreader/features/library/presentation/widgets/continue_reading_section.dart';

/// The scrollable shelf: continue reading, then each group with its grid.
class BookshelfView extends StatelessWidget {
  const BookshelfView({required this.view, required this.onOpen, required this.onLongPress, super.key});

  final LibraryViewData view;
  final ValueChanged<BookItem> onOpen;
  final ValueChanged<BookItem> onLongPress;

  @override
  Widget build(BuildContext context) {
    final List<Widget> slivers = <Widget>[
      SliverToBoxAdapter(
        child: _ShelfSummary(total: view.totalCount, finished: view.finishedCount),
      ),
      if (view.continueReading.isNotEmpty)
        SliverToBoxAdapter(
          child: ContinueReadingSection(items: view.continueReading, onOpen: onOpen),
        ),
      for (final LibraryGroup group in view.groups) ..._groupSlivers(group),
      const SliverToBoxAdapter(child: SizedBox(height: 96)),
    ];
    return CustomScrollView(slivers: slivers);
  }

  List<Widget> _groupSlivers(LibraryGroup group) {
    if (group.items.isEmpty) return const <Widget>[];
    return <Widget>[
      if (group.hasHeader)
        SliverToBoxAdapter(
          child: _GroupHeader(title: group.title, count: group.items.length),
        ),
      BookshelfGrid(items: group.items, onOpen: onOpen, onLongPress: onLongPress),
    ];
  }
}

/// Row above the shelf that counts finished books.
class _ShelfSummary extends StatelessWidget {
  const _ShelfSummary({required this.total, required this.finished});

  final int total;
  final int finished;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            '$finished of $total finished',
            key: const Key('finished_count'),
            style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            count == 1 ? '1 book' : '$count books',
            style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
