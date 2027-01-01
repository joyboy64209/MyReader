import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/reader/data/comic_book.dart';
import 'package:myreader/features/reader/presentation/reader_providers.dart';
import 'package:myreader/features/reader/presentation/widgets/comic_paged_view.dart';
import 'package:myreader/features/reader/presentation/widgets/comic_vertical_view.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_chrome.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_error_view.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Reads CBZ, CBR, ZIP and 7Z archives in RTL, LTR or vertical mode.
class ComicReaderView extends ConsumerStatefulWidget {
  const ComicReaderView({required this.item, required this.onProgress, this.onBack, super.key});

  final BookItem item;
  final ValueChanged<ReadingProgress> onProgress;
  final VoidCallback? onBack;

  @override
  ConsumerState<ComicReaderView> createState() => _ComicReaderViewState();
}

class _ComicReaderViewState extends ConsumerState<ComicReaderView> {
  final GlobalKey<ComicVerticalViewState> _verticalKey = GlobalKey<ComicVerticalViewState>();
  ComicBook? _book;
  PageController? _pageController;
  String? _error;
  bool _loading = true;
  bool _chrome = true;
  late ReadingMode _mode;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    final int saved = widget.item.progress.page;
    _page = saved < 0 ? 0 : saved;
    _mode = resolveReadingMode(widget.item, ref.read(settingsProvider));
    _replacePagedController(_page);
    _open();
  }

  @override
  void dispose() {
    _book?.close();
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ComicBook book = await ComicBook.open(widget.item.filePath);
      if (!mounted) {
        await book.close();
        return;
      }
      final int last = book.pageCount - 1;
      final int page = last < 0 ? 0 : _page.clamp(0, last);
      setState(() {
        _book = book;
        _loading = false;
        _page = page;
      });
      if (page != _pageController?.initialPage) _replacePagedController(page);
      _report(page);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is AppException ? error.message : 'This archive could not be opened.';
      });
    }
  }

  void _replacePagedController(int page) {
    if (_mode == ReadingMode.vertical) return;
    final PageController? old = _pageController;
    _pageController = PageController(initialPage: page);
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _report(int page) {
    final ComicBook? book = _book;
    if (book == null) return;
    final int total = book.pageCount;
    widget.onProgress(
      ReadingProgress(
        page: page,
        total: total,
        lastReadAt: DateTime.now(),
        finished: total > 0 && page >= total - 1,
      ),
    );
  }

  void _setPage(int page) {
    if (page != _page) setState(() => _page = page);
    _report(page);
  }

  void _goToPage(int page) {
    final ComicBook? book = _book;
    if (book == null) return;
    final int target = page.clamp(0, book.pageCount - 1);
    if (_mode == ReadingMode.vertical) {
      _verticalKey.currentState?.jumpToPage(target);
    } else {
      final PageController? controller = _pageController;
      if (controller != null && controller.hasClients) controller.jumpToPage(target);
    }
    _setPage(target);
  }

  void _toggleChrome() => setState(() => _chrome = !_chrome);

  void _handlePagedTap(TapUpDetails details, double width) {
    final double x = details.localPosition.dx;
    if (x > width * 0.3 && x < width * 0.7) {
      _toggleChrome();
      return;
    }
    final bool forward = _mode == ReadingMode.rightToLeft ? x < width * 0.3 : x > width * 0.7;
    _goToPage(_page + (forward ? 1 : -1));
  }

  void _cycleMode() {
    final ReadingMode next = nextReadingMode(_mode);
    final PageController? old = _pageController;
    setState(() {
      _mode = next;
      _pageController = next == ReadingMode.vertical ? null : PageController(initialPage: _page);
    });
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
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
    final AppSettings settings = ref.watch(settingsProvider);
    if (_loading) return _loadingView();
    final ComicBook? book = _book;
    if (_error != null || book == null || book.pageCount == 0) {
      return ReaderErrorView(
        message: _error ?? 'This archive has no page images.',
        onRetry: _open,
        onBack: _back,
      );
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: _readerBody(context, settings, book),
    );
  }

  Widget _loadingView() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const Center(child: CircularProgressIndicator(color: Colors.white70)),
          SafeArea(
            child: IconButton(
              color: Colors.white,
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: _back,
            ),
          ),
        ],
      ),
    );
  }

  Widget _readerBody(BuildContext context, AppSettings settings, ComicBook book) {
    final int total = book.pageCount;
    return Stack(
      children: [
        Positioned.fill(child: _viewer(context, book)),
        Positioned(top: 0, left: 0, right: 0, child: _topBar(total)),
        Positioned(bottom: 0, left: 0, right: 0, child: _bottomBar(total)),
        if (!_chrome && settings.showPageCounter) FadedPageCounter(label: '${_page + 1} / $total'),
      ],
    );
  }

  Widget _topBar(int total) {
    return ChromeVisibility(
      visible: _chrome,
      child: ReaderTopBar(
        title: widget.item.title,
        subtitle: '${_page + 1} / $total · ${_mode.label}',
        mode: _mode,
        onBack: _back,
        onCycleMode: _cycleMode,
      ),
    );
  }

  Widget _bottomBar(int total) {
    return ChromeVisibility(
      visible: _chrome,
      child: ReaderBottomBar(
        value: _page.toDouble(),
        max: (total - 1).toDouble(),
        onChanged: (double value) => _goToPage(value.round()),
        onPrevious: () => _goToPage(_page - 1),
        onNext: () => _goToPage(_page + 1),
      ),
    );
  }

  Widget _viewer(BuildContext context, ComicBook book) {
    if (_mode == ReadingMode.vertical) {
      return ComicVerticalView(
        key: _verticalKey,
        book: book,
        initialPage: _page,
        onPageChanged: _setPage,
        onToggleChrome: _toggleChrome,
      );
    }
    return ComicPagedView(
      book: book,
      controller: _pageController!,
      reverse: _mode == ReadingMode.rightToLeft,
      onPageChanged: _setPage,
      onTapUp: (TapUpDetails details) => _handlePagedTap(details, MediaQuery.sizeOf(context).width),
    );
  }
}
