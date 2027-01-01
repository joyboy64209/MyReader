import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/reader/presentation/widgets/comic_reader_view.dart';
import 'package:myreader/features/reader/presentation/widgets/ebook_reader_view.dart';
import 'package:myreader/features/reader/presentation/widgets/pdf_reader_view.dart';
import 'package:myreader/features/reader/presentation/widgets/unsupported_reader_view.dart';

/// Entry point of the reader: picks the right view for the book's format.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({required this.bookId, this.embedded = false, this.active = true, super.key});

  final String bookId;

  /// True when shown inside parallel reading; back stays inside the pane.
  final bool embedded;

  /// False for a parallel pane that is hidden behind the other book.
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BookItem? item = ref.watch(bookByIdProvider(bookId));
    if (item == null) return _missing(context);
    void onProgress(ReadingProgress progress) {
      ref.read(libraryControllerProvider.notifier).updateProgress(bookId, progress);
    }

    final Key key = ValueKey<String>('reader_${item.id}');
    final VoidCallback? back = embedded ? () {} : null;
    if (item.format.isEbook) return EbookReaderView(key: key, item: item, onProgress: onProgress, onBack: back, active: active);
    if (item.format.isComicArchive) return ComicReaderView(key: key, item: item, onProgress: onProgress, onBack: back);
    if (item.format.isPdf) return PdfReaderView(key: key, item: item, onProgress: onProgress, onBack: back);
    return UnsupportedReaderView(key: key, item: item);
  }

  Widget _missing(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'Book not found',
        message: 'This book is no longer in your library.',
        actions: [
          FilledButton(onPressed: () => context.go('/'), child: const Text('Back to library')),
        ],
      ),
    );
  }
}
