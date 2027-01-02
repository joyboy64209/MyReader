import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';

/// A downloaded book file and its optional cover image.
class CatalogFile {
  const CatalogFile({required this.fileName, required this.bytes, this.coverBytes});

  final String fileName;
  final Uint8List bytes;
  final Uint8List? coverBytes;
}

/// Downloads one catalog entry into memory. The user starts every download.
class CatalogDownloader {
  CatalogDownloader({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<CatalogFile> fetch(CatalogEntry entry) async {
    final String? url = entry.downloadUrl;
    if (url == null || url.trim().isEmpty) {
      throw const CatalogException('This entry has no download link.');
    }
    try {
      final http.Response response = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CatalogException('Download failed with error ${response.statusCode}.');
      }
      final String fileName = _fileName(entry, url, response.headers['content-type'] ?? '');
      final Uint8List? cover = await _cover(entry.coverUrl);
      return CatalogFile(fileName: fileName, bytes: response.bodyBytes, coverBytes: cover);
    } on SocketException {
      throw const CatalogException('You are offline, or the download server cannot be reached.');
    } on TimeoutException {
      throw const CatalogException('The download took too long. Try again.');
    } on http.ClientException {
      throw const CatalogException('You are offline, or the download server cannot be reached.');
    }
  }

  Future<Uint8List?> _cover(String? url) async {
    if (url == null || url.trim().isEmpty) return null;
    try {
      final http.Response response = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
      return response.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  String _fileName(CatalogEntry entry, String url, String contentType) {
    final Uri? uri = Uri.tryParse(url);
    String name = uri == null || uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    name = name.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_').trim();
    if (name.isEmpty) name = entry.title.trim().isEmpty ? 'catalog_book' : entry.title.trim();
    if (!name.contains('.')) name = '$name${_extension(entry, contentType)}';
    return name;
  }

  String _extension(CatalogEntry entry, String contentType) {
    final List<String> exts = entry.format.extensions;
    if (exts.isNotEmpty) return '.${exts.first}';
    final String type = contentType.toLowerCase();
    if (type.contains('epub')) return '.epub';
    if (type.contains('pdf')) return '.pdf';
    if (type.contains('plain')) return '.txt';
    if (type.contains('mobi')) return '.mobi';
    if (type.contains('zip')) return '.cbz';
    return '.bin';
  }

  void close() => _client.close();
}

/// File extension helper kept public for tests.
String catalogFileName(String url) => p.basename(Uri.tryParse(url)?.path ?? '');
