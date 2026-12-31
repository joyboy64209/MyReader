import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/core/formats/cp1251.dart';
import 'package:myreader/core/formats/text_utils.dart';

/// Parsed FB2 book: metadata and chapters.
class Fb2Document {
  const Fb2Document({
    required this.chapters,
    this.title,
    this.author,
    this.series,
    this.volume,
    this.year,
    this.genres = const <String>[],
    this.language,
    this.description,
    this.coverBytes,
  });

  final List<BookChapter> chapters;
  final String? title;
  final String? author;
  final String? series;
  final String? volume;
  final int? year;
  final List<String> genres;
  final String? language;
  final String? description;
  final Uint8List? coverBytes;
}

const Set<String> _fb2Containers = <String>{
  'poem', 'stanza', 'cite', 'epigraph', 'annotation', 'v', 'text-author', 'date',
};

/// Parses an FB2 file (XML) into metadata and readable chapters.
Fb2Document parseFb2(Uint8List bytes) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(decodeXmlBytes(bytes));
  } catch (error) {
    throw BookReadException('This FB2 file is not valid XML.', cause: error);
  }
  final XmlElement root = document.rootElement;
  final XmlElement? titleInfo = _descendant(root, 'title-info');
  final List<BookChapter> chapters = <BookChapter>[];
  for (final XmlElement body in root.childElements) {
    if (body.name.local != 'body') continue;
    _collectSections(body, chapters);
  }
  if (chapters.isEmpty) {
    throw const BookReadException('This FB2 file has no readable text.');
  }
  return Fb2Document(
    chapters: chapters,
    title: _text(titleInfo, 'book-title'),
    author: _fb2Author(titleInfo),
    series: _attr(titleInfo, 'sequence', 'name'),
    volume: _attr(titleInfo, 'sequence', 'number'),
    year: _year(_text(titleInfo, 'date')),
    genres: _texts(titleInfo, 'genre'),
    language: _text(titleInfo, 'lang'),
    description: _annotation(titleInfo),
    coverBytes: _cover(root, titleInfo),
  );
}

/// Decodes XML bytes as UTF-8 or Windows-1251 (declared in the XML header).
String decodeXmlBytes(Uint8List bytes) {
  final String head = latin1.decode(bytes.take(256).toList()).toLowerCase();
  final String text = head.contains('windows-1251') || head.contains('cp1251')
      ? decodeCp1251(bytes)
      : utf8.decode(bytes, allowMalformed: true);
  return text.startsWith('\uFEFF') ? text.substring(1) : text;
}

XmlElement? _descendant(XmlElement? root, String local) {
  if (root == null) return null;
  for (final XmlElement element in root.descendantElements) {
    if (element.name.local == local) return element;
  }
  return null;
}

List<XmlElement> _children(XmlElement? parent, String local) {
  if (parent == null) return const <XmlElement>[];
  return parent.childElements.where((XmlElement e) => e.name.local == local).toList();
}

String? _text(XmlElement? parent, String local) {
  final List<XmlElement> children = _children(parent, local);
  if (children.isEmpty) return null;
  final String text = TextUtils.collapse(children.first.innerText);
  return text.isEmpty ? null : text;
}

List<String> _texts(XmlElement? parent, String local) {
  final List<String> values = <String>[];
  for (final XmlElement element in _children(parent, local)) {
    final String text = TextUtils.collapse(element.innerText);
    if (text.isNotEmpty && !values.contains(text)) values.add(text);
  }
  return values;
}

String? _attr(XmlElement? parent, String local, String attribute) {
  final List<XmlElement> children = _children(parent, local);
  if (children.isEmpty) return null;
  for (final XmlAttribute attr in children.first.attributes) {
    if (attr.name.local == attribute) {
      final String value = attr.value.trim();
      return value.isEmpty ? null : value;
    }
  }
  return null;
}

String? _fb2Author(XmlElement? titleInfo) {
  final List<String> names = <String>[];
  for (final XmlElement author in _children(titleInfo, 'author')) {
    final List<String> parts = <String>[
      for (final String part in const <String>['first-name', 'middle-name', 'last-name'])
        if (_text(author, part) != null) _text(author, part)!,
    ];
    if (parts.isNotEmpty) names.add(parts.join(' '));
  }
  return names.isEmpty ? null : names.join(', ');
}

String? _annotation(XmlElement? titleInfo) {
  final List<XmlElement> annotations = _children(titleInfo, 'annotation');
  if (annotations.isEmpty) return null;
  final String text = TextUtils.collapse(annotations.first.innerText);
  return text.isEmpty ? null : text;
}

int? _year(String? date) {
  if (date == null) return null;
  final RegExpMatch? match = RegExp(r'(1[5-9]\d{2}|20\d{2})').firstMatch(date);
  return match == null ? null : int.tryParse(match.group(1)!);
}

Uint8List? _cover(XmlElement root, XmlElement? titleInfo) {
  final List<XmlElement> coverpages = _children(titleInfo, 'coverpage');
  if (coverpages.isEmpty) return null;
  final XmlElement? image = _descendant(coverpages.first, 'image');
  if (image == null) return null;
  String? href;
  for (final XmlAttribute attr in image.attributes) {
    if (attr.name.local == 'href') href = attr.value;
  }
  if (href == null) return null;
  final String wanted = href.replaceFirst('#', '');
  for (final XmlElement binary in _children(root, 'binary')) {
    String? id;
    for (final XmlAttribute attr in binary.attributes) {
      if (attr.name.local == 'id') id = attr.value;
    }
    if (id != wanted) continue;
    try {
      return base64Decode(binary.innerText.replaceAll(RegExp(r'\s+'), ''));
    } catch (_) {
      return null;
    }
  }
  return null;
}

void _collectSections(XmlElement parent, List<BookChapter> out) {
  for (final XmlElement child in _children(parent, 'section')) {
    final BookChapter? chapter = _sectionToChapter(child);
    if (chapter != null) out.add(chapter);
    _collectSections(child, out);
  }
}

BookChapter? _sectionToChapter(XmlElement section) {
  final List<TextBlock> blocks = <TextBlock>[];
  String? title;
  for (final XmlElement child in section.childElements) {
    if (child.name.local == 'title' && title == null) {
      title = TextUtils.collapse(child.innerText);
      continue;
    }
    _collectBlocks(child, blocks);
  }
  if (blocks.isEmpty) return null;
  final String name = (title == null || title.isEmpty) ? 'Section' : title;
  return BookChapter(title: name, blocks: blocks);
}

void _collectBlocks(XmlElement element, List<TextBlock> blocks) {
  final String local = element.name.local;
  if (local == 'p' || local == 'subtitle') {
    final String text = TextUtils.collapse(element.innerText);
    if (text.isNotEmpty) {
      final TextBlockType type = local == 'subtitle' ? TextBlockType.heading : TextBlockType.paragraph;
      blocks.add(TextBlock(text, type: type));
    }
    return;
  }
  if (!_fb2Containers.contains(local)) return;
  for (final XmlElement child in element.childElements) {
    _collectBlocks(child, blocks);
  }
}
