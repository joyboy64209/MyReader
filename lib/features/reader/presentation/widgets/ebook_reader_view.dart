import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/reader/presentation/reader_providers.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_chapter_view.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_chrome.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_error_view.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Standard ebook reader: one scrollable chapter per page, with saved
/// chapter and scroll position.
class EbookReaderView extends ConsumerStatefulWidget {
  const EbookReaderView({required this.item, required this.onProgress, super.key});

  final BookItem item;
  final ValueChanged<ReadingProgress> onProgress;

  @override
  ConsumerState<EbookReaderView> createState() => _EbookReaderViewState();
}

class _EbookReaderViewState extends ConsumerState<EbookReaderView> {
  final Map<int, ScrollController> _scrollers = <int, ScrollController>{};
  List<BookChapter>? _chapters;
  PageController? _pageController;
  String? _error;
  bool _loading = true;
  bool _chrome = true;
  int _chapter = 0;
  double _scroll = 0;
  DateTime _lastReport = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _chapter = widget.item.progress.page < 0 ? 0 : widget.item.progress.page;
    _scroll = widget.item.progress.scroll;
    _load();
  }

  @override
  void dispose() {
    for (final ScrollController controller in _scrollers.values) {
      controller.dispose();
    }
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<BookChapter> chapters = await ref.read(ebookContentLoaderProvider).load(widget.item);
      if (!mounted) return;
      final int last = chapters.length - 1;
      setState(() {
        _chapters = chapters;
        _loading = false;
        _chapter = last < 0 ? 0 : _chapter.clamp(0, last);
        _pageController?.dispose();
        _pageController = PageController(initialPage: _chapter);
      });
      _report();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is AppException ? error.message : 'This book could not be opened.';
      });
    }
  }

  void _report({bool? finished}) {
    final int total = _chapters?.length ?? 0;
    if (total == 0) return;
    final double scroll = _scroll.clamp(0.0, 1.0);
    final bool done = finished ?? (_chapter >= total - 1 && scroll >= 0.98);
    widget.onProgress(
      ReadingProgress(
        page: _chapter,
        total: total,
        scroll: scroll,
        lastReadAt: DateTime.now(),
        finished: done,
      ),
    );
  }

  void _reportThrottled() {
    final DateTime now = DateTime.now();
    if (now.difference(_lastReport) < const Duration(milliseconds: 500)) return;
    _lastReport = now;
    _report();
  }

  void _onScroll(int index, ScrollController controller) {
    if (index != _chapter || !controller.hasClients) return;
    final double max = controller.position.maxScrollExtent;
    _scroll = max <= 0 ? 1 : (controller.offset / max).clamp(0.0, 1.0);
    _reportThrottled();
  }

  void _onChapterChanged(int index) {
    final ScrollController? controller = _scrollers[index];
    double scroll = 0;
    if (controller != null && controller.hasClients && controller.position.maxScrollExtent > 0) {
      scroll = (controller.offset / controller.position.maxScrollExtent).clamp(0.0, 1.0);
    }
    setState(() {
      _chapter = index;
      _scroll = scroll;
    });
    _report();
  }

  void _goToChapter(int chapter) {
    final int total = _chapters?.length ?? 0;
    if (total == 0) return;
    final int target = chapter.clamp(0, total - 1);
    final PageController? controller = _pageController;
    if (controller != null && controller.hasClients) controller.jumpToPage(target);
    setState(() {
      _chapter = target;
      _scroll = 0;
    });
    _report();
  }

  void _toggleChrome() => setState(() => _chrome = !_chrome);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  ScrollController _controllerFor(int index) {
    return _scrollers.putIfAbsent(index, ScrollController.new);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    if (_loading) return _loadingView();
    final List<BookChapter>? chapters = _chapters;
    if (_error != null || chapters == null || chapters.isEmpty) {
      return ReaderErrorView(
        message: _error ?? 'This book has no readable text.',
        onRetry: _load,
        onBack: _back,
      );
    }
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _pages(chapters)),
          Positioned(top: 0, left: 0, right: 0, child: _topBar(chapters.length)),
          Positioned(bottom: 0, left: 0, right: 0, child: _bottomBar(chapters.length)),
          if (!_chrome && settings.showPageCounter) FadedPageCounter(label: _counterLabel(chapters.length)),
        ],
      ),
    );
  }

  Widget _loadingView() {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: _back),
        title: Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Opening book…'),
          ],
        ),
      ),
    );
  }

  Widget _pages(List<BookChapter> chapters) {
    return PageView.builder(
      controller: _pageController,
      itemCount: chapters.length,
      onPageChanged: _onChapterChanged,
      itemBuilder: (BuildContext context, int index) {
        return EbookChapterView(
          key: ValueKey<String>('chapter_$index'),
          chapter: chapters[index],
          controller: _controllerFor(index),
          onScroll: (double fraction) => _onScroll(index, _controllerFor(index)),
          onTap: _toggleChrome,
        );
      },
    );
  }

  Widget _topBar(int total) {
    return ChromeVisibility(
      visible: _chrome,
      child: ReaderTopBar(
        title: widget.item.title,
        subtitle: 'Chapter ${_chapter + 1} of $total · ${_percentLabel(total)}',
        onBack: _back,
      ),
    );
  }

  Widget _bottomBar(int total) {
    return ChromeVisibility(
      visible: _chrome,
      child: ReaderBottomBar(
        value: _chapter.toDouble(),
        max: (total - 1).toDouble(),
        onChanged: (double value) => _goToChapter(value.round()),
        onPrevious: () => _goToChapter(_chapter - 1),
        onNext: () => _goToChapter(_chapter + 1),
        previousTooltip: 'Previous chapter',
        nextTooltip: 'Next chapter',
      ),
    );
  }

  String _counterLabel(int total) => 'Chapter ${_chapter + 1} / $total · ${_percentLabel(total)}';

  String _percentLabel(int total) {
    final double value = ((_chapter + _scroll) / total).clamp(0.0, 1.0);
    return '${(value * 100).round()}%';
  }
}
