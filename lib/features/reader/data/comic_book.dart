import 'dart:typed_data';

import 'package:myreader/core/formats/comic_archive.dart';

/// Open comic archive with a small page cache so rebuilds do not re-read pages.
class ComicBook {
  ComicBook._(this._archive);

  final ComicArchive _archive;
  final Map<int, Future<Uint8List>> _cache = <int, Future<Uint8List>>{};
  static const int _cacheSize = 6;

  int get pageCount => _archive.pages.length;

  static Future<ComicBook> open(String path) async {
    return ComicBook._(await ComicArchive.open(path));
  }

  /// Reads page [index] (zero-based). Recent pages stay in memory.
  Future<Uint8List> page(int index) {
    final Future<Uint8List>? cached = _cache[index];
    if (cached != null) return cached;
    final Future<Uint8List> future = _archive.readPage(index);
    _cache[index] = future;
    while (_cache.length > _cacheSize) {
      _cache.remove(_cache.keys.first);
    }
    return future;
  }

  Future<void> close() => _archive.close();
}
