import 'dart:convert';
import 'dart:io';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';
import 'package:myreader/features/notes/domain/annotation_repository.dart';

/// Stores annotations in one local JSON file, written through a temp file.
class JsonAnnotationRepository implements AnnotationRepository {
  JsonAnnotationRepository(this._file);

  final File _file;

  @override
  Future<List<BookAnnotation>> loadAll() async {
    try {
      if (!await _file.exists()) return <BookAnnotation>[];
      final String raw = await _file.readAsString();
      if (raw.trim().isEmpty) return <BookAnnotation>[];
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['annotations'] is! List) return <BookAnnotation>[];
      return <BookAnnotation>[
        for (final Object? entry in decoded['annotations'] as List<dynamic>)
          if (entry is Map) BookAnnotation.fromMap(Map<String, dynamic>.from(entry)),
      ];
    } on FormatException catch (error) {
      throw StorageException('Your notes file is damaged and could not be read.', cause: error);
    } on FileSystemException catch (error) {
      throw StorageException('Your notes file could not be read.', cause: error);
    }
  }

  @override
  Future<void> replaceAll(List<BookAnnotation> annotations) async {
    try {
      await _file.parent.create(recursive: true);
      final String data = jsonEncode(<String, dynamic>{
        'version': 1,
        'annotations': [for (final BookAnnotation a in annotations) a.toMap()],
      });
      final File temp = File('${_file.path}.tmp');
      await temp.writeAsString(data, flush: true);
      await temp.rename(_file.path);
    } on FileSystemException catch (error) {
      throw StorageException('Your notes could not be saved.', cause: error);
    }
  }
}
