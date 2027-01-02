import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/library/data/in_memory_library_repository.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/presentation/library_providers.dart';
import 'package:myreader/features/metadata/domain/metadata_suggester.dart';
import 'package:myreader/features/metadata/domain/metadata_suggestion.dart';

import '../../helpers/test_helpers.dart';

void main() {
  test('file name suggests missing title, year and volume', _fileNameSuggestions);
  test('related library books fill missing metadata', _relatedSuggestions);
  test('existing and duplicate values are not suggested', _noDuplicateSuggestions);
  test('approved suggestions mark fields as edited', _applySuggestionsMarksEdited);
}

Map<String, String> _values(List<MetadataSuggestion> suggestions) {
  return <String, String>{for (final MetadataSuggestion s in suggestions) s.field: s.suggestedValue};
}

void _fileNameSuggestions() {
  final BookItem book = makeBook(title: 'Untitled', year: null, volume: null).copyWith(
    fileName: 'Dune_Vol_2_(1965).epub',
  );
  final List<MetadataSuggestion> suggestions = MetadataSuggester.suggest(book, <BookItem>[book]);
  final Map<String, String> values = _values(suggestions);
  expect(values['year'], '1965');
  expect(values['volume'], '2');
  expect(values['title'], 'Dune');
  expect(suggestions.every((MetadataSuggestion s) => s.source == 'File name'), isTrue);
}

void _relatedSuggestions() {
  final BookItem book = makeBook(title: 'Shared', author: null, series: null, year: null, volume: null);
  final BookItem related = makeBook(
    id: 'related',
    title: 'Shared',
    author: 'Jane Writer',
    series: 'Saga',
    volume: '3',
    year: 1999,
  ).copyWith(publisher: 'Pub House', language: 'en', description: 'A story.');
  final Map<String, String> values = _values(MetadataSuggester.suggest(book, <BookItem>[book, related]));
  expect(values['author'], 'Jane Writer');
  expect(values['series'], 'Saga');
  expect(values['volume'], '3');
  expect(values['year'], '1999');
  expect(values['publisher'], 'Pub House');
  expect(values['language'], 'en');
  expect(values['description'], 'A story.');
}

void _noDuplicateSuggestions() {
  final BookItem book = makeBook(title: 'Known', author: 'Jane Writer', year: 2000).copyWith(
    fileName: 'Known_(2000).epub',
  );
  final BookItem related = makeBook(id: 'related', title: 'Known', author: 'Jane Writer', year: 2000);
  expect(MetadataSuggester.suggest(book, <BookItem>[book, related, related]), isEmpty);
}

Future<void> _applySuggestionsMarksEdited() async {
  final BookItem book = makeBook(title: 'Dune', author: null);
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(FakePreferencesStore()),
      libraryRepositoryProvider.overrideWithValue(InMemoryLibraryRepository(<BookItem>[book])),
      libraryImporterProvider.overrideWithValue(dummyImporter()),
      importSourceProvider.overrideWithValue(FakeImportSource()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(libraryControllerProvider.future);
  final BookItem updated = book.copyWith(author: 'Frank Herbert');
  container.read(libraryControllerProvider.notifier).applySuggestions(updated, <String>['author']);
  final BookItem saved = container.read(libraryControllerProvider).value!.single;
  expect(saved.author, 'Frank Herbert');
  expect(saved.wasEdited('author'), isTrue);
  expect(saved.editedFields, contains('author'));
}
