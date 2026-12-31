import 'dart:convert';
import 'dart:typed_data';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/core/formats/text_utils.dart';

/// Best-effort MOBI / AZW3 reader: title, author, cover and plain text.
/// DRM-protected files are rejected with a clear message.
class MobiDocument {
  const MobiDocument({
    required this.chapters,
    this.title,
    this.author,
    this.publisher,
    this.year,
    this.language,
    this.coverBytes,
  });

  final List<BookChapter> chapters;
  final String? title;
  final String? author;
  final String? publisher;
  final int? year;
  final String? language;
  final Uint8List? coverBytes;
}

/// Parses MOBI/AZW3 bytes. Throws [BookReadException] for DRM or bad files.
MobiDocument parseMobi(Uint8List bytes) {
  final List<Uint8List> records = _palmRecords(bytes);
  final Uint8List record0 = _validateHeader(records);
  final Encoding encoding = _u32(record0, 28) == 1252 ? latin1 : utf8;
  final _Exth exth = _readExth(record0, 16 + _u32(record0, 20), _u32(record0, 144), encoding);
  final List<String> paragraphs = _paragraphs(records, record0, encoding);
  final String title = (exth.title ?? _fullName(record0, encoding)).trim();
  return _document(records, record0, exth, title, paragraphs);
}

Uint8List _validateHeader(List<Uint8List> records) {
  if (records.isEmpty || records.first.length < 132) {
    throw const BookReadException('This MOBI file is damaged.');
  }
  final Uint8List record0 = records.first;
  if (_u16(record0, 12) != 0) {
    throw const BookReadException('This book is DRM protected and cannot be opened.');
  }
  if (_ascii(record0, 16, 4) != 'MOBI') {
    throw const BookReadException('This file has no MOBI header.');
  }
  return record0;
}

List<String> _paragraphs(List<Uint8List> records, Uint8List record0, Encoding encoding) {
  final List<String> paragraphs = TextUtils.paragraphsFromHtml(_textHtml(records, record0, encoding));
  if (paragraphs.isEmpty) throw const BookReadException('This MOBI file has no readable text.');
  return paragraphs;
}

MobiDocument _document(List<Uint8List> records, Uint8List record0, _Exth exth, String title, List<String> paragraphs) {
  return MobiDocument(
    chapters: <BookChapter>[
      BookChapter(
        title: title.isEmpty ? 'Text' : title,
        blocks: [for (final String p in paragraphs) TextBlock(p)],
      ),
    ],
    title: title.isEmpty ? null : title,
    author: exth.author,
    publisher: exth.publisher,
    year: exth.year,
    language: exth.language,
    coverBytes: _cover(records, record0, exth),
  );
}

List<Uint8List> _palmRecords(Uint8List bytes) {
  if (bytes.length < 78) return const <Uint8List>[];
  final int count = _u16(bytes, 76);
  final List<int> offsets = <int>[];
  for (var i = 0; i < count; i++) {
    final int at = 78 + i * 8;
    if (at + 4 > bytes.length) break;
    offsets.add(_u32(bytes, at));
  }
  final List<int> sorted = offsets.where((int o) => o > 0 && o < bytes.length).toSet().toList()..sort();
  final List<Uint8List> records = <Uint8List>[];
  for (var i = 0; i < sorted.length; i++) {
    final int start = sorted[i];
    final int end = i + 1 < sorted.length ? sorted[i + 1] : bytes.length;
    if (end > start) records.add(Uint8List.sublistView(bytes, start, end));
  }
  return records;
}

String _fullName(Uint8List record0, Encoding encoding) {
  final int offset = _u32(record0, 100);
  final int length = _u32(record0, 104);
  if (offset <= 0 || length <= 0 || offset + length > record0.length) return '';
  return _decode(encoding, record0.sublist(offset, offset + length));
}

String _textHtml(List<Uint8List> records, Uint8List record0, Encoding encoding) {
  final int compression = _u16(record0, 0);
  final int textLength = _u32(record0, 4);
  final int textRecords = _u16(record0, 8);
  final List<int> text = <int>[];
  for (var i = 1; i <= textRecords && i < records.length; i++) {
    final Uint8List record = records[i];
    if (compression == 1) {
      text.addAll(record);
    } else if (compression == 2) {
      text.addAll(palmDocDecompress(record));
    } else {
      throw const BookReadException('This MOBI compression type is not supported.');
    }
    if (text.length >= textLength) break;
  }
  final List<int> limited = text.length > textLength ? text.sublist(0, textLength) : text;
  return _decode(encoding, limited);
}

Uint8List? _cover(List<Uint8List> records, Uint8List record0, _Exth exth) {
  final int firstImage = _u32(record0, 124);
  final int? offset = exth.coverOffset ?? exth.thumbOffset;
  if (offset == null || firstImage <= 0) return null;
  final int index = firstImage + offset;
  if (index < 0 || index >= records.length) return null;
  final Uint8List image = records[index];
  return image.length > 32 ? image : null;
}

class _Exth {
  const _Exth({
    this.author,
    this.publisher,
    this.year,
    this.language,
    this.title,
    this.coverOffset,
    this.thumbOffset,
  });

  final String? author;
  final String? publisher;
  final int? year;
  final String? language;
  final String? title;
  final int? coverOffset;
  final int? thumbOffset;
}

_Exth _readExth(Uint8List record0, int start, int flags, Encoding encoding) {
  final Map<int, List<int>> values = <int, List<int>>{};
  final bool hasExth = (flags & 0x40) != 0 && start + 12 <= record0.length && _ascii(record0, start, 4) == 'EXTH';
  if (hasExth) {
    _collectExth(record0, start, values);
  }
  String? text(int type) {
    final List<int>? data = values[type];
    if (data == null) return null;
    final String value = _decode(encoding, data).trim();
    return value.isEmpty ? null : value;
  }

  int? number(int type) {
    final List<int>? data = values[type];
    if (data == null || data.length < 4) return null;
    return _u32(Uint8List.fromList(data), 0) - 1;
  }

  return _Exth(
    author: text(100),
    publisher: text(101),
    year: _yearOf(text(106)),
    language: text(524),
    title: text(503),
    coverOffset: number(201),
    thumbOffset: number(202),
  );
}

void _collectExth(Uint8List record0, int start, Map<int, List<int>> values) {
  final int count = _u32(record0, start + 8);
  var pos = start + 12;
  for (var i = 0; i < count; i++) {
    if (pos + 8 > record0.length) return;
    final int type = _u32(record0, pos);
    final int length = _u32(record0, pos + 4);
    if (length < 8 || pos + length > record0.length) return;
    values[type] = record0.sublist(pos + 8, pos + length);
    pos += length;
  }
}

int? _yearOf(String? date) {
  if (date == null) return null;
  final RegExpMatch? match = RegExp(r'(1[5-9]\d{2}|20\d{2})').firstMatch(date);
  return match == null ? null : int.tryParse(match.group(1)!);
}

/// Decompresses one PalmDOC (LZ77) text record.
Uint8List palmDocDecompress(Uint8List input) {
  final List<int> out = <int>[];
  var i = 0;
  while (i < input.length) {
    final int c = input[i++];
    if (c == 0) {
      out.add(0);
    } else if (c >= 0x09 && c < 0x80) {
      out.add(c);
    } else if (c <= 0x08) {
      final int end = (i + c) > input.length ? input.length : i + c;
      for (var k = i; k < end; k++) {
        out.add(input[k]);
      }
      i = end;
    } else if (c >= 0xC0) {
      out..add(0x20)..add(c ^ 0x80);
    } else if (i < input.length) {
      final int pair = (c << 8) | input[i++];
      final int distance = (pair >> 3) & 0x07FF;
      final int length = (pair & 0x07) + 3;
      if (distance <= 0 || distance > out.length) continue;
      for (var k = 0; k < length; k++) {
        out.add(out[out.length - distance]);
      }
    }
  }
  return Uint8List.fromList(out);
}

String _decode(Encoding encoding, List<int> bytes) {
  return identical(encoding, utf8) ? utf8.decode(bytes, allowMalformed: true) : encoding.decode(bytes);
}

int _u16(Uint8List bytes, int offset) => (bytes[offset] << 8) | bytes[offset + 1];

int _u32(Uint8List bytes, int offset) {
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

String _ascii(Uint8List bytes, int offset, int length) {
  if (offset + length > bytes.length) return '';
  return String.fromCharCodes(bytes.sublist(offset, offset + length));
}
