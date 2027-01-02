import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_cover.dart';
import 'package:myreader/features/library/presentation/widgets/category_icons.dart';
import 'package:myreader/features/library/presentation/widgets/edit_book_sheet.dart';
import 'package:myreader/features/library/presentation/widgets/merge_books_dialog.dart';
import 'package:myreader/features/metadata/presentation/metadata_suggestions_sheet.dart';
import 'package:myreader/features/sharing/presentation/book_share_sheet.dart';

/// Opens quick actions for a book: category, reading direction and more.
Future<void> showBookActionsSheet(BuildContext context, BookItem item) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => BookActionsSheet(itemId: item.id),
  );
}

class BookActionsSheet extends ConsumerWidget {
  const BookActionsSheet({required this.itemId, super.key});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BookItem? item = ref.watch(bookByIdProvider(itemId));
    if (item == null) {
      return const SizedBox(height: 140, child: Center(child: Text('This book is no longer in your library.')));
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeader(item: item),
            const SizedBox(height: 14),
            _CategoryPicker(item: item),
            if (item.format.isComicArchive || item.format.isPdf) _ModePicker(item: item),
            const SizedBox(height: 10),
            _SheetActions(item: item),
          ],
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.item});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(width: 46, child: BookCover(item: item, showProgress: false, showFormatBadge: false)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${item.authorLabel} · ${item.format.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryPicker extends ConsumerWidget {
  const _CategoryPicker({required this.item});

  final BookItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Category', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final BookCategory category in BookCategory.values)
              ChoiceChip(
                label: Text(category.label),
                avatar: Icon(iconForCategory(category), size: 16),
                selected: item.category == category,
                onSelected: (_) => _move(context, ref, category),
              ),
          ],
        ),
      ],
    );
  }

  void _move(BuildContext context, WidgetRef ref, BookCategory category) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    ref.read(libraryControllerProvider.notifier).changeCategory(item.id, category);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text('Moved to ${category.label}.')));
  }
}

class _ModePicker extends ConsumerWidget {
  const _ModePicker({required this.item});

  final BookItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final LibraryNotifier notifier = ref.read(libraryControllerProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reading direction', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          _chips(notifier),
        ],
      ),
    );
  }

  Widget _chips(LibraryNotifier notifier) {
    final ReadingMode current = item.effectiveReadingMode;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ReadingMode mode in ReadingMode.values)
          ChoiceChip(
            label: Text(mode.label),
            selected: current == mode,
            onSelected: (_) => notifier.updateItem(item.copyWith(readingMode: mode)),
          ),
        if (item.readingMode != null)
          ActionChip(
            avatar: const Icon(Icons.restart_alt_rounded, size: 16),
            label: const Text('Use default'),
            onPressed: () => notifier.updateItem(item.copyWith(readingMode: null)),
          ),
      ],
    );
  }
}

class _SheetActions extends ConsumerWidget {
  const _SheetActions({required this.item});

  final BookItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool grouped = ref.watch(formatGroupByBookProvider(item.id)).isGrouped;
    return Column(
      children: [
        _action(
          icon: Icons.play_arrow_rounded,
          label: item.progress.hasStarted ? 'Continue reading' : 'Read now',
          onTap: () {
            Navigator.of(context).pop();
            context.push('/read/${item.id}');
          },
        ),
        _action(icon: Icons.info_outline_rounded, label: 'Details', onTap: () => _openDetails(context)),
        _action(icon: Icons.edit_outlined, label: 'Edit details', onTap: () => _edit(context)),
        _action(icon: Icons.share_rounded, label: 'Share details', onTap: () => _share(context)),
        _action(icon: Icons.auto_fix_high_rounded, label: 'Suggest metadata', onTap: () => _suggest(context)),
        _action(icon: Icons.merge_rounded, label: 'Merge with another book', onTap: () => _merge(context)),
        if (grouped)
          _action(icon: Icons.call_split_rounded, label: 'Separate this format', onTap: () => _separate(context, ref)),
        _action(icon: Icons.delete_outline_rounded, label: 'Remove from shelf', onTap: () => _remove(context, ref)),
      ],
    );
  }

  Widget _action({required IconData icon, required String label, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      onTap: onTap,
    );
  }

  void _openDetails(BuildContext context) {
    Navigator.of(context).pop();
    context.push('/book/${item.id}');
  }

  void _edit(BuildContext context) {
    Navigator.of(context).pop();
    showEditBookSheet(context, item.id);
  }

  void _share(BuildContext context) {
    Navigator.of(context).pop();
    showBookShareSheet(context, item);
  }

  void _suggest(BuildContext context) {
    Navigator.of(context).pop();
    showMetadataSuggestionsSheet(context, item.id);
  }

  void _merge(BuildContext context) {
    Navigator.of(context).pop();
    showMergeBooksDialog(context, item);
  }

  void _separate(BuildContext context, WidgetRef ref) {
    Navigator.of(context).pop();
    ref.read(libraryControllerProvider.notifier).separateBook(item.id);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Separated ${item.format.label}.')));
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await showRemoveDialog(context, item.title);
    if (!confirmed || !context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    await ref.read(libraryControllerProvider.notifier).removeItem(item.id);
    messenger.showSnackBar(SnackBar(content: Text('Removed "${item.title}" from your shelf.')));
  }
}

/// Asks before removing a book. Returns true when the user confirms.
Future<bool> showRemoveDialog(BuildContext context, String title) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: const Text('Remove from shelf?'),
      content: Text('This removes "$title" and its local copy from MyReader. The original file you picked is not touched.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Remove')),
      ],
    ),
  );
  return result ?? false;
}
