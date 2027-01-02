import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/metadata/domain/metadata_suggester.dart';
import 'package:myreader/features/metadata/domain/metadata_suggestion.dart';

/// Opens the review sheet that lists metadata suggestions for a book.
Future<void> showMetadataSuggestionsSheet(BuildContext context, String bookId) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => MetadataSuggestionsSheet(bookId: bookId),
  );
}

class MetadataSuggestionsSheet extends ConsumerStatefulWidget {
  const MetadataSuggestionsSheet({required this.bookId, super.key});

  final String bookId;

  @override
  ConsumerState<MetadataSuggestionsSheet> createState() => _MetadataSuggestionsSheetState();
}

class _MetadataSuggestionsSheetState extends ConsumerState<MetadataSuggestionsSheet> {
  final Set<String> _rejected = <String>{};

  @override
  Widget build(BuildContext context) {
    final BookItem? book = ref.watch(bookByIdProvider(widget.bookId));
    final List<BookItem> library = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
    if (book == null) {
      return const SizedBox(height: 160, child: Center(child: Text('This book is no longer in your library.')));
    }
    final List<MetadataSuggestion> suggestions = MetadataSuggester.suggest(book, library);
    if (suggestions.isEmpty) return const _NoSuggestions();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _suggestionChildren(book, suggestions),
        ),
      ),
    );
  }

  List<Widget> _suggestionChildren(BookItem book, List<MetadataSuggestion> suggestions) {
    final List<MetadataSuggestion> selected = _selected(suggestions);
    return <Widget>[
      Text('Metadata suggestions', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      const Text('Review and untick anything you do not want. Nothing changes until you tap Apply.'),
      const SizedBox(height: 10),
      for (final MetadataSuggestion s in suggestions) _row(book, s),
      const SizedBox(height: 12),
      _applyButton(book, selected),
    ];
  }

  List<MetadataSuggestion> _selected(List<MetadataSuggestion> suggestions) {
    return <MetadataSuggestion>[
      for (final MetadataSuggestion s in suggestions)
        if (!_rejected.contains(_key(s))) s,
    ];
  }

  Widget _applyButton(BookItem book, List<MetadataSuggestion> selected) {
    return FilledButton.icon(
      key: const Key('apply_suggestions'),
      onPressed: selected.isEmpty ? null : () => _apply(book, selected),
      icon: const Icon(Icons.check_rounded),
      label: Text('Apply ${selected.length} selected'),
    );
  }

  Widget _row(BookItem book, MetadataSuggestion suggestion) {
    final ThemeData theme = Theme.of(context);
    final bool accepted = !_rejected.contains(_key(suggestion));
    final bool edited = book.wasEdited(suggestion.field);
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: accepted,
      onChanged: (bool? value) => setState(() {
        final String key = _key(suggestion);
        if (value == true) {
          _rejected.remove(key);
        } else {
          _rejected.add(key);
        }
      }),
      title: Text('${suggestion.label}: ${suggestion.currentValue} → ${suggestion.suggestedValue}'),
      subtitle: Text(
        'Source: ${suggestion.source}${edited ? ' · You edited this field' : ''}',
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      isThreeLine: true,
    );
  }

  void _apply(BookItem book, List<MetadataSuggestion> selected) {
    BookItem updated = book;
    for (final MetadataSuggestion s in selected) {
      updated = _applyOne(updated, s);
    }
    ref.read(libraryControllerProvider.notifier).applySuggestions(
          updated,
          selected.map((MetadataSuggestion s) => s.field),
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Metadata updated.')));
  }

  BookItem _applyOne(BookItem item, MetadataSuggestion s) {
    switch (s.field) {
      case 'title':
        return item.copyWith(title: s.suggestedValue);
      case 'author':
        return item.copyWith(author: s.suggestedValue);
      case 'series':
        return item.copyWith(series: s.suggestedValue);
      case 'year':
        return item.copyWith(year: int.tryParse(s.suggestedValue));
      case 'volume':
        return item.copyWith(volume: s.suggestedValue);
      case 'publisher':
        return item.copyWith(publisher: s.suggestedValue);
      case 'language':
        return item.copyWith(language: s.suggestedValue);
      case 'description':
        return item.copyWith(description: s.suggestedValue);
      default:
        return item;
    }
  }

  String _key(MetadataSuggestion s) => '${s.field}=${s.suggestedValue}';
}

class _NoSuggestions extends StatelessWidget {
  const _NoSuggestions();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_fix_high_rounded, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 10),
            Text('No suggestions found', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text('MyReader found no related editions or file-name details that fill missing fields.'),
          ],
        ),
      ),
    );
  }
}
