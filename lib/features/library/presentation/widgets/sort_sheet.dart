import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/library_arrangement.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';

/// Opens the sort and grouping bottom sheet.
Future<void> showSortSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) => const _SortSheet(),
  );
}

class _SortSheet extends ConsumerWidget {
  const _SortSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryFilter filter = ref.watch(libraryFilterProvider);
    final LibraryFilterNotifier notifier = ref.read(libraryFilterProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetHeader(filter: filter, notifier: notifier),
            ..._options(context, filter, notifier),
          ],
        ),
      ),
    );
  }

  List<Widget> _options(BuildContext context, LibraryFilter filter, LibraryFilterNotifier notifier) {
    final ThemeData theme = Theme.of(context);
    return <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text(
          'Grouped views show a section header for each author or series.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
      for (final LibraryArrangement arrangement in LibraryArrangement.values)
        _SortOption(
          arrangement: arrangement,
          selected: arrangement == filter.arrangement,
          onTap: () {
            notifier.setArrangement(arrangement);
            Navigator.of(context).pop();
          },
        ),
    ];
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.filter, required this.notifier});

  final LibraryFilter filter;
  final LibraryFilterNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(child: Text('Sort & group', style: Theme.of(context).textTheme.titleMedium)),
          TextButton.icon(
            onPressed: notifier.toggleDirection,
            icon: Icon(filter.ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 18),
            label: Text(filter.ascending ? 'Ascending' : 'Descending'),
          ),
        ],
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({required this.arrangement, required this.selected, required this.onTap});

  final LibraryArrangement arrangement;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: selected,
      leading: Icon(arrangement.isGrouped ? Icons.folder_open_rounded : Icons.sort_rounded),
      title: Text(arrangement.label),
      subtitle: Text(arrangement.isGrouped ? 'Grouped' : 'Flat list'),
      trailing: selected ? const Icon(Icons.check_circle_rounded) : null,
      onTap: onTap,
    );
  }
}
