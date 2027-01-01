import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/core/formats/epub_package.dart';
import 'package:myreader/core/formats/fb2_document.dart';
import 'package:myreader/core/formats/mobi_document.dart';
import 'package:myreader/core/formats/txt_document.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';

/// Loads the chapters of an ebook (EPUB, TXT, FB2, MOBI, AZW3) off the UI thread.
class EbookContentLoader {
  const EbookContentLoader();

  Future<List<BookChapter>> load(BookItem item) {
    final String path = item.filePath;
    final String formatName = item.format.name;
    return Isolate.run(() => loadEbookChapters(path, formatName));
  }
}

/// Entry point that runs inside a background isolate.
List<BookChapter> loadEbookChapters(String path, String formatName) {
  final BookFormat format = BookFormat.values.firstWhere(
    (BookFormat value) => value.name == formatName,
    orElse: () => BookFormat.unknown,
  );
  final Uint8List bytes = File(path).readAsBytesSync();
  switch (format) {
    case BookFormat.epub:
      return _epubChapters(bytes);
    case BookFormat.txt:
      return parseTxt(bytes);
    case BookFormat.fb2:
      return parseFb2(bytes).chapters;
    case BookFormat.mobi:
    case BookFormat.azw3:
      return parseMobi(bytes).chapters;
    default:
      throw const UnsupportedBookException('This format cannot be read as an ebook.');
  }
}

List<BookChapter> _epubChapters(Uint8List bytes) {
  final EpubPackage package = parseEpubPackage(bytes);
  final Archive archive = ZipDecoder().decodeBytes(bytes, verify: false);
  final List<BookChapter> chapters = <BookChapter>[];
  for (final EpubChapterRef ref in package.chapters) {
    final ArchiveFile? file = _findEntry(archive, ref.path);
    if (file == null) continue;
    final String markup = utf8.decode(file.content, allowMalformed: true);
    final BookChapter? chapter = epubHtmlToChapter(markup, 'Chapter ${chapters.length + 1}');
    if (chapter != null) chapters.add(chapter);
  }
  if (chapters.isEmpty) {
    throw const BookReadException('This EPUB has no readable chapters.');
  }
  return chapters;
}

ArchiveFile? _findEntry(Archive archive, String path) {
  final String wanted = path.toLowerCase();
  for (final ArchiveFile file in archive.files) {
    if (file.isFile && file.name.toLowerCase() == wanted) return file;
  }
  return null;
}

/// Converts one EPUB XHTML document into a titled chapter of text blocks.
BookChapter? epubHtmlToChapter(String markup, String fallbackTitle) {
  final dom.Document document = html_parser.parse(markup);
  final dom.Element? body = document.body;
  if (body == null) return null;
  String? title;
  final List<TextBlock> blocks = <TextBlock>[];
  final List<dom.Element> elements = body.querySelectorAll(
    'h1, h2, h3, h4, h5, h6, p, li, blockquote, pre',
  );
  for (final dom.Element element in elements) {
    if (_hasSelectedAncestor(element)) continue;
    final String text = element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    final String tag = element.localName ?? '';
    if (RegExp(r'^h[1-6]$').hasMatch(tag)) {
      title ??= text;
      blocks.add(TextBlock(text, type: TextBlockType.heading));
    } else {
      blocks.add(TextBlock(text));
    }
  }
  if (blocks.isEmpty) return null;
  return BookChapter(title: title ?? fallbackTitle, blocks: blocks);
}

bool _hasSelectedAncestor(dom.Element element) {
  dom.Element? current = element.parent;
  while (current != null) {
    final String tag = current.localName ?? '';
    if (tag == 'li' || tag == 'blockquote' || tag == 'pre' || RegExp(r'^h[1-6]$').hasMatch(tag)) {
      return true;
    }
    current = current.parent;
  }
  return false;
}
