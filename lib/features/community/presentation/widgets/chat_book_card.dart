import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

/// A book card shared in a chat message, with cover and details.
class ChatBookCardView extends ConsumerWidget {
  const ChatBookCardView({required this.book, super.key});

  final ChatBookCard book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool local = ref.watch(bookByIdProvider(book.bookId)) != null;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: local ? () => context.push('/book/${book.bookId}') : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: _bookRow(context, local),
        ),
      ),
    );
  }

  Widget _bookRow(BuildContext context, bool local) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Cover(base64: book.coverBase64),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _bookDetails(theme, local),
          ),
        ),
      ],
    );
  }

  List<Widget> _bookDetails(ThemeData theme, bool local) {
    return <Widget>[
      Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge),
      const SizedBox(height: 2),
      Text(book.authorLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
      const SizedBox(height: 2),
      Text(_meta(), style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary)),
      if (local) Text('Tap to view in your library', style: theme.textTheme.labelSmall),
    ];
  }

  String _meta() {
    final List<String> parts = <String>[
      if (book.format.isNotEmpty) book.format,
      if (book.year != null) '${book.year}',
      if (book.series.isNotEmpty) book.series,
      if (book.sourceName.isNotEmpty) 'from ${book.sourceName}',
    ];
    return parts.join(' · ');
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.base64});

  final String base64;

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = _decode();
    if (bytes == null) {
      return Container(
        width: 52,
        height: 78,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.menu_book_rounded, size: 22),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.memory(bytes, width: 52, height: 78, fit: BoxFit.cover, gaplessPlayback: true),
    );
  }

  Uint8List? _decode() {
    if (base64.isEmpty) return null;
    try {
      return base64Decode(base64);
    } catch (_) {
      return null;
    }
  }
}
