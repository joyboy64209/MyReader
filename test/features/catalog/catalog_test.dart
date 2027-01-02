import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:myreader/core/errors/app_exception.dart';
import 'package:myreader/core/preferences/preferences_store.dart';
import 'package:myreader/features/catalog/data/catalog_downloader.dart';
import 'package:myreader/features/catalog/data/opds_client.dart';
import 'package:myreader/features/catalog/data/opds_parser.dart';
import 'package:myreader/features/catalog/domain/catalog_entry.dart';
import 'package:myreader/features/catalog/presentation/browse_screen.dart';
import 'package:myreader/features/catalog/presentation/catalog_providers.dart';
import 'package:myreader/features/library/domain/book_format.dart';

import '../../helpers/test_helpers.dart';

const String _base = 'https://example.org/opds';
const String _opdsXml = '''
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Test Catalog</title>
  <link rel="subsection" title="Popular" href="/opds/popular" type="application/atom+xml;profile=opds-catalog"/>
  <link rel="next" href="/opds?page=2"/>
  <entry>
    <id>urn:1</id>
    <title>Pride and Prejudice</title>
    <author><name>Jane Austen</name></author>
    <summary>A novel.</summary>
    <link rel="http://opds-spec.org/image" href="/cover.jpg"/>
    <link rel="http://opds-spec.org/acquisition" href="/books/pride.epub" type="application/epub+zip"/>
    <link rel="alternate" href="/books/pride"/>
  </entry>
</feed>
''';

void main() {
  test('OPDS parser reads entries, links, sections and format', _parserFeed);
  test('OPDS client fetches a feed through HTTP', _clientFeed);
  test('OPDS client maps bad addresses and server errors', _clientErrors);
  test('catalog sources add, select, remove and restore defaults', _sourcesFlow);
  test('catalog sources persist across containers', _sourcesPersist);
  test('catalog downloader fetches the book and cover', _downloaderFlow);
  testWidgets('browse screen shows a catalog entry and its source', _browseScreen);
}

void _parserFeed() {
  final OpdsFeed feed = OpdsParser.parse(_opdsXml, _base);
  final CatalogEntry entry = feed.entries.single;
  expect(feed.title, 'Test Catalog');
  expect(entry.title, 'Pride and Prejudice');
  expect(entry.author, 'Jane Austen');
  expect(entry.summary, 'A novel.');
  expect(entry.coverUrl, 'https://example.org/cover.jpg');
  expect(entry.downloadUrl, 'https://example.org/books/pride.epub');
  expect(entry.entryUrl, 'https://example.org/books/pride');
  expect(entry.format, BookFormat.epub);
  expect(feed.navigation.single.href, 'https://example.org/opds/popular');
  expect(feed.nextUrl, 'https://example.org/opds?page=2');
}

Future<void> _clientFeed() async {
  final MockClient mock = MockClient((http.Request request) async {
    return http.Response(_opdsXml, 200, headers: <String, String>{'content-type': 'application/atom+xml'});
  });
  final OpdsClient client = OpdsClient(client: mock);
  final OpdsFeed feed = await client.fetchFeed(_base);
  expect(feed.entries.single.title, 'Pride and Prejudice');
  expect(feed.nextUrl, 'https://example.org/opds?page=2');
  client.close();
}

Future<void> _clientErrors() async {
  final MockClient mock = MockClient((http.Request request) async => http.Response('nope', 503));
  final OpdsClient client = OpdsClient(client: mock);
  await expectLater(client.fetchFeed(_base), throwsA(isA<CatalogException>()));
  await expectLater(client.fetchFeed('not a url'), throwsA(isA<CatalogException>()));
  client.close();
}

void _sourcesFlow() {
  final FakePreferencesStore store = FakePreferencesStore();
  final ProviderContainer container = ProviderContainer(
    overrides: [preferencesStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  expect(container.read(catalogSourcesProvider).sources.length, 2);
  final CatalogSourcesNotifier notifier = container.read(catalogSourcesProvider.notifier);
  notifier.add('My Catalog', 'https://example.org/opds', 'Test source');
  expect(container.read(catalogSourcesProvider).selected?.name, 'My Catalog');
  expect(store.getString(catalogSourcesKey), isNotNull);
  notifier.select('gutenberg');
  expect(container.read(catalogSourcesProvider).selected?.id, 'gutenberg');
  notifier.remove('gutenberg');
  expect(container.read(catalogSourcesProvider).selected?.id, isNot('gutenberg'));
  notifier.restoreDefaults();
  expect(container.read(catalogSourcesProvider).sources.length, 2);
}

void _sourcesPersist() {
  final FakePreferencesStore store = FakePreferencesStore();
  final ProviderContainer first = ProviderContainer(
    overrides: [preferencesStoreProvider.overrideWithValue(store)],
  );
  first.read(catalogSourcesProvider.notifier).add('Saved', 'https://example.org/saved', '');
  first.dispose();
  final ProviderContainer second = ProviderContainer(
    overrides: [preferencesStoreProvider.overrideWithValue(store)],
  );
  addTearDown(second.dispose);
  expect(second.read(catalogSourcesProvider).sources.any((source) => source.name == 'Saved'), isTrue);
}

Future<void> _downloaderFlow() async {
  final MockClient mock = MockClient((http.Request request) async {
    if (request.url.path.endsWith('.epub')) {
      return http.Response.bytes(<int>[7, 7, 7, 7], 200, headers: <String, String>{'content-type': 'application/epub+zip'});
    }
    if (request.url.path.endsWith('.png')) return http.Response.bytes(<int>[1, 2, 3], 200);
    return http.Response('missing', 404);
  });
  final CatalogDownloader downloader = CatalogDownloader(client: mock);
  const CatalogEntry entry = CatalogEntry(
    id: '1',
    title: 'Pride',
    author: 'Jane',
    downloadUrl: 'https://example.org/books/pride.epub',
    coverUrl: 'https://example.org/cover.png',
    format: BookFormat.epub,
  );
  final CatalogFile file = await downloader.fetch(entry);
  expect(file.fileName, 'pride.epub');
  expect(file.bytes, <int>[7, 7, 7, 7]);
  expect(file.coverBytes, <int>[1, 2, 3]);
  await expectLater(downloader.fetch(const CatalogEntry(id: '2', title: 'No link', author: '')), throwsA(isA<CatalogException>()));
  downloader.close();
}

class _FakeOpdsClient extends OpdsClient {
  _FakeOpdsClient(this._feed);

  final OpdsFeed _feed;

  @override
  Future<OpdsFeed> fetchFeed(String url) async => _feed;
}

OpdsFeed _sampleFeed() {
  return const OpdsFeed(
    title: 'Test Catalog',
    entries: <CatalogEntry>[
      CatalogEntry(
        id: '1',
        title: 'Pride and Prejudice',
        author: 'Jane Austen',
        downloadUrl: 'https://example.org/books/pride.epub',
        format: BookFormat.epub,
      ),
    ],
  );
}

Future<void> _browseScreen(WidgetTester tester) async {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(FakePreferencesStore()),
      opdsClientProvider.overrideWithValue(_FakeOpdsClient(_sampleFeed())),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MaterialApp(home: BrowseScreen())),
  );
  await tester.pumpAndSettle();
  expect(find.text('Pride and Prejudice'), findsOneWidget);
  expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey<String>('catalog_1')));
  await tester.pumpAndSettle();
  expect(find.text('Source: Project Gutenberg'), findsOneWidget);
  expect(find.text('Download and add to library'), findsOneWidget);
}
