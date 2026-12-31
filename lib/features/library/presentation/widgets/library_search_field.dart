import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/library/presentation/library_filter_providers.dart';

/// Search box that filters the shelf by title, author, series or file name.
class LibrarySearchField extends ConsumerStatefulWidget {
  const LibrarySearchField({super.key});

  @override
  ConsumerState<LibrarySearchField> createState() => _LibrarySearchFieldState();
}

class _LibrarySearchFieldState extends ConsumerState<LibrarySearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(libraryFilterProvider).query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = ref.watch(libraryFilterProvider.select((LibraryFilter f) => f.query));
    return TextField(
      key: const Key('library_search_field'),
      controller: _controller,
      onChanged: ref.read(libraryFilterProvider.notifier).setQuery,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search title, author, series',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: query.isEmpty ? null : _clearButton(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }

  Widget _clearButton() {
    return IconButton(
      tooltip: 'Clear search',
      icon: const Icon(Icons.close_rounded, size: 18),
      onPressed: () {
        _controller.clear();
        ref.read(libraryFilterProvider.notifier).setQuery('');
      },
    );
  }
}
