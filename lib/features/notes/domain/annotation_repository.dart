import 'package:myreader/features/notes/domain/book_annotation.dart';

/// Contract for storing bookmarks, highlights and notes on the device.
abstract interface class AnnotationRepository {
  Future<List<BookAnnotation>> loadAll();

  Future<void> replaceAll(List<BookAnnotation> annotations);
}
