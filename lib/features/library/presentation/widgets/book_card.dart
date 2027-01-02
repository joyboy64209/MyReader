import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_cover.dart';

/// One standing book on a shelf row: cover, wooden plank, title and author.
class BookCard extends ConsumerWidget {
  const BookCard({required this.item, required this.onTap, required this.onLongPress, super.key});

  final BookItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String label = ref.watch(formatGroupByBookProvider(item.id)).formatLabel;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: BookCover(item: item, formatLabel: label),
          ),
          const SizedBox(height: 5),
          const ShelfPlank(),
          const SizedBox(height: 7),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: _CardCaption(item: item)),
        ],
      ),
    );
  }
}

class _CardCaption extends StatelessWidget {
  const _CardCaption({required this.item});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.15),
        ),
        const SizedBox(height: 2),
        Text(
          item.authorLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Wooden shelf board drawn under each row of books.
class ShelfPlank extends StatelessWidget {
  const ShelfPlank({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Color> colors = isDark
        ? const <Color>[Color(0xFF7A5636), Color(0xFF4A3220), Color(0xFF2C1D12)]
        : const <Color>[Color(0xFFD2A06A), Color(0xFFA9743F), Color(0xFF7C522B)];
    return Container(
      height: 7,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topCenter, end: Alignment.bottomCenter),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
