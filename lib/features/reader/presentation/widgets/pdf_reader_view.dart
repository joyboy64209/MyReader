import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfx/pdfx.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';

/// Reads PDF files with pdfx and saves the current page.
class PdfReaderView extends ConsumerStatefulWidget {
  const PdfReaderView({required this.item, required this.onProgress, this.onBack, super.key});

  final BookItem item;
  final ValueChanged<ReadingProgress> onProgress;
  final VoidCallback? onBack;

  @override
  ConsumerState<PdfReaderView> createState() => _PdfReaderViewState();
}

class _PdfReaderViewState extends ConsumerState<PdfReaderView> {
  PdfControllerPinch? _controller;
  String? _error;
  int _page = 0;
  int _total = 0;
  int _savedPage = -1;

  @override
  void initState() {
    super.initState();
    _page = widget.item.progress.page < 0 ? 0 : widget.item.progress.page;
    _total = widget.item.pageCount ?? widget.item.progress.total;
    _controller = _createController();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  PdfControllerPinch _createController() {
    return PdfControllerPinch(
      document: PdfDocument.openFile(widget.item.filePath),
      initialPage: _page + 1,
    );
  }

  void _retry() {
    setState(() {
      _controller?.dispose();
      _controller = _createController();
      _error = null;
    });
  }

  void _onDocumentLoaded(PdfDocument document) {
    if (!mounted) return;
    setState(() => _total = document.pagesCount);
  }

  void _onDocumentError(Object error) {
    if (!mounted) return;
    setState(() {
      _error = 'This PDF could not be opened. It may be damaged or password protected.';
    });
  }

  void _onPageChanged(int pageNumber) {
    final int page = pageNumber - 1;
    if (page < 0 || page == _savedPage) return;
    _savedPage = page;
    if (mounted) setState(() => _page = page);
    final int total = _total > 0 ? _total : page + 1;
    widget.onProgress(
      ReadingProgress(
        page: page,
        total: total,
        lastReadAt: DateTime.now(),
        finished: total > 0 && page >= total - 1,
      ),
    );
  }

  void _back() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final PdfControllerPinch? controller = _controller;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: _back),
        title: Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_total > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('${(_page + 1).clamp(1, _total)} / $_total')),
            ),
        ],
      ),
      body: _body(controller),
    );
  }

  Widget _body(PdfControllerPinch? controller) {
    if (_error != null) {
      return ErrorStateView(
        title: 'This PDF could not be opened',
        message: _error!,
        onRetry: _retry,
      );
    }
    if (controller == null) return const LoadingStateView(message: 'Opening PDF…');
    return PdfViewPinch(
      controller: controller,
      scrollDirection: Axis.vertical,
      backgroundDecoration: const BoxDecoration(color: Colors.black),
      onDocumentLoaded: _onDocumentLoaded,
      onPageChanged: _onPageChanged,
      onDocumentError: _onDocumentError,
    );
  }
}
