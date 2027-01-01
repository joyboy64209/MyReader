import 'package:myreader/features/notes/domain/annotation_repository.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';

/// In-memory annotations used by tests and previews.
class InMemoryAnnotationRepository implements AnnotationRepository {
  InMemoryAnnotationRepository([List<BookAnnotation>? initial])
      : _items = List<BookAnnotation>.from(initial ?? const <BookAnnotation>[]);

  List<BookAnnotation> _items;

  @override
  Future<List<BookAnnotation>> loadAll() async => List<BookAnnotation>.unmodifiable(_items);

  @override
  Future<void> replaceAll(List<BookAnnotation> annotations) async {
    _items = List<BookAnnotation>.from(annotations);
  }
}
