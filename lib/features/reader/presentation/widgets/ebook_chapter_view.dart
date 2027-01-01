import 'package:flutter/material.dart';

import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_text_actions.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// One chapter rendered as a scrollable column of text blocks.
class EbookChapterView extends StatelessWidget {
  const EbookChapterView({
    required this.chapter,
    required this.chapterIndex,
    required this.controller,
    required this.settings,
    required this.onScroll,
    required this.onTap,
    required this.onTextAction,
    super.key,
  });

  final BookChapter chapter;
  final int chapterIndex;
  final ScrollController controller;
  final AppSettings settings;
  final ValueChanged<double> onScroll;
  final VoidCallback onTap;
  final EbookTextHandler onTextAction;

  @override
  Widget build(BuildContext context) {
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
          padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 72, 22, 110),
          children: [
            EbookChapterContent(
              chapter: chapter,
              chapterIndex: chapterIndex,
              settings: settings,
              onTextAction: onTextAction,
            ),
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

/// Chapter title and blocks without a scroll view, for paged and continuous modes.
class EbookChapterContent extends StatelessWidget {
  const EbookChapterContent({
    required this.chapter,
    required this.chapterIndex,
    required this.settings,
    required this.onTextAction,
    this.topPadding = 0,
    super.key,
  });

  final BookChapter chapter;
  final int chapterIndex;
  final AppSettings settings;
  final EbookTextHandler onTextAction;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (topPadding > 0) SizedBox(height: topPadding),
        SelectableText(
          chapter.title,
          style: readerTextStyle(settings, weight: FontWeight.w700).copyWith(fontSize: settings.fontSize + 8),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < chapter.blocks.length; i++)
          _BlockView(
            block: chapter.blocks[i],
            blockIndex: i,
            chapterIndex: chapterIndex,
            settings: settings,
            onTextAction: onTextAction,
          ),
      ],
    );
  }
}

class _BlockView extends StatelessWidget {
  const _BlockView({
    required this.block,
    required this.blockIndex,
    required this.chapterIndex,
    required this.settings,
    required this.onTextAction,
  });

  final TextBlock block;
  final int blockIndex;
  final int chapterIndex;
  final AppSettings settings;
  final EbookTextHandler onTextAction;

  @override
  Widget build(BuildContext context) {
    final bool heading = block.type == TextBlockType.heading;
    final TextStyle style = readerTextStyle(
      settings,
      weight: heading ? FontWeight.w600 : FontWeight.w400,
    ).copyWith(fontSize: heading ? settings.fontSize + 3 : settings.fontSize);
    return Padding(
      padding: EdgeInsets.only(top: heading ? 16 : 0, bottom: heading ? 8 : 14),
      child: SelectableText(
        block.text,
        style: style,
        contextMenuBuilder: (BuildContext context, EditableTextState state) {
          return buildEbookSelectionMenu(context, state, blockIndex, onTextAction);
        },
      ),
    );
  }
}
