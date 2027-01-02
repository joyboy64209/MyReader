import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/sharing/presentation/book_share_sheet.dart';

import '../../helpers/test_helpers.dart';

void main() {
  test('share text contains title, author, source and link', _shareText);
  testWidgets('share sheet keeps the book file off by default', _shareSheetOff);
  testWidgets('share sheet disables the file option when the file is missing', _shareSheetMissing);
}

BookItem _sourceBook({String filePath = '/books/dune.epub'}) {
  return makeBook(title: 'Dune', author: 'Frank Herbert').copyWith(
    filePath: filePath,
    sourceName: 'Project Gutenberg',
    sourceUrl: 'https://example.org/dune',
  );
}

void _shareText() {
  final String text = buildBookShareText(_sourceBook());
  expect(text, contains('Dune'));
  expect(text, contains('by Frank Herbert'));
  expect(text, contains('Format: EPUB'));
  expect(text, contains('Source: Project Gutenberg'));
  expect(text, contains('https://example.org/dune'));
  expect(text, contains('Shared from MyReader'));
}

Future<void> _shareSheetOff(WidgetTester tester) async {
  final Directory dir = Directory.systemTemp.createTempSync('myreader_share_test');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  final File file = File('${dir.path}/Dune.epub')..writeAsStringSync('book');
  final BookItem book = _sourceBook(filePath: file.path);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: BookShareSheet(item: book))));
  expect(find.text('Share book'), findsOneWidget);
  expect(find.textContaining('Dune'), findsWidgets);
  CheckboxListTile tile = tester.widget(find.byType(CheckboxListTile));
  expect(tile.value, isFalse);
  expect(find.text('Off by default. The ebook file is only attached when you tick this.'), findsOneWidget);
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pump();
  tile = tester.widget(find.byType(CheckboxListTile));
  expect(tile.value, isTrue);
}

Future<void> _shareSheetMissing(WidgetTester tester) async {
  final BookItem book = _sourceBook(filePath: '/missing/Dune.epub');
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: BookShareSheet(item: book))));
  final CheckboxListTile tile = tester.widget(find.byType(CheckboxListTile));
  expect(tile.onChanged, isNull);
  expect(find.text('The book file is not available on this device.'), findsOneWidget);
}
