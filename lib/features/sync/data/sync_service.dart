import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:myreader/features/library/data/book_mapper.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/library_repository.dart';
import 'package:myreader/features/notes/domain/annotation_repository.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';
import 'package:myreader/features/sync/data/webdav_client.dart';

/// Short result of one sync run.
class SyncResult {
  const SyncResult({required this.uploaded, required this.downloaded});

  final int uploaded;
  final int downloaded;

  String get message => 'Sync done: $uploaded uploaded, $downloaded downloaded.';
}

/// Syncs the library, book files, covers, progress, notes and bookmarks
/// through a WebDAV folder chosen by the user.
class SyncService {
  SyncService({
    required this.libraryRepository,
    required this.annotationRepository,
    required this.baseDirectory,
  });

  final LibraryRepository libraryRepository;
  final AnnotationRepository annotationRepository;
  final String baseDirectory;

  Future<SyncResult> sync({required String url, required String user, required String password}) async {
    if (url.trim().isEmpty) throw const FormatException('Add a WebDAV server URL first.');
    final WebDavClient client = WebDavClient(baseUrl: url.trim(), username: user, password: password);
    final _Counts counts = _Counts();
    try {
      await client.ensureCollection('files');
      await client.ensureCollection('covers');
      await _syncLibrary(client, counts);
      await _syncAnnotations(client);
      return SyncResult(uploaded: counts.uploaded, downloaded: counts.downloaded);
    } finally {
      client.close();
    }
  }

  Future<void> _syncLibrary(WebDavClient client, _Counts counts) async {
    final List<BookItem> local = await libraryRepository.loadAll();
    final List<BookItem> remote = _decodeLibrary(await client.get('library.json'));
    final List<BookItem> merged = _mergeItems(local, remote);
    for (final BookItem item in merged) {
      await _syncBookFile(client, item, counts);
      await _syncCover(client, item, counts);
    }
    await libraryRepository.replaceAll(merged);
    await client.put('library.json', utf8.encode(_encodeLibrary(merged)));
  }

  Future<void> _syncBookFile(WebDavClient client, BookItem item, _Counts counts) async {
    final File local = File(item.filePath);
    final String remote = 'files/${p.basename(item.filePath)}';
    if (await local.exists()) {
      if (!await client.exists(remote)) {
        await client.put(remote, await local.readAsBytes());
        counts.uploaded++;
      }
      return;
    }
    final List<int>? bytes = await client.get(remote);
    if (bytes == null) return;
    await local.parent.create(recursive: true);
    await local.writeAsBytes(bytes);
    counts.downloaded++;
  }

  Future<void> _syncCover(WebDavClient client, BookItem item, _Counts counts) async {
    final String? coverPath = item.coverPath;
    if (coverPath == null) return;
    final File local = File(coverPath);
    final String remote = 'covers/${p.basename(coverPath)}';
    if (await local.exists()) {
      if (!await client.exists(remote)) {
        await client.put(remote, await local.readAsBytes());
        counts.uploaded++;
      }
      return;
    }
    final List<int>? bytes = await client.get(remote);
    if (bytes == null) return;
    await local.parent.create(recursive: true);
    await local.writeAsBytes(bytes);
    counts.downloaded++;
  }

  Future<void> _syncAnnotations(WebDavClient client) async {
    final List<BookAnnotation> local = await annotationRepository.loadAll();
    final List<BookAnnotation> remote = _decodeAnnotations(await client.get('annotations.json'));
    final Map<String, BookAnnotation> merged = <String, BookAnnotation>{
      for (final BookAnnotation a in remote) a.id: a,
      for (final BookAnnotation a in local) a.id: a,
    };
    final List<BookAnnotation> all = merged.values.toList();
    await annotationRepository.replaceAll(all);
    await client.put('annotations.json', utf8.encode(_encodeAnnotations(all)));
  }

  List<BookItem> _mergeItems(List<BookItem> local, List<BookItem> remote) {
    final Map<String, BookItem> merged = <String, BookItem>{
      for (final BookItem item in local) item.id: item,
    };
    for (final BookItem remoteItem in remote) {
      final BookItem localized = _localized(remoteItem);
      final BookItem? mine = merged[localized.id];
      merged[localized.id] = mine == null ? localized : _newer(mine, localized);
    }
    return merged.values.toList();
  }

  BookItem _localized(BookItem item) {
    final String filePath = p.join(baseDirectory, 'files', p.basename(item.filePath));
    final String? coverPath = item.coverPath == null
        ? null
        : p.join(baseDirectory, 'covers', p.basename(item.coverPath!));
    return item.copyWith(filePath: filePath, coverPath: coverPath);
  }

  BookItem _newer(BookItem local, BookItem remote) {
    final DateTime? l = local.progress.lastReadAt;
    final DateTime? r = remote.progress.lastReadAt;
    final bool remoteWins = r != null && (l == null || r.isAfter(l));
    final BookItem base = remoteWins ? remote : local;
    final BookItem other = remoteWins ? local : remote;
    return base.copyWith(
      author: base.author ?? other.author,
      series: base.series ?? other.series,
      year: base.year ?? other.year,
      volume: base.volume ?? other.volume,
    );
  }

  List<BookItem> _decodeLibrary(List<int>? bytes) {
    if (bytes == null || bytes.isEmpty) return const <BookItem>[];
    try {
      final Object? decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map || decoded['items'] is! List) return const <BookItem>[];
      return <BookItem>[
        for (final Object? entry in decoded['items'] as List<dynamic>)
          if (entry is Map) BookMapper.fromMap(Map<String, dynamic>.from(entry)),
      ];
    } catch (_) {
      return const <BookItem>[];
    }
  }

  String _encodeLibrary(List<BookItem> items) {
    return jsonEncode(<String, dynamic>{
      'version': 1,
      'items': [for (final BookItem item in items) BookMapper.toMap(item)],
    });
  }

  List<BookAnnotation> _decodeAnnotations(List<int>? bytes) {
    if (bytes == null || bytes.isEmpty) return const <BookAnnotation>[];
    try {
      final Object? decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map || decoded['annotations'] is! List) return const <BookAnnotation>[];
      return <BookAnnotation>[
        for (final Object? entry in decoded['annotations'] as List<dynamic>)
          if (entry is Map) BookAnnotation.fromMap(Map<String, dynamic>.from(entry)),
      ];
    } catch (_) {
      return const <BookAnnotation>[];
    }
  }

  String _encodeAnnotations(List<BookAnnotation> items) {
    return jsonEncode(<String, dynamic>{
      'version': 1,
      'annotations': [for (final BookAnnotation a in items) a.toMap()],
    });
  }
}

class _Counts {
  int uploaded = 0;
  int downloaded = 0;
}
