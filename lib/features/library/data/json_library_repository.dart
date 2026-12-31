import 'dart:convert';
import 'dart:io';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/library/data/book_mapper.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_repository.dart';

/// Stores the whole library in one local JSON file inside the app's folder.
/// Nothing leaves the device.
class JsonLibraryRepository implements LibraryRepository {
  JsonLibraryRepository(this._file);

  final File _file;

  @override
  Future<List<BookItem>> loadAll() async {
    try {
      if (!await _file.exists()) return <BookItem>[];
      final String raw = await _file.readAsString();
      if (raw.trim().isEmpty) return <BookItem>[];
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['items'] is! List) return <BookItem>[];
      final List<BookItem> items = <BookItem>[];
      for (final Object? entry in decoded['items'] as List<dynamic>) {
        if (entry is Map) items.add(BookMapper.fromMap(Map<String, dynamic>.from(entry)));
      }
      return items;
    } on FormatException catch (error) {
      throw StorageException('Your library file is damaged and could not be read.', cause: error);
    } on FileSystemException catch (error) {
      throw StorageException('Your library file could not be read.', cause: error);
    }
  }

  @override
  Future<void> replaceAll(List<BookItem> items) async {
    try {
      await _file.parent.create(recursive: true);
      final String data = jsonEncode(<String, dynamic>{
        'version': 1,
        'items': [for (final BookItem item in items) BookMapper.toMap(item)],
      });
      final File temp = File('${_file.path}.tmp');
      await temp.writeAsString(data, flush: true);
      await temp.rename(_file.path);
    } on FileSystemException catch (error) {
      throw StorageException('Your library could not be saved.', cause: error);
    }
  }
}
