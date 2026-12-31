import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/widgets/book_cover.dart';

/// Horizontal row of books that are part-way through.
class ContinueReadingSection extends StatelessWidget {
  const ContinueReadingSection({required this.items, required this.onOpen, super.key});

  final List<BookItem> items;
  final ValueChanged<BookItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(),
        SizedBox(
          height: 202,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (BuildContext context, int index) => const SizedBox(width: 10),
            itemBuilder: (BuildContext context, int index) {
              final BookItem item = items[index];
              return _ContinueCard(item: item, onTap: () => onOpen(item));
            },
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Icon(Icons.play_circle_outline_rounded, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text('Continue reading', style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.item, required this.onTap});

  final BookItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: 104,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(item: item, showFormatBadge: false),
            const SizedBox(height: 6),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              '${item.progress.percentLabel} · ${item.format.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
