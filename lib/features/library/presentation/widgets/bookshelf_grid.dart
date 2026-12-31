import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/widgets/book_card.dart';

/// Responsive shelf grid as a sliver: 3 columns on phones, more on tablets.
class BookshelfGrid extends StatelessWidget {
  const BookshelfGrid({required this.items, required this.onOpen, required this.onLongPress, super.key});

  final List<BookItem> items;
  final ValueChanged<BookItem> onOpen;
  final ValueChanged<BookItem> onLongPress;

  static const double _horizontalPadding = 12;
  static const double _textBlockHeight = 92;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final int columns = _columnsFor(width);
    final double tileWidth = (width - _horizontalPadding * 2) / columns;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisExtent: tileWidth * 1.5 + _textBlockHeight,
          crossAxisSpacing: 0,
          mainAxisSpacing: 4,
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            final BookItem item = items[index];
            return BookCard(
              key: ValueKey<String>('book_${item.id}'),
              item: item,
              onTap: () => onOpen(item),
              onLongPress: () => onLongPress(item),
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }

  int _columnsFor(double width) {
    if (width >= 900) return math.min(8, width ~/ 150);
    if (width >= 600) return 5;
    if (width >= 480) return 4;
    return 3;
  }
}
