import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/library/data/metadata/book_metadata_reader.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/book_metadata.dart';
import 'package:myreader/features/library/domain/category_detector.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/domain/title_cleaner.dart';

/// Result of one import attempt.
class ImportResult {
  const ImportResult({this.item, this.error});

  final BookItem? item;
  final String? error;

  bool get succeeded => item != null;
}

/// Copies a file into the app library folder and builds its [BookItem].
class BookImporter {
  BookImporter({required this.metadataReader, required this.filesDir, required this.coversDir});

  final BookMetadataReader metadataReader;
  final String filesDir;
  final String coversDir;

  var _counter = 0;

  /// Imports one source file. Returns a failed result instead of throwing.
  Future<ImportResult> importFile(
    String fileName,
    Future<void> Function(String destPath) copyTo, {
    String? sourceName,
    String? sourceUrl,
    List<int>? coverBytes,
  }) async {
    final BookFormat format = BookFormat.fromFileName(fileName);
    if (format == BookFormat.unknown) {
      return ImportResult(error: '$fileName is not a supported format.');
    }
    try {
      final File incoming = await _copyIncoming(fileName, copyTo);
      final String id = await _fingerprint(incoming, fileName);
      final File target = File(p.join(filesDir, '$id.${format.extensions.first}'));
      if (await target.exists()) {
        await incoming.delete();
      } else {
        await incoming.rename(target.path);
      }
      return ImportResult(
        item: await _buildItem(id, fileName, target, format, sourceName: sourceName, sourceUrl: sourceUrl, extraCover: coverBytes),
      );
    } catch (error) {
      return ImportResult(error: 'Could not add $fileName. ${_describe(error)}');
    }
  }

  Future<File> _copyIncoming(String fileName, Future<void> Function(String) copyTo) async {
    final Directory directory = Directory(filesDir);
    await directory.create(recursive: true);
    var ext = p.extension(fileName).toLowerCase();
    if (ext.isEmpty) ext = '.book';
    final String tempName = 'incoming_${DateTime.now().microsecondsSinceEpoch}_${_counter++}$ext';
    final File incoming = File(p.join(filesDir, tempName));
    await copyTo(incoming.path);
    if (!await incoming.exists()) {
      throw const ImportException('The picked file could not be copied.');
    }
    return incoming;
  }

  Future<String> _fingerprint(File file, String fileName) async {
    final int length = await file.length();
    final RandomAccessFile handle = await file.open();
    try {
      final List<int> head = await handle.read(8192);
      await handle.setPosition(length > 8192 ? length - 8192 : 0);
      final List<int> tail = await handle.read(8192);
      final Digest digest = sha256.convert(<int>[
        ...fileName.toLowerCase().codeUnits,
        ...head,
        ...tail,
        length,
      ]);
      return digest.toString().substring(0, 16);
    } finally {
      await handle.close();
    }
  }

  Future<BookItem> _buildItem(
    String id,
    String fileName,
    File file,
    BookFormat format, { // optional source metadata
      String? sourceName,
      String? sourceUrl,
      List<int>? extraCover,
    }) async
  {
    final BookMetadata metadata = await metadataReader.read(
      filePath: file.path,
      fileName: fileName,
      format: format,
    );
    final String? coverPath = await _saveCover(id, metadata.coverBytes ?? extraCover);
    final String title = (metadata.title ?? '').trim().isEmpty
        ? TitleCleaner.cleanTitle(fileName)
        : metadata.title!.trim();
    final BookItem item = _item(id, title, fileName, file, format, metadata, coverPath, await file.length());
    return item.copyWith(sourceName: _clean(sourceName), sourceUrl: _clean(sourceUrl));
  }

  BookItem _item(
    String id,
    String title,
    String fileName,
    File file,
    BookFormat format,
    BookMetadata metadata,
    String? coverPath,
    int fileSize,
  ) {
    return BookItem(
      id: id,
      title: title,
      filePath: file.path,
      fileName: fileName,
      format: format,
      category: detectCategory(format: format, pathHint: fileName, genres: metadata.genres, mangaHint: metadata.mangaHint),
      addedAt: DateTime.now(),
      author: _clean(metadata.author),
      series: _clean(metadata.series),
      year: metadata.year,
      volume: _clean(metadata.volume),
      publisher: _clean(metadata.publisher),
      description: _clean(metadata.description),
      genres: metadata.genres,
      language: _clean(metadata.language),
      coverPath: coverPath,
      pageCount: metadata.pageCount,
      fileSize: fileSize,
      progress: ReadingProgress.none,
    );
  }

  Future<String?> _saveCover(String id, List<int>? bytes) async {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      await Directory(coversDir).create(recursive: true);
      final File cover = File(p.join(coversDir, '$id.cover'));
      await cover.writeAsBytes(bytes, flush: true);
      return cover.path;
    } catch (_) {
      return null;
    }
  }

  String? _clean(String? value) {
    final String trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _describe(Object error) {
    if (error is AppException) return error.message;
    return 'The file could not be read.';
  }
}
