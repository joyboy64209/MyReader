import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:myreader/app.dart';
import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/book_importer.dart';
import 'package:myreader/features/library/data/json_library_repository.dart';
import 'package:myreader/features/library/data/metadata/book_metadata_reader.dart';
import 'package:myreader/features/library/domain/library_repository.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/notes/data/json_annotation_repository.dart';
import 'package:myreader/features/notes/domain/annotation_repository.dart';
import 'package:myreader/features/notes/presentation/annotation_providers.dart';
import 'package:myreader/features/sync/data/sync_service.dart';
import 'package:myreader/features/sync/presentation/sync_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final Directory appDirectory = await getApplicationDocumentsDirectory();
  final String baseDirectory = p.join(appDirectory.path, 'MyReader');
  final BookImporter importer = BookImporter(
    metadataReader: const BookMetadataReader(),
    filesDir: p.join(baseDirectory, 'files'),
    coversDir: p.join(baseDirectory, 'covers'),
  );
  final LibraryRepository library = JsonLibraryRepository(File(p.join(baseDirectory, 'library.json')));
  final AnnotationRepository annotations = JsonAnnotationRepository(File(p.join(baseDirectory, 'annotations.json')));
  final SyncService sync = SyncService(
    libraryRepository: library,
    annotationRepository: annotations,
    baseDirectory: baseDirectory,
  );
  runApp(
    ProviderScope(
      overrides: [
        preferencesStoreProvider.overrideWithValue(SharedPreferencesStore(preferences)),
        libraryRepositoryProvider.overrideWithValue(library),
        libraryImporterProvider.overrideWithValue(importer),
        annotationRepositoryProvider.overrideWithValue(annotations),
        syncServiceProvider.overrideWithValue(sync),
      ],
      child: const MyReaderApp(),
    ),
  );
}
