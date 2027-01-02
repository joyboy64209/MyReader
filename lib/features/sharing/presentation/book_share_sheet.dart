import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:myreader/features/library/domain/book_item.dart';

/// Builds the text that describes a book when the user shares it.
String buildBookShareText(BookItem item) {
  final List<String> lines = <String>[item.title, 'by ${item.authorLabel}'];
  if (item.series != null) lines.add('Series: ${item.seriesLabel}${item.volume == null ? '' : ', ${item.volume}'}');
  if (item.year != null) lines.add('Year: ${item.year}');
  lines.add('Format: ${item.format.label}');
  if (item.sourceLabel != null) lines.add('Source: ${item.sourceLabel}');
  if (item.sourceUrl != null) lines.add(item.sourceUrl!);
  lines.add('Shared from MyReader');
  return lines.join('\n');
}

/// Opens a review sheet for sharing a book's details (and optional file).
Future<void> showBookShareSheet(BuildContext context, BookItem item) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => BookShareSheet(item: item),
  );
}

class BookShareSheet extends StatefulWidget {
  const BookShareSheet({required this.item, super.key});

  final BookItem item;

  @override
  State<BookShareSheet> createState() => _BookShareSheetState();
}

class _BookShareSheetState extends State<BookShareSheet> {
  bool _includeFile = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BookItem item = widget.item;
    final String text = buildBookShareText(item);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Share book', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            _Preview(text: text),
            const SizedBox(height: 8),
            _fileToggle(item),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('share_confirm'),
              onPressed: _busy ? null : _share,
              icon: const Icon(Icons.share_rounded),
              label: Text(_busy ? 'Opening share sheet…' : 'Share'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fileToggle(BookItem item) {
    final bool fileExists = File(item.filePath).existsSync();
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: _includeFile && fileExists,
      onChanged: fileExists ? (bool? value) => setState(() => _includeFile = value ?? false) : null,
      title: const Text('Also share the book file'),
      subtitle: Text(
        fileExists ? 'Off by default. The ebook file is only attached when you tick this.' : 'The book file is not available on this device.',
      ),
    );
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    final BookItem item = widget.item;
    final List<XFile> files = <XFile>[];
    if (item.coverPath != null && File(item.coverPath!).existsSync()) files.add(XFile(item.coverPath!));
    if (_includeFile && File(item.filePath).existsSync()) files.add(XFile(item.filePath));
    try {
      await SharePlus.instance.share(
        ShareParams(text: buildBookShareText(item), subject: item.title, files: files),
      );
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open the share sheet: $error')),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}
