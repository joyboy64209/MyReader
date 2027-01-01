import 'package:flutter/material.dart';

/// Asks for the note text for an excerpt. Returns null on cancel.
Future<String?> showNoteEditorDialog(BuildContext context, String quote) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) => _NoteEditorDialog(quote: quote),
  );
}

class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({required this.quote});

  final String quote;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New note'),
      content: _content(context),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('note_editor_save'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save note'),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.quote,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('note_editor_field'),
          controller: _controller,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Your note'),
        ),
      ],
    );
  }
}
