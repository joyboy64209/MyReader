import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/formats/text_utils.dart';

/// One spine entry of an EPUB, as a path inside the EPUB zip.
class EpubChapterRef {
  const EpubChapterRef({required this.path});

  final String path;
}

/// Parsed OPF package of an EPUB: metadata, cover bytes and chapter paths.
class EpubPackage {
  const EpubPackage({
    this.title,
    this.author,
    this.series,
    this.volume,
    this.year,
    this.publisher,
    this.description,
    this.genres = const <String>[],
    this.language,
    this.coverBytes,
    this.chapters = const <EpubChapterRef>[],
  });

  final String? title;
  final String? author;
  final String? series;
  final String? volume;
  final int? year;
  final String? publisher;
  final String? description;
  final List<String> genres;
  final String? language;
  final Uint8List? coverBytes;
  final List<EpubChapterRef> chapters;
}

class _ManifestItem {
  const _ManifestItem(this.id, this.href, this.mediaType, this.properties);

  final String id;
  final String href;
  final String mediaType;
  final String properties;
}

/// Reads an EPUB's package document (OPF) from its zip bytes.
EpubPackage parseEpubPackage(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: false);
  } catch (error) {
    throw BookReadException('This EPUB is not a valid zip archive.', cause: error);
  }
  final String? opfPath = _findOpfPath(_readText(archive, 'META-INF/container.xml'));
  final String? opfText = opfPath == null ? null : _readText(archive, opfPath);
  if (opfPath == null || opfText == null) {
    throw const BookReadException('This EPUB has no package file.');
  }
  final XmlElement root = XmlDocument.parse(opfText).rootElement;
  return _package(archive, root, opfPath);
}

EpubPackage _package(Archive archive, XmlElement root, String opfPath) {
  final XmlElement? metadata = _child(root, 'metadata');
  final Map<String, _ManifestItem> manifest = _parseManifest(_child(root, 'manifest'));
  final String baseDir = p.posix.dirname(opfPath);
  final String? coverHref = _coverHref(metadata, manifest);
  final ArchiveFile? coverFile = coverHref == null
      ? null
      : _findFile(archive, _resolve(baseDir, coverHref));
  return EpubPackage(
    title: _first(_all(metadata, 'title')),
    author: _joined(_all(metadata, 'creator')),
    series: _series(metadata),
    volume: _volume(metadata),
    year: _year(metadata),
    publisher: _first(_all(metadata, 'publisher')),
    description: _description(metadata),
    genres: _all(metadata, 'subject'),
    language: _first(_all(metadata, 'language')),
    coverBytes: _isImage(coverHref) ? coverFile?.content : null,
    chapters: _spine(_child(root, 'spine'), manifest, baseDir),
  );
}

ArchiveFile? _findFile(Archive archive, String path) {
  final String wanted = path.toLowerCase();
  for (final ArchiveFile file in archive.files) {
    if (file.isFile && file.name.toLowerCase() == wanted) return file;
  }
  return null;
}

String? _readText(Archive archive, String path) {
  final ArchiveFile? file = _findFile(archive, path);
  if (file == null) return null;
  return utf8.decode(file.content, allowMalformed: true);
}

String? _findOpfPath(String? containerXml) {
  if (containerXml == null) return null;
  try {
    final XmlDocument document = XmlDocument.parse(containerXml);
    for (final XmlElement element in document.descendantElements) {
      if (element.name.local.toLowerCase() != 'rootfile') continue;
      final String? path = _attr(element, 'full-path');
      if (path != null && path.isNotEmpty) return path;
    }
  } catch (_) {
    return null;
  }
  return null;
}

XmlElement? _child(XmlElement parent, String local) {
  for (final XmlElement element in parent.childElements) {
    if (element.name.local.toLowerCase() == local) return element;
  }
  return null;
}

Map<String, _ManifestItem> _parseManifest(XmlElement? manifest) {
  final Map<String, _ManifestItem> items = <String, _ManifestItem>{};
  if (manifest == null) return items;
  for (final XmlElement element in manifest.childElements) {
    if (element.name.local.toLowerCase() != 'item') continue;
    final String? id = _attr(element, 'id');
    final String? href = _attr(element, 'href');
    if (id == null || href == null) continue;
    items[id] = _ManifestItem(
      id,
      href,
      _attr(element, 'media-type') ?? '',
      _attr(element, 'properties') ?? '',
    );
  }
  return items;
}

List<EpubChapterRef> _spine(
  XmlElement? spine,
  Map<String, _ManifestItem> manifest,
  String baseDir,
) {
  final List<EpubChapterRef> chapters = <EpubChapterRef>[];
  if (spine == null) return chapters;
  for (final XmlElement element in spine.childElements) {
    if (element.name.local.toLowerCase() != 'itemref') continue;
    final _ManifestItem? item = manifest[_attr(element, 'idref') ?? ''];
    if (item == null || !_isHtml(item)) continue;
    chapters.add(EpubChapterRef(path: _resolve(baseDir, item.href)));
  }
  return chapters;
}

bool _isHtml(_ManifestItem item) {
  final String type = item.mediaType.toLowerCase();
  return type.contains('html') || type.contains('xml');
}

String? _coverHref(XmlElement? metadata, Map<String, _ManifestItem> manifest) {
  final String? metaCover = _metaName(metadata, 'cover');
  if (metaCover != null && manifest.containsKey(metaCover)) {
    return manifest[metaCover]!.href;
  }
  for (final _ManifestItem item in manifest.values) {
    if (item.properties.split(' ').contains('cover-image')) return item.href;
  }
  for (final _ManifestItem item in manifest.values) {
    if (item.id.toLowerCase().contains('cover') && item.mediaType.startsWith('image/')) {
      return item.href;
    }
  }
  return null;
}

bool _isImage(String? href) {
  if (href == null) return false;
  final String lower = href.toLowerCase();
  return lower.contains('.jpg') ||
      lower.contains('.jpeg') ||
      lower.contains('.png') ||
      lower.contains('.webp') ||
      lower.contains('.gif');
}

String _resolve(String baseDir, String href) {
  final String withoutFragment = href.split('#').first;
  var decoded = withoutFragment;
  try {
    decoded = Uri.decodeComponent(withoutFragment);
  } catch (_) {
    decoded = withoutFragment;
  }
  return p.posix.normalize(p.posix.join(baseDir, decoded));
}

String? _attr(XmlElement element, String local) {
  for (final XmlAttribute attribute in element.attributes) {
    if (attribute.name.local.toLowerCase() == local) return attribute.value.trim();
  }
  return null;
}

List<String> _all(XmlElement? parent, String local) {
  if (parent == null) return const <String>[];
  final List<String> values = <String>[];
  for (final XmlElement element in parent.descendantElements) {
    if (element.name.local.toLowerCase() != local) continue;
    final String text = element.innerText.trim();
    if (text.isNotEmpty) values.add(text);
  }
  return values;
}

String? _first(List<String> values) => values.isEmpty ? null : values.first;

String? _joined(List<String> values) {
  final List<String> unique = <String>[];
  for (final String value in values) {
    if (!unique.contains(value)) unique.add(value);
  }
  return unique.isEmpty ? null : unique.join(', ');
}

String? _metaName(XmlElement? metadata, String name) {
  if (metadata == null) return null;
  for (final XmlElement element in metadata.descendantElements) {
    if (element.name.local.toLowerCase() != 'meta') continue;
    if (_attr(element, 'name') != name) continue;
    final String? content = _attr(element, 'content');
    if (content != null && content.isNotEmpty) return content;
    final String text = element.innerText.trim();
    if (text.isNotEmpty) return text;
  }
  return null;
}

String? _metaProperty(XmlElement? metadata, String property) {
  if (metadata == null) return null;
  for (final XmlElement element in metadata.descendantElements) {
    if (element.name.local.toLowerCase() != 'meta') continue;
    if (_attr(element, 'property') != property) continue;
    final String text = element.innerText.trim();
    if (text.isNotEmpty) return text;
    final String? content = _attr(element, 'content');
    if (content != null && content.isNotEmpty) return content;
  }
  return null;
}

String? _series(XmlElement? metadata) {
  return _metaName(metadata, 'calibre:series') ??
      _metaProperty(metadata, 'belongs-to-collection') ??
      _metaName(metadata, 'belongs-to-collection');
}

String? _volume(XmlElement? metadata) {
  return _metaName(metadata, 'calibre:series_index') ??
      _metaProperty(metadata, 'group-position');
}

int? _year(XmlElement? metadata) {
  final List<String> dates = <String>[
    ..._all(metadata, 'date'),
    ?_metaName(metadata, 'calibre:timestamp'),
  ];
  for (final String date in dates) {
    final RegExpMatch? match = RegExp(r'(1[5-9]\d{2}|20\d{2})').firstMatch(date);
    if (match != null) return int.tryParse(match.group(1)!);
  }
  return null;
}

String? _description(XmlElement? metadata) {
  final String? raw = _first(_all(metadata, 'description'));
  if (raw == null) return null;
  final String plain = TextUtils.stripHtml(raw);
  return plain.isEmpty ? null : plain;
}
