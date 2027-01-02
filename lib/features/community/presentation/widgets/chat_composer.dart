import 'package:flutter/material.dart';

import 'package:myreader/features/library/domain/book_item.dart';

/// Message input with an attach button for a shared book card.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.controller,
    required this.selectedBook,
    required this.sending,
    required this.onPickBook,
    required this.onRemoveBook,
    required this.onSend,
    super.key,
  });

  final TextEditingController controller;
  final BookItem? selectedBook;
  final bool sending;
  final VoidCallback onPickBook;
  final VoidCallback onRemoveBook;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _composerChildren(),
      ),
    );
  }

  List<Widget> _composerChildren() {
    return <Widget>[
      if (selectedBook != null) _bookChip(selectedBook!),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: _composerButtons(),
        ),
      ),
    ];
  }

  List<Widget> _composerButtons() {
    return <Widget>[
      IconButton(
        key: const Key('attach_book_button'),
        tooltip: 'Share a book card',
        icon: const Icon(Icons.menu_book_rounded),
        onPressed: sending ? null : onPickBook,
      ),
      Expanded(
        child: TextField(
          key: const Key('chat_message_field'),
          controller: controller,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Write a message', isDense: true),
        ),
      ),
      const SizedBox(width: 6),
      _sendButton(),
    ];
  }

  Widget _sendButton() {
    return IconButton.filled(
      key: const Key('chat_send_button'),
      tooltip: 'Send',
      icon: sending
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.send_rounded),
      onPressed: sending ? null : onSend,
    );
  }

  Widget _bookChip(BookItem book) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: InputChip(
        avatar: const Icon(Icons.menu_book_rounded, size: 16),
        label: Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        onDeleted: sending ? null : onRemoveBook,
      ),
    );
  }
}
