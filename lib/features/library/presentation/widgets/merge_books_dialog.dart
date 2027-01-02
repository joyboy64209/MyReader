import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

/// Lets the user pick another library entry to merge with [item].
Future<void> showMergeBooksDialog(BuildContext context, BookItem item) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) => MergeBooksDialog(item: item),
  );
}

class MergeBooksDialog extends ConsumerWidget {
  const MergeBooksDialog({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<BookItem> all = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
    final List<BookItem> candidates = _candidates(ref, all);
    return AlertDialog(
      title: const Text('Merge with another book'),
      content: SizedBox(
        width: 340,
        child: candidates.isEmpty
            ? const Text('No other books are available to merge.')
            : ListView.builder(
                shrinkWrap: true,
                itemCount: candidates.length,
                itemBuilder: (BuildContext context, int index) => _row(context, ref, candidates[index]),
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      ],
    );
  }

  List<BookItem> _candidates(WidgetRef ref, List<BookItem> all) {
    final Set<String> grouped = <String>{
      for (final BookItem entry in ref.watch(formatGroupByBookProvider(item.id)).items) entry.id,
    };
    return <BookItem>[for (final BookItem entry in all) if (!grouped.contains(entry.id)) entry];
  }

  Widget _row(BuildContext context, WidgetRef ref, BookItem other) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.merge_rounded),
      title: Text(other.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('${other.authorLabel} · ${other.format.label}'),
      onTap: () {
        ref.read(libraryControllerProvider.notifier).mergeBooks(item.id, other.id);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Merged "${other.title}" (${other.format.label}).')),
        );
      },
    );
  }
}
