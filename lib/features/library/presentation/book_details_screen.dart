import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_details_widgets.dart';
import 'package:myreader/features/library/presentation/widgets/edit_book_sheet.dart';

/// Full details for one book with reading entry point and edit actions.
class BookDetailsScreen extends ConsumerWidget {
  const BookDetailsScreen({required this.bookId, super.key});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BookItem? item = ref.watch(bookByIdProvider(bookId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book details'),
        actions: [
          if (item != null)
            IconButton(
              tooltip: 'Edit details',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showEditBookSheet(context, item.id),
            ),
        ],
      ),
      body: item == null
          ? _notFound(context)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                BookDetailsHeader(item: item),
                const SizedBox(height: 20),
                BookDetailsActions(item: item),
                const SizedBox(height: 24),
                BookDetailsInfo(item: item),
              ],
            ),
    );
  }

  Widget _notFound(BuildContext context) {
    return EmptyStateView(
      icon: Icons.menu_book_outlined,
      title: 'Book not found',
      message: 'This book is no longer in your library.',
      actions: [
        FilledButton(onPressed: () => context.go('/'), child: const Text('Back to library')),
      ],
    );
  }
}
