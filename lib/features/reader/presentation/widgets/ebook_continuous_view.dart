import 'package:flutter/material.dart';

import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_chapter_view.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_text_actions.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Continuous scroll of every chapter in the book.
class EbookContinuousView extends StatefulWidget {
  const EbookContinuousView({
    required this.chapters,
    required this.initialChapter,
    required this.initialScroll,
    required this.settings,
    required this.onPosition,
    required this.onTap,
    required this.onTextAction,
    super.key,
  });

  final List<BookChapter> chapters;
  final int initialChapter;
  final double initialScroll;
  final AppSettings settings;
  final void Function(int chapter, double scroll) onPosition;
  final VoidCallback onTap;
  final EbookTextHandler onTextAction;

  @override
  State<EbookContinuousView> createState() => EbookContinuousViewState();
}

class EbookContinuousViewState extends State<EbookContinuousView> {
  final List<GlobalKey> _keys = <GlobalKey>[];
  final ScrollController _controller = ScrollController();
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < widget.chapters.length; i++) {
      _keys.add(GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _restore() {
    jumpToPosition(widget.initialChapter, widget.initialScroll);
    _restored = true;
  }

  /// Jumps to an approximate place for [chapter] and [fraction] inside it.
  void jumpToPosition(int chapter, double fraction) {
    if (!_controller.hasClients) return;
    final int count = widget.chapters.length;
    if (count <= 0) return;
    final double overall = ((chapter.clamp(0, count - 1)) + fraction.clamp(0.0, 1.0)) / count;
    final double max = _controller.position.maxScrollExtent;
    _controller.jumpTo((max * overall).clamp(0.0, max));
  }

  bool _onScroll(ScrollNotification notification) {
    if (!_restored || !mounted) return false;
    if (notification is! ScrollUpdateNotification && notification is! ScrollEndNotification) return false;
    final double viewportTop = MediaQuery.sizeOf(context).height * 0.3;
    int? found;
    double foundFraction = 0;
    for (var i = 0; i < _keys.length; i++) {
      final RenderObject? box = _keys[i].currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final double top = box.localToGlobal(Offset.zero).dy;
      if (top <= viewportTop && top + box.size.height > viewportTop) {
        found = i;
        final double height = box.size.height <= 0 ? 1 : box.size.height;
        foundFraction = ((viewportTop - top) / height).clamp(0.0, 1.0);
        break;
      }
    }
    if (found == null) return false;
    widget.onPosition(found, foundFraction);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onTap,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ListView.builder(
          controller: _controller,
          padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 72, 22, 110),
          itemCount: widget.chapters.length,
          itemBuilder: (BuildContext context, int index) {
            return Padding(
              key: _keys[index],
              padding: const EdgeInsets.only(bottom: 28),
              child: EbookChapterContent(
                chapter: widget.chapters[index],
                chapterIndex: index,
                settings: widget.settings,
                onTextAction: widget.onTextAction,
              ),
            );
          },
        ),
      ),
    );
  }
}
