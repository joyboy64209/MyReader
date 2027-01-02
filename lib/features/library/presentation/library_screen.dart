import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/widgets/status_views.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/import_actions.dart';
import 'package:myreader/features/reader/data/open_with_bridge.dart';
import 'package:myreader/features/library/presentation/library_filter_providers.dart';
import 'package:myreader/features/library/domain/book_grouping.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';
import 'package:myreader/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:myreader/features/library/presentation/widgets/bookshelf_view.dart';
import 'package:myreader/features/library/presentation/widgets/import_options_sheet.dart';
import 'package:myreader/features/library/presentation/widgets/import_progress_bar.dart';
import 'package:myreader/features/library/presentation/widgets/library_app_bar.dart';
import 'package:myreader/features/library/presentation/widgets/library_toolbar.dart';

/// The home shelf: search, filter, sort and the cover-based bookshelf.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<BookItem>> library = ref.watch(libraryControllerProvider);
    final LibraryViewData? view = ref.watch(libraryViewProvider);
    return Scaffold(
      appBar: const LibraryAppBar(),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_books_fab'),
        onPressed: () => showImportOptionsSheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add books'),
      ),
      body: Column(
        children: [
          const LibraryToolbar(),
          const ImportProgressBar(),
          Expanded(
            child: _OpenWithWatcher(
              child: _LibraryBody(library: library, view: view),
            ),
          ),
        ],
      ),
    );
  }
}

/// Imports files that arrive from Android's "Open with" intent.
class _OpenWithWatcher extends ConsumerStatefulWidget {
  const _OpenWithWatcher({required this.child});

  final Widget child;

  @override
  ConsumerState<_OpenWithWatcher> createState() => _OpenWithWatcherState();
}

class _OpenWithWatcherState extends ConsumerState<_OpenWithWatcher> {
  static const OpenWithBridge _bridge = OpenWithBridge();

  @override
  void initState() {
    super.initState();
    _bridge.listen(_import);
    _bridge.initialFile().then((OpenedFile? file) {
      if (file != null) _import(file);
    });
  }

  Future<void> _import(OpenedFile file) async {
    await ref.read(libraryControllerProvider.future);
    if (!mounted) return;
    final ImportSummary summary =
        await ref.read(libraryControllerProvider.notifier).importLocalFile(file.name, file.path);
    if (!mounted || summary.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Library updated: ${summary.message}.')));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LibraryBody extends ConsumerWidget {
  const _LibraryBody({required this.library, required this.view});

  final AsyncValue<List<BookItem>> library;
  final LibraryViewData? view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryViewData? data = view;
    if (data == null) {
      if (library.isLoading) return const LoadingStateView(message: 'Opening your library…');
      if (library.hasError) {
        return ErrorStateView(
          title: 'Your library could not be loaded',
          message: _errorMessage(library.error),
          onRetry: () => ref.read(libraryControllerProvider.notifier).reload(),
        );
      }
      return const LoadingStateView();
    }
    final bool shelfIsEmpty = (library.value ?? const <BookItem>[]).isEmpty;
    if (shelfIsEmpty) return const _EmptyLibraryView();
    if (data.totalCount == 0) return const _NoMatchesView();
    return BookshelfView(
      view: data,
      onOpen: (BookItem item) => _open(context, ref, item),
      onLongPress: (BookItem item) => showBookActionsSheet(context, item),
    );
  }

  void _open(BuildContext context, WidgetRef ref, BookItem item) {
    final preferred = ref.read(settingsProvider).preferredFormat;
    final selected = BookGrouping.preferred(ref.read(formatGroupByBookProvider(item.id)), preferred);
    context.push('/book/${selected.id}');
  }

  String _errorMessage(Object? error) {
    if (error is AppException) return error.message;
    return 'Please try again.';
  }
}

class _EmptyLibraryView extends ConsumerWidget {
  const _EmptyLibraryView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyStateView(
      icon: Icons.auto_stories_rounded,
      title: 'Your shelf is empty',
      message: 'Add EPUB, FB2, MOBI, AZW3, TXT, PDF, CBZ, CBR, ZIP or 7Z files from your device.\nEverything stays on this device and nothing is uploaded.',
      actions: [
        FilledButton.icon(
          onPressed: () => runImport(context, ref, folder: false),
          icon: const Icon(Icons.library_add_outlined),
          label: const Text('Add files'),
        ),
        OutlinedButton.icon(
          onPressed: () => runImport(context, ref, folder: true),
          icon: const Icon(Icons.create_new_folder_outlined),
          label: const Text('Add folder'),
        ),
      ],
    );
  }
}

class _NoMatchesView extends ConsumerWidget {
  const _NoMatchesView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EmptyStateView(
      icon: Icons.search_off_rounded,
      title: 'No books match',
      message: 'Try another search or choose a different category.',
      actions: [
        OutlinedButton.icon(
          onPressed: ref.read(libraryFilterProvider.notifier).clearFilters,
          icon: const Icon(Icons.clear_all_rounded),
          label: const Text('Clear filters and search'),
        ),
      ],
    );
  }
}
