import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:myreader/features/library/presentation/widgets/book_cover.dart';
import 'package:myreader/features/library/presentation/widgets/category_icons.dart';
import 'package:myreader/features/library/presentation/widgets/edit_book_sheet.dart';
import 'package:myreader/features/metadata/presentation/metadata_suggestions_sheet.dart';
import 'package:myreader/features/sharing/presentation/book_share_sheet.dart';

/// Cover, title, author and key facts on the details screen.
class BookDetailsHeader extends StatelessWidget {
  const BookDetailsHeader({required this.item, this.formatLabel, super.key});

  final BookItem item;
  final String? formatLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 132, child: BookCover(item: item)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(item.authorLabel, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 10),
              _HeaderTags(item: item, formatLabel: formatLabel),
              if (item.progress.hasStarted) ...[
                const SizedBox(height: 10),
                Text(
                  '${item.progress.percentLabel} read${item.progress.finished ? ' · Finished' : ''}',
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderTags extends StatelessWidget {
  const _HeaderTags({required this.item, this.formatLabel});

  final BookItem item;
  final String? formatLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _Tag(icon: iconForCategory(item.category), label: item.category.label),
        _Tag(icon: Icons.insert_drive_file_outlined, label: formatLabel ?? item.format.label),
        if (item.year != null) _Tag(icon: Icons.calendar_today_outlined, label: '${item.year}'),
        if (item.series != null) _Tag(icon: Icons.library_books_outlined, label: item.seriesLabel),
        if (item.volume != null) _Tag(icon: Icons.tag_rounded, label: item.volume!),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// Read, edit and remove buttons on the details screen.
class BookDetailsActions extends ConsumerWidget {
  const BookDetailsActions({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool started = item.progress.hasStarted && !item.progress.finished;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const Key('details_read_button'),
          onPressed: () => context.push('/read/${item.id}'),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(started ? 'Continue reading · ${item.progress.percentLabel}' : 'Start reading'),
        ),
        const SizedBox(height: 10),
        _buttons(context, ref),
      ],
    );
  }

  Widget _buttons(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: _detailButtons(context, ref) + <Widget>[_removeButton(context, ref)],
    );
  }

  List<Widget> _detailButtons(BuildContext context, WidgetRef ref) {
    return <Widget>[
      OutlinedButton.icon(
        onPressed: () => showEditBookSheet(context, item.id),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Edit details'),
      ),
      OutlinedButton.icon(
        onPressed: () => showBookActionsSheet(context, item),
        icon: const Icon(Icons.tune_rounded),
        label: const Text('More actions'),
      ),
      OutlinedButton.icon(
        key: const Key('details_share_button'),
        onPressed: () => showBookShareSheet(context, item),
        icon: const Icon(Icons.share_rounded),
        label: const Text('Share'),
      ),
      OutlinedButton.icon(
        key: const Key('details_suggest_button'),
        onPressed: () => showMetadataSuggestionsSheet(context, item.id),
        icon: const Icon(Icons.auto_fix_high_rounded),
        label: const Text('Suggest metadata'),
      ),
    ];
  }

  Widget _removeButton(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: () => _remove(context, ref),
      icon: const Icon(Icons.delete_outline_rounded),
      label: const Text('Remove'),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await showRemoveDialog(context, item.title);
    if (!confirmed || !context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await ref.read(libraryControllerProvider.notifier).removeItem(item.id);
    if (context.mounted) context.go('/');
    messenger.showSnackBar(SnackBar(content: Text('Removed "${item.title}" from your shelf.')));
  }
}

/// Lower part of the details screen: description and file facts.
class BookDetailsInfo extends StatelessWidget {
  const BookDetailsInfo({required this.item, super.key});

  final BookItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.description != null) ...[
          Text('About', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(item.description!, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 18),
        ],
        Text('File details', style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        _row(context, 'File name', item.fileName),
        if (item.sourceLabel != null) _row(context, 'Source', _sourceText(item)),
        _row(context, 'Publisher', item.publisher ?? '—'),
        _row(context, 'Language', item.language ?? '—'),
        _row(context, 'Genres', item.genres.isEmpty ? '—' : item.genres.join(', ')),
        _row(context, 'Pages', item.pageCount == null ? '—' : '${item.pageCount}'),
        _row(context, 'Size', _sizeLabel(item.fileSize)),
      ],
    );
  }

  String _sourceText(BookItem item) {
    final String? url = item.sourceUrl;
    return url == null ? item.sourceLabel! : '${item.sourceLabel} · $url';
  }

  Widget _row(BuildContext context, String label, String value) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }

  String _sizeLabel(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }
}
