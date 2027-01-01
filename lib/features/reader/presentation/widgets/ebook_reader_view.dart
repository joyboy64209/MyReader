import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';
import 'package:myreader/features/notes/presentation/annotation_providers.dart';
import 'package:myreader/features/reader/data/deepl_service.dart';
import 'package:myreader/features/reader/data/tts_service.dart';
import 'package:myreader/features/reader/domain/book_search.dart';
import 'package:myreader/features/reader/presentation/reader_providers.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_chapter_view.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_continuous_view.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_search_sheet.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_text_actions.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_annotations_sheet.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_chrome.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_error_view.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_note_dialog.dart';
import 'package:myreader/features/reader/presentation/widgets/reader_settings_sheet.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Ebook reader with paged or continuous flow, search, notes and read-aloud.
class EbookReaderView extends ConsumerStatefulWidget {
  const EbookReaderView({required this.item, required this.onProgress, this.onBack, this.active = true, super.key});

  final BookItem item;
  final ValueChanged<ReadingProgress> onProgress;
  final VoidCallback? onBack;

  /// False when hidden in parallel reading; do not change progress then.
  final bool active;

  @override
  ConsumerState<EbookReaderView> createState() => _EbookReaderViewState();
}

class _EbookReaderViewState extends ConsumerState<EbookReaderView> {
  final Map<int, ScrollController> _scrollers = <int, ScrollController>{};
  final GlobalKey<EbookContinuousViewState> _continuousKey = GlobalKey<EbookContinuousViewState>();
  final TtsService _tts = const TtsService();
  final DeepLService _deepl = const DeepLService();
  List<BookChapter>? _chapters;
  PageController? _pageController;
  String? _error;
  bool _loading = true;
  bool _chrome = true;
  bool _speaking = false;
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
  void didUpdateWidget(covariant EbookReaderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _report();
  }

  @override
  void dispose() {
    unawaited(_tts.stop());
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
    if (total == 0 || !widget.active) return;
    final double scroll = _scroll.clamp(0.0, 1.0);
    final bool done = finished ?? (_chapter >= total - 1 && scroll >= 0.98);
    widget.onProgress(ReadingProgress(
      page: _chapter,
      total: total,
      scroll: scroll,
      lastReadAt: DateTime.now(),
      finished: done,
    ));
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

  void _onContinuousPosition(int chapter, double scroll) {
    final bool changed = chapter != _chapter;
    _chapter = chapter;
    _scroll = scroll;
    if (changed) setState(() {});
    _reportThrottled();
  }

  void _goToPosition(int chapterIndex, double fraction) {
    final int total = _chapters?.length ?? 0;
    if (total == 0) return;
    final int target = chapterIndex.clamp(0, total - 1);
    final double safe = fraction.clamp(0.0, 1.0);
    setState(() {
      _chapter = target;
      _scroll = safe;
    });
    if (ref.read(settingsProvider).ebookFlow == EbookFlow.continuous) {
      _continuousKey.currentState?.jumpToPosition(target, safe);
    } else {
      _showChapter(target, safe);
    }
    _report();
  }

  void _goToChapter(int chapter) => _goToPosition(chapter, 0);

  void _showChapter(int target, double fraction) {
    final PageController? controller = _pageController;
    if (controller != null && controller.hasClients) controller.jumpToPage(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ScrollController sc = _controllerFor(target);
      if (!sc.hasClients) return;
      sc.jumpTo(sc.position.maxScrollExtent * fraction);
    });
  }

  void _toggleFlow() {
    final EbookFlow next = ref.read(settingsProvider).ebookFlow == EbookFlow.paginated
        ? EbookFlow.continuous
        : EbookFlow.paginated;
    if (next == EbookFlow.paginated) {
      _pageController?.dispose();
      _pageController = PageController(initialPage: _chapter);
    }
    ref.read(settingsProvider.notifier).setEbookFlow(next);
    setState(() {});
  }

  Future<void> _openSearch() async {
    final List<BookChapter>? chapters = _chapters;
    if (chapters == null) return;
    final SearchHit? hit = await showEbookSearchSheet(context, chapters);
    if (hit == null || !mounted) return;
    _goToPosition(hit.chapterIndex, hit.fractionFor(chapters));
  }

  Future<void> _openAnnotations() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => ReaderAnnotationsSheet(
        bookId: widget.item.id,
        onSelect: (BookAnnotation item) => _goToPosition(item.chapterIndex, item.fraction),
      ),
    );
  }

  Future<void> _addBookmark() async {
    final List<BookChapter>? chapters = _chapters;
    if (chapters == null || chapters.isEmpty) return;
    final int index = _chapter.clamp(0, chapters.length - 1);
    final BookAnnotation bookmark = _annotation(
      kind: AnnotationKind.bookmark,
      quote: chapters[index].title,
      blockIndex: 0,
      fraction: _scroll,
    );
    await ref.read(annotationsProvider.notifier).add(bookmark);
    _snack('Bookmark saved at chapter ${index + 1}.');
  }

  BookAnnotation _annotation({
    required AnnotationKind kind,
    required String quote,
    String note = '',
    required int blockIndex,
    required double fraction,
  }) {
    final List<BookChapter>? chapters = _chapters;
    final int last = chapters == null || chapters.isEmpty ? 0 : chapters.length - 1;
    final int index = _chapter.clamp(0, last);
    return BookAnnotation(
      id: '${widget.item.id}_${DateTime.now().microsecondsSinceEpoch}',
      bookId: widget.item.id,
      kind: kind,
      createdAt: DateTime.now(),
      quote: quote,
      note: note,
      chapterTitle: chapters == null || chapters.isEmpty ? '' : chapters[index].title,
      chapterIndex: index,
      blockIndex: blockIndex,
      fraction: fraction,
    );
  }

  double _fractionForBlock(int blockIndex) {
    final List<BookChapter>? chapters = _chapters;
    if (chapters == null || chapters.isEmpty) return 0;
    final int count = chapters[_chapter.clamp(0, chapters.length - 1)].blocks.length;
    return count <= 1 ? 0 : (blockIndex / count).clamp(0.0, 1.0);
  }

  Future<void> _onTextAction(EbookTextAction action, String quote, int blockIndex) async {
    switch (action) {
      case EbookTextAction.highlight:
        await _saveHighlight(quote, blockIndex);
      case EbookTextAction.note:
        await _saveNote(quote, blockIndex);
      case EbookTextAction.dictionary:
        await _openUrl('https://en.wiktionary.org/wiki/${Uri.encodeComponent(quote.trim())}');
      case EbookTextAction.wikipedia:
        await _openUrl('https://en.wikipedia.org/wiki/Special:Search?search=${Uri.encodeComponent(quote.trim())}');
      case EbookTextAction.translate:
        await _translate(quote);
    }
  }

  Future<void> _saveHighlight(String quote, int blockIndex) async {
    await ref.read(annotationsProvider.notifier).add(_annotation(
      kind: AnnotationKind.highlight,
      quote: quote,
      blockIndex: blockIndex,
      fraction: _fractionForBlock(blockIndex),
    ));
    _snack('Highlight saved.');
  }

  Future<void> _saveNote(String quote, int blockIndex) async {
    final String? note = await showNoteEditorDialog(context, quote);
    if (note == null || !mounted) return;
    await ref.read(annotationsProvider.notifier).add(_annotation(
      kind: AnnotationKind.note,
      quote: quote,
      note: note,
      blockIndex: blockIndex,
      fraction: _fractionForBlock(blockIndex),
    ));
    _snack('Note saved.');
  }

  Future<void> _translate(String quote) async {
    final String proxyUrl = ref.read(settingsProvider).deeplProxyUrl;
    if (proxyUrl.isEmpty) {
      await _showInfo(
        'DeepL translation',
        'DeepL is not set up. Add a DeepL proxy URL in Settings > Online tools. '
            'The proxy keeps your DeepL API key off this device.',
      );
      return;
    }
    try {
      final String translated = await _deepl.translate(proxyUrl: proxyUrl, text: quote);
      if (mounted) await _showInfo('Translation', translated);
    } catch (_) {
      if (mounted) await _showInfo('Translation', 'Translation failed. Check the proxy URL and your connection.');
    }
  }

  Future<void> _openUrl(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return;
    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) _snack('Could not open the link.');
  }

  Future<void> _showInfo(String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _toggleTts() async {
    if (_speaking) {
      await _tts.stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    final List<BookChapter>? chapters = _chapters;
    if (chapters == null || chapters.isEmpty) return;
    final BookChapter chapter = chapters[_chapter.clamp(0, chapters.length - 1)];
    final String text = '${chapter.title}. ${chapter.blocks.map((TextBlock b) => b.text).join(' ')}';
    await _tts.speak(text);
    if (mounted) setState(() => _speaking = true);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleChrome() => setState(() => _chrome = !_chrome);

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

  ScrollController _controllerFor(int index) {
    return _scrollers.putIfAbsent(index, ScrollController.new);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(settingsProvider);
    if (_loading) return _loadingView();
    final List<BookChapter>? chapters = _chapters;
    if (_error != null || chapters == null || chapters.isEmpty) {
      return ReaderErrorView(message: _error ?? 'This book has no readable text.', onRetry: _load, onBack: _back);
    }
    return Scaffold(
      backgroundColor: settings.readerPalette.background,
      body: Stack(
        children: [
          Positioned.fill(child: _content(chapters, settings)),
          Positioned(top: 0, left: 0, right: 0, child: _topBar(chapters.length, settings)),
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
          children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Opening book…')],
        ),
      ),
    );
  }

  Widget _content(List<BookChapter> chapters, AppSettings settings) {
    if (settings.ebookFlow == EbookFlow.continuous) {
      return EbookContinuousView(
        key: _continuousKey,
        chapters: chapters,
        initialChapter: _chapter,
        initialScroll: _scroll,
        settings: settings,
        onPosition: _onContinuousPosition,
        onTap: _toggleChrome,
        onTextAction: _onTextAction,
      );
    }
    _pageController ??= PageController(initialPage: _chapter);
    return PageView.builder(
      controller: _pageController,
      itemCount: chapters.length,
      onPageChanged: _onChapterChanged,
      itemBuilder: (BuildContext context, int index) => _chapterPage(chapters, settings, index),
    );
  }

  Widget _chapterPage(List<BookChapter> chapters, AppSettings settings, int index) {
    return EbookChapterView(
      key: ValueKey<String>('chapter_$index'),
      chapter: chapters[index],
      chapterIndex: index,
      controller: _controllerFor(index),
      settings: settings,
      onScroll: (double fraction) => _onScroll(index, _controllerFor(index)),
      onTap: _toggleChrome,
      onTextAction: _onTextAction,
    );
  }

  Widget _topBar(int total, AppSettings settings) {
    final bool continuous = settings.ebookFlow == EbookFlow.continuous;
    return ChromeVisibility(
      visible: _chrome,
      child: ReaderTopBar(
        title: widget.item.title,
        subtitle: '${_chapter + 1}/$total · ${_percentLabel(total)}',
        onBack: _back,
        showBack: widget.onBack == null,
        actions: [
          _barButton('ebook_search_button', Icons.search_rounded, 'Search in book', _openSearch),
          _barButton('ebook_annotations_button', Icons.bookmarks_outlined, 'Bookmarks and notes', _openAnnotations),
          _barButton('ebook_bookmark_button', Icons.bookmark_add_outlined, 'Add bookmark', _addBookmark),
          _barButton('ebook_tts_button', _speaking ? Icons.stop_circle_outlined : Icons.record_voice_over_outlined, 'Read aloud', _toggleTts),
          _barButton('ebook_flow_button', continuous ? Icons.view_agenda_outlined : Icons.auto_stories_outlined, 'Switch reading mode', _toggleFlow),
          _barButton('ebook_settings_button', Icons.text_fields_rounded, 'Reading appearance', () => showReaderSettingsSheet(context)),
        ],
      ),
    );
  }

  Widget _barButton(String key, IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      key: Key(key),
      color: Colors.white,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon),
      onPressed: onPressed,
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
