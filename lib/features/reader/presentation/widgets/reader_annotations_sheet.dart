import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/notes/domain/book_annotation.dart';
import 'package:myreader/features/notes/presentation/annotation_providers.dart';

/// Lists bookmarks, highlights and notes of the open book.
class ReaderAnnotationsSheet extends ConsumerWidget {
  const ReaderAnnotationsSheet({required this.bookId, required this.onSelect, super.key});

  final String bookId;
  final ValueChanged<BookAnnotation> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<BookAnnotation> items = ref.watch(bookAnnotationsProvider(bookId));
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: items.isEmpty
            ? const Center(child: Text('No bookmarks, highlights or notes yet.'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (BuildContext context, int index) => _tile(context, ref, items[index]),
              ),
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, BookAnnotation item) {
    final String subtitle = _subtitle(item);
    return ListTile(
      leading: Icon(_icon(item.kind)),
      title: Text(item.kindLabel),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.quote.isNotEmpty) Text(item.quote, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (subtitle.isNotEmpty) Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
      trailing: IconButton(
        tooltip: 'Delete',
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: () => ref.read(annotationsProvider.notifier).remove(item.id),
      ),
      onTap: () {
        Navigator.of(context).pop();
        onSelect(item);
      },
    );
  }

  String _subtitle(BookAnnotation item) {
    if (item.note.isNotEmpty) return item.note;
    return item.chapterTitle;
  }

  IconData _icon(AnnotationKind kind) {
    return switch (kind) {
      AnnotationKind.bookmark => Icons.bookmark_outline_rounded,
      AnnotationKind.highlight => Icons.border_color_outlined,
      AnnotationKind.note => Icons.sticky_note_2_outlined,
    };
  }
}
