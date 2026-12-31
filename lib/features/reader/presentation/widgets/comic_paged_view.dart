import 'package:flutter/material.dart';

import 'package:myreader/features/reader/data/comic_book.dart';
import 'package:myreader/features/reader/presentation/widgets/comic_views.dart';

/// Horizontal pager used for left-to-right and right-to-left reading.
class ComicPagedView extends StatelessWidget {
  const ComicPagedView({
    required this.book,
    required this.controller,
    required this.reverse,
    required this.onPageChanged,
    required this.onTapUp,
    super.key,
  });

  final ComicBook book;
  final PageController controller;

  /// True for right-to-left (manga) reading.
  final bool reverse;
  final ValueChanged<int> onPageChanged;
  final void Function(TapUpDetails details) onTapUp;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: onTapUp,
      child: PageView.builder(
        controller: controller,
        reverse: reverse,
        itemCount: book.pageCount,
        onPageChanged: onPageChanged,
        itemBuilder: (BuildContext context, int index) {
          return ZoomablePage(
            key: ValueKey<String>('comic_page_$index'),
            child: SizedBox.expand(
              child: ComicPageImage(book: book, index: index, fit: BoxFit.contain),
            ),
          );
        },
      ),
    );
  }
}

/// A page that zooms to 2.5x on double tap and pans while zoomed.
/// Zoom stays off at fit size so page swipes keep working.
class ZoomablePage extends StatefulWidget {
  const ZoomablePage({required this.child, super.key});

  final Widget child;

  @override
  State<ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<ZoomablePage> {
  final TransformationController _controller = TransformationController();
  Offset _tapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_zoomed) {
      _controller.value = Matrix4.identity();
      setState(() => _zoomed = false);
      return;
    }
    const double scale = 2.5;
    final Matrix4 matrix = Matrix4.identity();
    matrix.setEntry(0, 0, scale);
    matrix.setEntry(1, 1, scale);
    matrix.setEntry(0, 3, -_tapPosition.dx * (scale - 1));
    matrix.setEntry(1, 3, -_tapPosition.dy * (scale - 1));
    _controller.value = matrix;
    setState(() => _zoomed = true);
  }

  void _syncZoom() {
    final bool zoomed = _controller.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (TapDownDetails details) => _tapPosition = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: 5,
        panEnabled: _zoomed,
        scaleEnabled: _zoomed,
        onInteractionEnd: (ScaleEndDetails details) => _syncZoom(),
        child: Center(child: widget.child),
      ),
    );
  }
}
