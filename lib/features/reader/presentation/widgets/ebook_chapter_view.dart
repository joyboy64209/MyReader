import 'package:flutter/material.dart';

import 'package:myreader/core/formats/book_chapter.dart';

/// One chapter rendered as a scrollable column of text blocks.
class EbookChapterView extends StatelessWidget {
  const EbookChapterView({
    required this.chapter,
    required this.controller,
    required this.onScroll,
    required this.onTap,
    super.key,
  });

  final BookChapter chapter;
  final ScrollController controller;
  final ValueChanged<double> onScroll;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification is ScrollUpdateNotification) onScroll(_fraction());
          return false;
        },
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(22, 84, 22, 110),
          children: [
            Text(chapter.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            for (final TextBlock block in chapter.blocks) _BlockView(block: block),
          ],
        ),
      ),
    );
  }

  double _fraction() {
    if (!controller.hasClients) return 0;
    final ScrollPosition position = controller.position;
    final double max = position.maxScrollExtent;
    if (max <= 0) return 1;
    return (position.pixels / max).clamp(0.0, 1.0);
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({required this.block});

  final TextBlock block;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool heading = block.type == TextBlockType.heading;
    if (heading) {
      return Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(block.text, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        block.text,
        style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
      ),
    );
  }
}
