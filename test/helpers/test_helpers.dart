import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/auth/data/auth_repository.dart';
import 'package:myreader/features/auth/data/email_otp_service.dart';
import 'package:myreader/features/auth/domain/user_profile.dart';
import 'package:myreader/features/library/data/book_importer.dart';
import 'package:myreader/features/library/data/import/picked_book_file.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/data/metadata/book_metadata_reader.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/library/presentation/library_screen.dart';
import 'package:myreader/features/notes/data/in_memory_annotation_repository.dart';
import 'package:myreader/features/notes/presentation/annotation_providers.dart';
import 'package:myreader/features/sync/data/sync_service.dart';
import 'package:myreader/features/sync/presentation/sync_providers.dart';

/// In-memory preferences store for tests.
class FakePreferencesStore implements PreferencesStore {
  FakePreferencesStore([Map<String, Object>? initial]) : _values = <String, Object>{...?initial};

  final Map<String, Object> _values;

  Object? raw(String key) => _values[key];

  @override
  String? getString(String key) => _values[key] as String?;

  @override
  Future<bool> setString(String key, String value) async {
    _values[key] = value;
    return true;
  }

  @override
  bool? getBool(String key) => _values[key] as bool?;

  @override
  Future<bool> setBool(String key, bool value) async {
    _values[key] = value;
    return true;
  }
}

/// Preferences with a remembered local profile, as after a normal sign-in.
FakePreferencesStore rememberedPrefs() {
  return FakePreferencesStore(<String, Object>{
    authProfileKey: jsonEncode(const UserProfile(username: 'reader', email: 'reader@example.com').toJson()),
    authRememberedKey: true,
  });
}

/// Email sender that records codes instead of calling EmailJS.
class FakeEmailOtpService implements EmailOtpService {
  final List<({String email, String code})> sent = <({String email, String code})>[];
  String? error;

  @override
  Future<String?> sendCode({required String email, required String code, required int minutes}) async {
    if (error != null) return error;
    sent.add((email: email, code: code));
    return null;
  }
}

/// Import source that returns the given files without opening a picker.
class FakeImportSource implements ImportSource {
  FakeImportSource([this.files = const <PickedBookFile>[]]);

  final List<PickedBookFile> files;

  @override
  Future<List<PickedBookFile>> pickFiles() async => files;

  @override
  Future<List<PickedBookFile>> pickFolder() async => files;
}

/// Builds a [BookItem] with sensible defaults for tests.
BookItem makeBook({
  String? id,
  String title = 'Test Book',
  BookFormat format = BookFormat.epub,
  BookCategory category = BookCategory.books,
  String? author = 'Jane Writer',
  String? series,
  int? year,
  String? volume,
  ReadingProgress progress = ReadingProgress.none,
}) {
  final String bookId = id ?? title.toLowerCase().replaceAll(' ', '_');
  final String ext = format.extensions.isEmpty ? 'bin' : format.extensions.first;
  return BookItem(
    id: bookId,
    title: title,
    filePath: '/books/$bookId.$ext',
    fileName: '$title.$ext',
    format: format,
    category: category,
    addedAt: DateTime(2024, 3, 1),
    author: author,
    series: series,
    year: year,
    volume: volume,
    progress: progress,
  );
}

/// Creates an importer pointed at throwaway folders (no file writes in UI tests).
BookImporter dummyImporter() {
  return BookImporter(
    metadataReader: const BookMetadataReader(),
    filesDir: 'unused/files',
    coversDir: 'unused/covers',
  );
}

/// Sync service pointed at in-memory stores, for tests.
SyncService dummySyncService() {
  return SyncService(
    libraryRepository: InMemoryLibraryRepository(),
    annotationRepository: InMemoryAnnotationRepository(),
    baseDirectory: 'unused',
  );
}

/// Pumps the library screen with in-memory providers and returns the container.
Future<ProviderContainer> pumpLibraryScreen(
  WidgetTester tester, {
  List<BookItem> items = const <BookItem>[],
  FakePreferencesStore? preferences,
  InMemoryLibraryRepository? repository,
}) async {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(preferences ?? FakePreferencesStore()),
      libraryRepositoryProvider.overrideWithValue(repository ?? InMemoryLibraryRepository(items)),
      libraryImporterProvider.overrideWithValue(dummyImporter()),
      importSourceProvider.overrideWithValue(FakeImportSource()),
      annotationRepositoryProvider.overrideWithValue(InMemoryAnnotationRepository()),
      syncServiceProvider.overrideWithValue(dummySyncService()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: LibraryScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
