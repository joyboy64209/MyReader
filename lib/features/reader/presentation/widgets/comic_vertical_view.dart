import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:myreader/features/reader/data/comic_book.dart';
import 'package:myreader/features/reader/presentation/widgets/comic_views.dart';

/// Continuous vertical scroll (webtoon style) over the archive pages.
class ComicVerticalView extends StatefulWidget {
  const ComicVerticalView({
    required this.book,
    required this.initialPage,
    required this.onPageChanged,
    required this.onToggleChrome,
    super.key,
  });

  final ComicBook book;
  final int initialPage;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onToggleChrome;

  @override
  State<ComicVerticalView> createState() => ComicVerticalViewState();
}

class ComicVerticalViewState extends State<ComicVerticalView> {
  final Map<int, GlobalKey> _keys = <int, GlobalKey>{};
  final ScrollController _controller = ScrollController();
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPage;
    WidgetsBinding.instance.addPostFrameCallback((_) => _restorePosition());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _restorePosition() {
    if (widget.initialPage > 0) jumpToPage(widget.initialPage);
  }

  /// Scrolls to an approximate position for [page] (variable page heights).
  void jumpToPage(int page) {
    if (!_controller.hasClients) return;
    final int last = widget.book.pageCount - 1;
    if (last <= 0) return;
    final double max = _controller.position.maxScrollExtent;
    final double target = max * (page.clamp(0, last) / last);
    _controller.jumpTo(target.clamp(0.0, max));
    _setCurrent(page.clamp(0, last));
  }

  void _setCurrent(int page) {
    if (page == _current) return;
    _current = page;
    widget.onPageChanged(page);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification || notification is ScrollEndNotification) {
      _detectCurrentPage();
    }
    return false;
  }

  void _detectCurrentPage() {
    if (!mounted) return;
    final double centerY = MediaQuery.sizeOf(context).height / 2;
    int? best;
    double bestDistance = double.infinity;
    for (final MapEntry<int, GlobalKey> entry in _keys.entries) {
      final RenderObject? box = entry.value.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final double pageCenterY = box.localToGlobal(Offset.zero).dy + box.size.height / 2;
      final double distance = (pageCenterY - centerY).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = entry.key;
      }
    }
    if (best != null) _setCurrent(best);
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ListView.builder(
        controller: _controller,
        physics: const ClampingScrollPhysics(),
        scrollCacheExtent: const ScrollCacheExtent.pixels(1200),
        itemCount: widget.book.pageCount,
        itemBuilder: (BuildContext context, int index) {
          final GlobalKey key = _keys.putIfAbsent(index, () => GlobalKey());
          return GestureDetector(
            key: key,
            behavior: HitTestBehavior.opaque,
            onTap: widget.onToggleChrome,
            child: Padding(
              padding: EdgeInsets.only(bottom: index == widget.book.pageCount - 1 ? 0 : 4),
              child: ComicPageImage(book: widget.book, index: index, fit: BoxFit.fitWidth),
            ),
          );
        },
      ),
    );
  }
}
