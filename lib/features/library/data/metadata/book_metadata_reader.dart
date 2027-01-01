import 'dart:io';
import 'dart:typed_data';

import 'package:myreader/core/formats/comic_archive.dart';
import 'package:myreader/core/formats/comic_info.dart';
import 'package:myreader/core/formats/epub_package.dart';
import 'package:myreader/core/formats/fb2_document.dart';
import 'package:myreader/core/formats/mobi_document.dart';
import 'package:myreader/core/formats/pdf_ops.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_metadata.dart';
import 'package:myreader/features/library/domain/title_cleaner.dart';

/// Reads embedded metadata and covers, then fills gaps from the file name.
/// Never throws: broken metadata falls back to file-name values.
class BookMetadataReader {
  const BookMetadataReader();

  Future<BookMetadata> read({
    required String filePath,
    required String fileName,
    required BookFormat format,
  }) async {
    BookMetadata embedded = const BookMetadata();
    try {
      embedded = await _readEmbedded(filePath, format) ?? embedded;
    } catch (_) {
      embedded = const BookMetadata();
    }
    return _merge(metadataFromFileName(fileName), embedded);
  }

  Future<BookMetadata?> _readEmbedded(String path, BookFormat format) {
    switch (format) {
      case BookFormat.epub:
        return _readEpub(path);
      case BookFormat.fb2:
        return _readFb2(path);
      case BookFormat.mobi:
      case BookFormat.azw3:
        return _readMobi(path);
      case BookFormat.pdf:
        return _readPdf(path);
      case BookFormat.cbz:
      case BookFormat.cbr:
      case BookFormat.zip:
      case BookFormat.sevenZ:
        return _readComic(path);
      case BookFormat.txt:
      case BookFormat.djvu:
      case BookFormat.unknown:
        return Future<BookMetadata?>.value();
    }
  }

  Future<BookMetadata> _readEpub(String path) async {
    final Uint8List bytes = await _readBytes(path);
    final EpubPackage package = parseEpubPackage(bytes);
    return BookMetadata(
      title: package.title,
      author: package.author,
      series: package.series,
      volume: package.volume,
      year: package.year,
      publisher: package.publisher,
      description: package.description,
      genres: package.genres,
      language: package.language,
      pageCount: package.chapters.isEmpty ? null : package.chapters.length,
      coverBytes: package.coverBytes,
    );
  }

  Future<BookMetadata> _readFb2(String path) async {
    final Fb2Document document = parseFb2(await _readBytes(path));
    return BookMetadata(
      title: document.title,
      author: document.author,
      series: document.series,
      volume: document.volume,
      year: document.year,
      description: document.description,
      genres: document.genres,
      language: document.language,
      pageCount: document.chapters.length,
      coverBytes: document.coverBytes,
    );
  }

  Future<BookMetadata> _readMobi(String path) async {
    final MobiDocument document = parseMobi(await _readBytes(path));
    return BookMetadata(
      title: document.title,
      author: document.author,
      publisher: document.publisher,
      year: document.year,
      language: document.language,
      coverBytes: document.coverBytes,
    );
  }

  Future<BookMetadata> _readPdf(String path) async {
    final int? pages = await PdfOps.pageCount(path);
    final Uint8List? cover = await PdfOps.firstPagePng(path);
    return BookMetadata(pageCount: pages, coverBytes: cover);
  }

  Future<BookMetadata> _readComic(String path) async {
    final ComicArchive archive = await ComicArchive.open(path);
    try {
      final ComicInfo? info = archive.comicInfoXml == null
          ? null
          : ComicInfo.parse(archive.comicInfoXml!);
      final Uint8List? cover = await _pageCover(archive);
      return BookMetadata(
        title: _comicTitle(info),
        author: info?.writer ?? info?.artist,
        series: info?.series,
        volume: _volumeLabel(info),
        year: info?.year,
        publisher: info?.publisher,
        description: info?.summary,
        genres: info?.genres ?? const <String>[],
        pageCount: archive.pages.length,
        coverBytes: cover,
        mangaHint: info?.manga,
      );
    } finally {
      await archive.close();
    }
  }

  Future<Uint8List?> _pageCover(ComicArchive archive) async {
    if (archive.pages.isEmpty) return null;
    try {
      return await archive.readPage(0);
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _readBytes(String path) async {
    final Uint8List bytes = await File(path).readAsBytes();
    return bytes;
  }

  String? _comicTitle(ComicInfo? info) {
    final String? series = info?.series?.trim();
    if (series != null && series.isNotEmpty) return series;
    final String? title = info?.title?.trim();
    return title == null || title.isEmpty ? null : title;
  }

  String? _volumeLabel(ComicInfo? info) {
    final String? volume = info?.volume?.trim();
    if (volume != null && volume.isNotEmpty) {
      return int.tryParse(volume) == null ? volume : 'Vol. $volume';
    }
    final String? number = info?.number?.trim();
    if (number != null && number.isNotEmpty) return '#$number';
    return null;
  }

  BookMetadata _merge(BookMetadata fallback, BookMetadata embedded) {
    return BookMetadata(
      title: embedded.title ?? fallback.title,
      author: embedded.author ?? fallback.author,
      series: embedded.series ?? fallback.series,
      year: embedded.year ?? fallback.year,
      volume: embedded.volume ?? fallback.volume,
      publisher: embedded.publisher,
      description: embedded.description,
      genres: embedded.genres,
      language: embedded.language,
      pageCount: embedded.pageCount,
      coverBytes: embedded.coverBytes,
      mangaHint: embedded.mangaHint,
    );
  }
}

/// Builds metadata from a file name alone: title, year and volume.
BookMetadata metadataFromFileName(String fileName) {
  final String title = TitleCleaner.cleanTitle(fileName).trim();
  return BookMetadata(
    title: title.isEmpty ? null : title,
    year: TitleCleaner.yearFrom(fileName),
    volume: TitleCleaner.volumeFrom(fileName),
  );
}
