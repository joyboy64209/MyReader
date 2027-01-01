import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/features/notes/domain/annotation_repository.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';

/// Overridden in `main.dart` with the JSON file repository.
final annotationRepositoryProvider = Provider<AnnotationRepository>((ref) {
  throw UnimplementedError('annotationRepositoryProvider must be overridden.');
});

/// Holds all bookmarks, highlights and notes and saves every change.
class AnnotationsNotifier extends AsyncNotifier<List<BookAnnotation>> {
  @override
  Future<List<BookAnnotation>> build() {
    return ref.watch(annotationRepositoryProvider).loadAll();
  }

  /// Waits for the first load so a fast add does not get overwritten by it.
  Future<List<BookAnnotation>> _loaded() async {
    try {
      return await future;
    } catch (_) {
      return const <BookAnnotation>[];
    }
  }

  Future<void> add(BookAnnotation annotation) async {
    final List<BookAnnotation> items = await _loaded();
    final List<BookAnnotation> next = <BookAnnotation>[...items, annotation];
    state = AsyncData<List<BookAnnotation>>(List<BookAnnotation>.unmodifiable(next));
    await _persist(next);
  }

  Future<void> remove(String id) async {
    final List<BookAnnotation> items = await _loaded();
    final List<BookAnnotation> next = items.where((BookAnnotation a) => a.id != id).toList();
    state = AsyncData<List<BookAnnotation>>(List<BookAnnotation>.unmodifiable(next));
    await _persist(next);
  }

  Future<void> replaceFromSync(List<BookAnnotation> annotations) async {
    state = AsyncData<List<BookAnnotation>>(List<BookAnnotation>.unmodifiable(annotations));
  }

  Future<void> _persist(List<BookAnnotation> items) async {
    try {
      await ref.read(annotationRepositoryProvider).replaceAll(items);
    } catch (_) {
      // Keep the notes usable in memory; the next change retries the save.
    }
  }
}

final annotationsProvider =
    AsyncNotifierProvider<AnnotationsNotifier, List<BookAnnotation>>(AnnotationsNotifier.new);

/// Annotations of one book, newest first. Empty while loading.
final bookAnnotationsProvider = Provider.family<List<BookAnnotation>, String>((ref, String bookId) {
  final List<BookAnnotation> all = ref.watch(annotationsProvider).value ?? const <BookAnnotation>[];
  final List<BookAnnotation> result = all.where((BookAnnotation a) => a.bookId == bookId).toList();
  result.sort((BookAnnotation a, BookAnnotation b) => b.createdAt.compareTo(a.createdAt));
  return result;
});
