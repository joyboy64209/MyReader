import 'dart:convert';
import 'dart:typed_data';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/core/formats/cp1251.dart';

/// Parses a plain text file into readable chapters.
///
/// The text is split into chapters of roughly [targetChars] characters at
/// paragraph boundaries so long files stay easy to navigate.
List<BookChapter> parseTxt(Uint8List bytes, {int targetChars = 6000}) {
  final String text = _decode(bytes).replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final List<String> paragraphs = text
      .split(RegExp(r'\n\s*\n'))
      .map((String p) => p.trim())
      .where((String p) => p.isNotEmpty)
      .toList();
  if (paragraphs.isEmpty) {
    throw const BookReadException('This text file is empty.');
  }
  final List<List<String>> chunks = _chunk(paragraphs, targetChars);
  return <BookChapter>[
    for (var i = 0; i < chunks.length; i++)
      BookChapter(
        title: 'Chapter ${i + 1}',
        blocks: [for (final String p in chunks[i]) TextBlock(p)],
      ),
  ];
}

List<List<String>> _chunk(List<String> paragraphs, int targetChars) {
  final List<List<String>> chunks = <List<String>>[];
  var current = <String>[];
  var size = 0;
  for (final String paragraph in paragraphs) {
    if (current.isNotEmpty && size + paragraph.length > targetChars) {
      chunks.add(current);
      current = <String>[];
      size = 0;
    }
    current.add(paragraph);
    size += paragraph.length;
  }
  if (current.isNotEmpty) chunks.add(current);
  return chunks;
}

String _decode(Uint8List bytes) {
  final String head = latin1.decode(bytes.take(256).toList()).toLowerCase();
  final bool cp1251 = head.contains('windows-1251') || head.contains('cp1251');
  final String text = cp1251 ? decodeCp1251(bytes) : utf8.decode(bytes, allowMalformed: true);
  return text.startsWith('\uFEFF') ? text.substring(1) : text;
}
