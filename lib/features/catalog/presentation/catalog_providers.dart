import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/catalog/data/catalog_downloader.dart';
import 'package:myreader/features/catalog/data/opds_client.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';
import 'package:myreader/features/catalog/domain/catalog_source.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';

const String catalogSourcesKey = 'catalog_sources_v1';

/// Saved catalog sources and the selected one.
class CatalogSourcesState {
  const CatalogSourcesState({required this.sources, this.selectedId});

  final List<CatalogSource> sources;
  final String? selectedId;

  CatalogSource? get selected {
    if (sources.isEmpty) return null;
    for (final CatalogSource source in sources) {
      if (source.id == selectedId) return source;
    }
    return sources.first;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'selectedId': selectedId,
      'sources': <Map<String, dynamic>>[for (final CatalogSource s in sources) s.toJson()],
    };
  }
}

class CatalogSourcesNotifier extends Notifier<CatalogSourcesState> {
  @override
  CatalogSourcesState build() {
    final String? raw = ref.watch(preferencesStoreProvider).getString(catalogSourcesKey);
    return _decode(raw) ?? const CatalogSourcesState(sources: defaultCatalogSources, selectedId: 'gutenberg');
  }

  void select(String id) {
    state = CatalogSourcesState(sources: state.sources, selectedId: id);
    _save();
  }

  void add(String name, String url, String description) {
    final String id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    final CatalogSource source = CatalogSource(id: id, name: name.trim(), url: url.trim(), description: description.trim());
    state = CatalogSourcesState(sources: <CatalogSource>[...state.sources, source], selectedId: id);
    _save();
  }

  void remove(String id) {
    final List<CatalogSource> next = <CatalogSource>[for (final CatalogSource s in state.sources) if (s.id != id) s];
    final String? selected = state.selectedId == id ? (next.isEmpty ? null : next.first.id) : state.selectedId;
    state = CatalogSourcesState(sources: next, selectedId: selected);
    _save();
  }

  void restoreDefaults() {
    state = const CatalogSourcesState(sources: defaultCatalogSources, selectedId: 'gutenberg');
    _save();
  }

  CatalogSourcesState? _decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final List<CatalogSource> sources = <CatalogSource>[];
      final Object? rawList = decoded['sources'];
      if (rawList is List) {
        for (final Object? entry in rawList) {
          final CatalogSource? source = CatalogSource.fromJson(entry);
          if (source != null) sources.add(source);
        }
      }
      return CatalogSourcesState(sources: sources, selectedId: decoded['selectedId'] as String?);
    } catch (_) {
      return null;
    }
  }

  void _save() {
    try {
      ref.read(preferencesStoreProvider).setString(catalogSourcesKey, jsonEncode(state.toJson()));
    } catch (_) {
      // The catalog list stays usable in memory when saving fails.
    }
  }
}

final catalogSourcesProvider =
    NotifierProvider<CatalogSourcesNotifier, CatalogSourcesState>(CatalogSourcesNotifier.new);

/// Overridden in tests if needed.
final opdsClientProvider = Provider<OpdsClient>((Ref ref) {
  final OpdsClient client = OpdsClient();
  ref.onDispose(client.close);
  return client;
});

final catalogDownloaderProvider = Provider<CatalogDownloader>((Ref ref) {
  final CatalogDownloader downloader = CatalogDownloader();
  ref.onDispose(downloader.close);
  return downloader;
});

/// One OPDS feed, loaded from [url].
final catalogFeedProvider = FutureProvider.autoDispose.family<OpdsFeed, String>((Ref ref, String url) {
  return ref.watch(opdsClientProvider).fetchFeed(url);
});

/// Downloads [entry] and adds it to the library after the user confirms.
Future<ImportSummary> downloadCatalogEntry(
  WidgetRef ref,
  CatalogSource source,
  CatalogEntry entry,
) async {
  final CatalogDownloader downloader = ref.read(catalogDownloaderProvider);
  final CatalogFile file = await downloader.fetch(entry);
  final String? sourceUrl = entry.entryUrl ?? entry.downloadUrl;
  return ref.read(libraryControllerProvider.notifier).importDownloadedFile(
        fileName: file.fileName,
        copyTo: (String dest) => File(dest).writeAsBytes(file.bytes, flush: true),
        sourceName: source.name,
        sourceUrl: sourceUrl,
        coverBytes: file.coverBytes,
      );
}
