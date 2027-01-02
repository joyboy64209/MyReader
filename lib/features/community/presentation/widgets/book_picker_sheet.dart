import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_cover.dart';

/// Lets the user choose a book from the shelf to share as a card in chat.
Future<BookItem?> showBookPickerSheet(BuildContext context) {
  return showModalBottomSheet<BookItem>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => const BookPickerSheet(),
  );
}

class BookPickerSheet extends ConsumerWidget {
  const BookPickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<BookItem> items = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
    return SafeArea(
      child: SizedBox(
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Share a book card', style: Theme.of(context).textTheme.titleLarge),
            ),
            Expanded(child: items.isEmpty ? const Center(child: Text('Your shelf is empty.')) : _list(context, items)),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<BookItem> items) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final BookItem item = items[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(width: 32, child: BookCover(item: item, showProgress: false, showFormatBadge: false)),
          title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('${item.authorLabel} · ${item.format.label}'),
          onTap: () => Navigator.of(context).pop(item),
        );
      },
    );
  }
}
