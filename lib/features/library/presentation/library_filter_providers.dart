import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_grouping.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/format_group.dart';
import 'package:myreader/features/library/domain/library_arrangement.dart';
import 'package:myreader/features/library/domain/library_arranger.dart';
import 'package:myreader/features/library/domain/library_filter.dart';
import 'package:myreader/features/library/domain/library_group.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/settings/presentation/settings_providers.dart';

const String _categoryKey = 'library_filter_category';
const String _arrangementKey = 'library_arrangement';
const String _ascendingKey = 'library_ascending';

/// Current shelf filter: category, search text and ordering.
class LibraryFilter {
  const LibraryFilter({
    this.category,
    this.query = '',
    this.arrangement = LibraryArrangement.title,
    this.ascending = true,
  });

  final BookCategory? category;
  final String query;
  final LibraryArrangement arrangement;
  final bool ascending;

  static const Object _unset = Object();

  LibraryFilter copyWith({
    Object? category = _unset,
    String? query,
    LibraryArrangement? arrangement,
    bool? ascending,
  }) {
    return LibraryFilter(
      category: identical(category, _unset) ? this.category : category as BookCategory?,
      query: query ?? this.query,
      arrangement: arrangement ?? this.arrangement,
      ascending: ascending ?? this.ascending,
    );
  }

  bool get isFiltered => category != null || query.trim().isNotEmpty;
}

class LibraryFilterNotifier extends Notifier<LibraryFilter> {
  @override
  LibraryFilter build() {
    final PreferencesStore store = ref.watch(preferencesStoreProvider);
    final LibraryArrangement arrangement = LibraryArrangement.fromName(store.getString(_arrangementKey));
    return LibraryFilter(
      category: BookCategory.fromName(store.getString(_categoryKey)),
      arrangement: arrangement,
      ascending: store.getBool(_ascendingKey) ?? arrangement.defaultAscending,
    );
  }

  void setCategory(BookCategory? category) {
    state = state.copyWith(category: category);
    unawaited(_saveString(_categoryKey, category?.name ?? ''));
  }

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void setArrangement(LibraryArrangement arrangement) {
    state = state.copyWith(arrangement: arrangement, ascending: arrangement.defaultAscending);
    unawaited(_saveString(_arrangementKey, arrangement.name));
    unawaited(_saveBool(_ascendingKey, arrangement.defaultAscending));
  }

  void toggleDirection() {
    state = state.copyWith(ascending: !state.ascending);
    unawaited(_saveBool(_ascendingKey, state.ascending));
  }

  void clearFilters() {
    state = state.copyWith(category: null, query: '');
    unawaited(_saveString(_categoryKey, ''));
  }

  Future<void> _saveString(String key, String value) async {
    try {
      await ref.read(preferencesStoreProvider).setString(key, value);
    } catch (_) {
      // Keep the filter working in memory when saving fails.
    }
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      await ref.read(preferencesStoreProvider).setBool(key, value);
    } catch (_) {
      // Keep the filter working in memory when saving fails.
    }
  }
}

final libraryFilterProvider =
    NotifierProvider<LibraryFilterNotifier, LibraryFilter>(LibraryFilterNotifier.new);

/// What the shelf screen shows: groups, continue-reading items and counts.
class LibraryViewData {
  const LibraryViewData({
    required this.groups,
    required this.continueReading,
    required this.totalCount,
    required this.counts,
    required this.finishedCount,
  });

  final List<LibraryGroup> groups;
  final List<BookItem> continueReading;
  final int totalCount;
  final List<int> counts;
  final int finishedCount;

  bool get isEmpty => totalCount == 0;
}

/// Filtered and arranged shelf for the current [LibraryFilter].
LibraryViewData buildLibraryView(
  List<BookItem> items,
  LibraryFilter filter, {
  BookFormat? preferredFormat,
}) {
  final List<FormatGroup> formatGroups = BookGrouping.group(items);
  final List<BookItem> display = <BookItem>[
    for (final FormatGroup group in formatGroups)
      BookGrouping.preferred(group, preferredFormat),
  ];
  final List<BookItem> filtered = filterLibrary(
    display,
    category: filter.category,
    query: filter.query,
  );
  final List<LibraryGroup> groups = arrangeLibrary(
    filtered,
    filter.arrangement,
    filter.ascending,
  );
  final List<BookItem> inProgress = display.where((BookItem item) {
    final bool inCategory = filter.category == null || item.category == filter.category;
    return inCategory && item.isInProgress;
  }).toList()..sort((BookItem a, BookItem b) {
    return b.progress.lastReadAt!.compareTo(a.progress.lastReadAt!);
  });
  return LibraryViewData(
    groups: groups,
    continueReading: filter.query.trim().isEmpty ? inProgress : const <BookItem>[],
    totalCount: filtered.length,
    counts: categoryCounts(display),
    finishedCount: items.where((BookItem item) => item.progress.finished).length,
  );
}

/// Null while the library is still loading or failed to load.
final libraryViewProvider = Provider<LibraryViewData?>((ref) {
  final List<BookItem>? items = ref.watch(libraryControllerProvider).value;
  if (items == null) return null;
  return buildLibraryView(
    items,
    ref.watch(libraryFilterProvider),
    preferredFormat: ref.watch(settingsProvider).preferredFormat,
  );
});

/// The format group of a book, with at least one entry.
final formatGroupByBookProvider = Provider.family<FormatGroup, String>((ref, String id) {
  final List<BookItem> items = ref.watch(libraryControllerProvider).value ?? const <BookItem>[];
  final Map<String, FormatGroup> groups = BookGrouping.byBookId(items);
  if (groups[id] case final FormatGroup group) return group;
  final BookItem? item = bookById(items, id);
  return FormatGroup(key: 'single:$id', items: <BookItem>[?item]);
});

/// Finds a book by id in a plain list.
BookItem? bookById(List<BookItem> items, String id) {
  for (final BookItem item in items) {
    if (item.id == id) return item;
  }
  return null;
}
