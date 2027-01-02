import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/widgets/category_icons.dart';

/// Opens the form for editing title, author, series, year, volume and category.
Future<void> showEditBookSheet(BuildContext context, String itemId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) => EditBookSheet(itemId: itemId),
  );
}

class EditBookSheet extends ConsumerStatefulWidget {
  const EditBookSheet({required this.itemId, super.key});

  final String itemId;

  @override
  ConsumerState<EditBookSheet> createState() => _EditBookSheetState();
}

class _EditBookSheetState extends ConsumerState<EditBookSheet> {
  late final TextEditingController _title;
  late final TextEditingController _author;
  late final TextEditingController _series;
  late final TextEditingController _year;
  late final TextEditingController _volume;
  late BookCategory _category;
  ReadingMode? _mode;
  String? _error;

  @override
  void initState() {
    super.initState();
    final BookItem? item = ref.read(bookByIdProvider(widget.itemId));
    _title = TextEditingController(text: item?.title ?? '');
    _author = TextEditingController(text: item?.author ?? '');
    _series = TextEditingController(text: item?.series ?? '');
    _year = TextEditingController(text: item?.year?.toString() ?? '');
    _volume = TextEditingController(text: item?.volume ?? '');
    _category = item?.category ?? BookCategory.other;
    _mode = item?.readingMode;
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _series.dispose();
    _year.dispose();
    _volume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BookItem? item = ref.watch(bookByIdProvider(widget.itemId));
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit details', style: theme.textTheme.titleLarge),
            const SizedBox(height: 14),
            ..._fields(item),
            ..._footer(context, theme, item),
          ],
        ),
      ),
    );
  }

  List<Widget> _fields(BookItem? item) {
    return <Widget>[
      _field(_title, 'Title'),
      _field(_author, 'Author'),
      _field(_series, 'Series'),
      Row(
        children: [
          Expanded(child: _field(_year, 'Year', keyboard: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: _field(_volume, 'Volume / issue')),
        ],
      ),
      const SizedBox(height: 4),
      _CategoryField(
        category: _category,
        onChanged: (BookCategory value) => setState(() => _category = value),
      ),
      if (item != null && (item.format.isComicArchive || item.format.isPdf))
        _ModeField(mode: _mode, onChanged: (ReadingMode? value) => setState(() => _mode = value)),
    ];
  }

  List<Widget> _footer(BuildContext context, ThemeData theme, BookItem? item) {
    return <Widget>[
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: item == null ? null : () => _save(item),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save'),
          ),
        ],
      ),
    ];
  }

  Widget _field(TextEditingController controller, String label, {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: label, isDense: true),
      ),
    );
  }

  void _save(BookItem item) {
    final String title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'A title is required.');
      return;
    }
    final int? year = _parseYear();
    if (_year.text.trim().isNotEmpty && year == null) {
      setState(() => _error = 'Enter a year like 2019, or leave it empty.');
      return;
    }
    final List<String> edited = _editedFields(item, title, year);
    final BookItem updated = item.copyWith(
      title: title,
      author: _clean(_author.text),
      series: _clean(_series.text),
      year: year,
      volume: _clean(_volume.text),
      category: _category,
      categoryEdited: _category != item.category || item.categoryEdited,
      readingMode: _mode,
      editedFields: edited,
    );
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    ref.read(libraryControllerProvider.notifier).updateItem(updated);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Details saved.')));
  }

  List<String> _editedFields(BookItem item, String title, int? year) {
    final Set<String> fields = <String>{...item.editedFields};
    if (title != item.title) fields.add('title');
    if (_clean(_author.text) != item.author) fields.add('author');
    if (_clean(_series.text) != item.series) fields.add('series');
    if (year != item.year) fields.add('year');
    if (_clean(_volume.text) != item.volume) fields.add('volume');
    return fields.toList();
  }

  int? _parseYear() {
    final String text = _year.text.trim();
    if (text.isEmpty) return null;
    final int? value = int.tryParse(text);
    if (value == null || value < 1000 || value > 2100) return null;
    return value;
  }

  String? _clean(String value) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({required this.category, required this.onChanged});

  final BookCategory category;
  final ValueChanged<BookCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Category', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final BookCategory value in BookCategory.values)
              ChoiceChip(
                label: Text(value.label),
                avatar: Icon(iconForCategory(value), size: 16),
                selected: category == value,
                onSelected: (_) => onChanged(value),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _ModeField extends StatelessWidget {
  const _ModeField({required this.mode, required this.onChanged});

  final ReadingMode? mode;
  final ValueChanged<ReadingMode?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reading direction', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Default'),
              selected: mode == null,
              onSelected: (_) => onChanged(null),
            ),
            for (final ReadingMode value in ReadingMode.values)
              ChoiceChip(
                label: Text(value.label),
                selected: mode == value,
                onSelected: (_) => onChanged(value),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
