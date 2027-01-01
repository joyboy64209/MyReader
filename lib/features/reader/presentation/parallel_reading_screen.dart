import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/reader/presentation/reader_screen.dart';

/// Shows two books side by side on wide screens, or one at a time on phones.
/// Each pane keeps its own reading position.
class ParallelReadingScreen extends ConsumerStatefulWidget {
  const ParallelReadingScreen({super.key});

  @override
  ConsumerState<ParallelReadingScreen> createState() => _ParallelReadingScreenState();
}

class _ParallelReadingScreenState extends ConsumerState<ParallelReadingScreen> {
  String? _leftId;
  String? _rightId;
  bool _showSecond = false;

  @override
  Widget build(BuildContext context) {
    final List<BookItem> items = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
    if (items.isEmpty) return _empty();
    final String leftId = _resolveLeft(items);
    final String? rightId = _resolveRight(items, leftId);
    final BookItem left = _find(items, leftId)!;
    final BookItem? right = rightId == null ? null : _find(items, rightId);
    final bool wide = MediaQuery.sizeOf(context).width >= 720 && right != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Read two books')),
      body: Column(
        children: [
          _BookPickers(
            items: items,
            leftId: leftId,
            rightId: rightId,
            onLeft: (String id) => setState(() => _leftId = id),
            onRight: (String id) => setState(() => _rightId = id),
          ),
          Expanded(child: _layout(left, right, wide)),
        ],
      ),
    );
  }

  Widget _empty() {
    return Scaffold(
      appBar: AppBar(title: const Text('Read two books')),
      body: const EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'Add books first',
        message: 'Parallel reading needs at least one book on your shelf.',
      ),
    );
  }

  String _resolveLeft(List<BookItem> items) {
    if (_leftId != null && _find(items, _leftId!) != null) return _leftId!;
    return items.first.id;
  }

  String? _resolveRight(List<BookItem> items, String leftId) {
    if (items.length < 2) return null;
    if (_rightId != null && _rightId != leftId && _find(items, _rightId!) != null) return _rightId;
    return items.firstWhere((BookItem b) => b.id != leftId, orElse: () => items.first).id;
  }

  BookItem? _find(List<BookItem> items, String id) {
    for (final BookItem item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Widget _layout(BookItem left, BookItem? right, bool wide) {
    if (right == null) return _pane(left, active: true);
    if (wide) {
      return Row(
        children: [
          Expanded(child: _pane(left, active: true)),
          const VerticalDivider(width: 1),
          Expanded(child: _pane(right, active: true)),
        ],
      );
    }
    return Column(
      children: [
        _PaneSwitch(showSecond: _showSecond, titles: <String>[left.title, right.title],
            onChanged: (bool value) => setState(() => _showSecond = value)),
        Expanded(
          child: IndexedStack(
            index: _showSecond ? 1 : 0,
            children: <Widget>[
              _pane(left, active: !_showSecond),
              _pane(right, active: _showSecond),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pane(BookItem item, {required bool active}) {
    return ReaderScreen(
      key: ValueKey<String>('parallel_${item.id}'),
      bookId: item.id,
      embedded: true,
      active: active,
    );
  }
}

class _BookPickers extends StatelessWidget {
  const _BookPickers({
    required this.items,
    required this.leftId,
    required this.rightId,
    required this.onLeft,
    required this.onRight,
  });

  final List<BookItem> items;
  final String leftId;
  final String? rightId;
  final ValueChanged<String> onLeft;
  final ValueChanged<String> onRight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Expanded(child: _BookPicker(items: items, value: leftId, label: 'First book', onChanged: onLeft)),
          const SizedBox(width: 8),
          Expanded(
            child: rightId == null
                ? const Text('Add another book to read two at once.')
                : _BookPicker(items: items, value: rightId!, label: 'Second book', onChanged: onRight),
          ),
        ],
      ),
    );
  }
}

class _BookPicker extends StatelessWidget {
  const _BookPicker({required this.items, required this.value, required this.label, required this.onChanged});

  final List<BookItem> items;
  final String value;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final BookItem item in items)
          DropdownMenuItem<String>(
            value: item.id,
            child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (String? id) {
        if (id != null) onChanged(id);
      },
    );
  }
}

class _PaneSwitch extends StatelessWidget {
  const _PaneSwitch({required this.showSecond, required this.titles, required this.onChanged});

  final bool showSecond;
  final List<String> titles;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: SegmentedButton<bool>(
        segments: [
          ButtonSegment<bool>(value: false, label: Text(titles[0], overflow: TextOverflow.ellipsis)),
          ButtonSegment<bool>(value: true, label: Text(titles[1], overflow: TextOverflow.ellipsis)),
        ],
        selected: <bool>{showSecond},
        onSelectionChanged: (Set<bool> value) => onChanged(value.first),
      ),
    );
  }
}
