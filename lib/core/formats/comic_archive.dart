import 'dart:convert';
import 'dart:typed_data';

import 'package:koni_archive/io.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/utils/natural_compare.dart';

/// An open CBZ, CBR, ZIP or 7Z comic archive. Pages are read on demand.
class ComicArchive {
  ComicArchive._(this._archive, this.pages, this.comicInfoXml);

  final Archive _archive;

  /// Archive entry paths of the page images, in natural reading order.
  final List<String> pages;

  final String? comicInfoXml;

  static const int _maxPageBytes = 256 * 1024 * 1024;

  static Future<ComicArchive> open(String path) async {
    try {
      final Archive archive = await openArchiveFile(path);
      final List<String> pages = <String>[];
      String? infoPath;
      for (final ArchiveEntry entry in archive.entries) {
        if (entry.type != ArchiveEntryType.file) continue;
        final String lower = entry.path.toLowerCase();
        if (isImagePath(lower)) pages.add(entry.path);
        if (infoPath == null && lower.endsWith('comicinfo.xml')) infoPath = entry.path;
      }
      pages.sort(naturalCompare);
      final String? info = infoPath == null ? null : await _readInfo(archive, infoPath);
      return ComicArchive._(archive, pages, info);
    } on AppException {
      rethrow;
    } catch (error) {
      throw BookReadException('Could not open this archive. It may be damaged or password protected.', cause: error);
    }
  }

  static Future<String?> _readInfo(Archive archive, String path) async {
    final ArchiveEntry? entry = archive.entry(path);
    if (entry == null) return null;
    final Uint8List bytes = await archive.readBytes(entry, maxSize: 4 * 1024 * 1024);
    return utf8.decode(bytes, allowMalformed: true);
  }

  Future<Uint8List> readPage(int index) async {
    if (index < 0 || index >= pages.length) {
      throw BookReadException('Page ${index + 1} does not exist in this archive.');
    }
    final ArchiveEntry? entry = _archive.entry(pages[index]);
    if (entry == null) throw BookReadException('Page ${index + 1} is missing from this archive.');
    try {
      return await _archive.readBytes(entry, maxSize: _maxPageBytes);
    } catch (error) {
      throw BookReadException('Could not read page ${index + 1}.', cause: error);
    }
  }

  Future<void> close() => _archive.close();

  static bool isImagePath(String lowerPath) {
    const List<String> extensions = <String>[
      '.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp', '.avif', '.jfif', '.tif', '.tiff',
    ];
    return extensions.any(lowerPath.endsWith);
  }
}
