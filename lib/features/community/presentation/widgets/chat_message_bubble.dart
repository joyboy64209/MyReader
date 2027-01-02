import 'package:flutter/material.dart';

import 'package:myreader/features/community/domain/chat_models.dart';
import 'package:myreader/features/community/presentation/widgets/chat_book_card.dart';

/// One chat message bubble with an optional shared book card.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({required this.message, required this.isMine, required this.onLongPress, super.key});

  final ChatMessage message;
  final bool isMine;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color background = isMine ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest;
    final Color foreground = isMine ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMine) _author(theme),
            Container(
              constraints: const BoxConstraints(maxWidth: 290),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _content(theme, foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _author(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2, left: 4),
      child: Text(message.username, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }

  List<Widget> _content(ThemeData theme, Color foreground) {
    final ChatBookCard? book = message.book;
    return <Widget>[
      if (book != null) SizedBox(width: 250, child: ChatBookCardView(book: book)),
      if (message.text.isNotEmpty)
        Padding(
          padding: EdgeInsets.only(top: book == null ? 0 : 6),
          child: Text(message.text, style: theme.textTheme.bodyMedium?.copyWith(color: foreground)),
        ),
    ];
  }
}
