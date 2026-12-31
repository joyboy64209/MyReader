import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';

/// Shown for formats that stay on the shelf but cannot be displayed yet.
class UnsupportedReaderView extends StatelessWidget {
  const UnsupportedReaderView({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: EmptyStateView(
        icon: Icons.insert_drive_file_outlined,
        title: '${item.format.label} reading is not supported yet',
        message: 'This file stays on your shelf, but MyReader cannot display ${item.format.label} files yet. '
            'Supported reading formats are EPUB, FB2, MOBI, AZW3, PDF, CBZ, CBR, ZIP and 7Z.',
        actions: [
          FilledButton(
            onPressed: () => context.canPop() ? context.pop() : context.go('/'),
            child: const Text('Back to library'),
          ),
        ],
      ),
    );
  }
}
