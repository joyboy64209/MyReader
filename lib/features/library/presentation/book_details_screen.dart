import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_grouping.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/format_group.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_details_widgets.dart';
import 'package:myreader/features/library/presentation/widgets/edit_book_sheet.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

/// Full details for one book with reading entry point and edit actions.
class BookDetailsScreen extends ConsumerStatefulWidget {
  const BookDetailsScreen({required this.bookId, super.key});

  final String bookId;

  @override
  ConsumerState<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends ConsumerState<BookDetailsScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final BookItem? item = ref.watch(bookByIdProvider(widget.bookId));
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
      body: item == null ? _notFound(context) : _body(context, item),
    );
  }

  Widget _body(BuildContext context, BookItem item) {
    final FormatGroup group = ref.watch(formatGroupByBookProvider(item.id));
    final BookFormat? preferred = ref.watch(settingsProvider).preferredFormat;
    final BookItem selected = _selected(item, group, preferred);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        BookDetailsHeader(item: selected, formatLabel: group.formatLabel),
        const SizedBox(height: 14),
        if (group.isGrouped)
          _FormatPicker(
            group: group,
            selectedId: selected.id,
            onSelected: (String id) => setState(() => _selectedId = id),
          ),
        if (group.isGrouped) _MissingPreferredNotice(group: group, selected: selected, preferred: preferred),
        const SizedBox(height: 16),
        BookDetailsActions(item: selected),
        const SizedBox(height: 24),
        BookDetailsInfo(item: selected),
      ],
    );
  }

  BookItem _selected(BookItem item, FormatGroup group, BookFormat? preferred) {
    if (_selectedId != null) {
      for (final BookItem entry in group.items) {
        if (entry.id == _selectedId) return entry;
      }
    }
    return BookGrouping.preferred(group, preferred, isAvailable: _canOpen);
  }

  bool _canOpen(BookItem item) {
    return item.format.isReadable && File(item.filePath).existsSync();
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

class _FormatPicker extends StatelessWidget {
  const _FormatPicker({required this.group, required this.selectedId, required this.onSelected});

  final FormatGroup group;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Formats in your library', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final BookItem item in group.items)
              ChoiceChip(
                label: Text(item.format.label),
                selected: item.id == selectedId,
                onSelected: (_) => onSelected(item.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _MissingPreferredNotice extends StatelessWidget {
  const _MissingPreferredNotice({required this.group, required this.selected, required this.preferred});

  final FormatGroup group;
  final BookItem selected;
  final BookFormat? preferred;

  @override
  Widget build(BuildContext context) {
    if (preferred == null || selected.format == preferred) return const SizedBox.shrink();
    final bool hasPreferred = group.items.any((BookItem item) => item.format == preferred);
    if (!hasPreferred) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        '${preferred!.label} is missing or cannot open. Using ${selected.format.label} instead.',
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}
