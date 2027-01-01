import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/core/formats/book_chapter.dart';
import 'package:myreader/core/formats/txt_document.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/notes/domain/book_annotation.dart';
import 'package:myreader/features/reader/domain/book_search.dart';

void main() {
  _txtTests();
  _searchTests();
  _annotationTests();
}

void _txtTests() {
  test('parses TXT into chapters and registers the format', () {
    final Uint8List bytes = Uint8List.fromList(utf8.encode('One.\n\nTwo.\n\nThree.'));
    final List<BookChapter> chapters = parseTxt(bytes);

    expect(BookFormat.fromFileName('story.txt'), BookFormat.txt);
    expect(BookFormat.txt.isEbook, isTrue);
    expect(chapters, hasLength(1));
    expect(chapters.first.blocks.map((TextBlock b) => b.text), <String>['One.', 'Two.', 'Three.']);
  });

  test('splits long TXT at paragraph boundaries', () {
    final String body = List<String>.generate(4, (int i) => 'Paragraph number $i with some words.').join('\n\n');
    final List<BookChapter> chapters = parseTxt(Uint8List.fromList(utf8.encode(body)), targetChars: 40);

    expect(chapters.length, greaterThan(1));
    expect(chapters.first.title, 'Chapter 1');
  });
}

void _searchTests() {
  test('search finds blocks and reports a jump fraction', () {
    const List<BookChapter> chapters = <BookChapter>[
      BookChapter(title: 'Start', blocks: <TextBlock>[TextBlock('The whale swam.'), TextBlock('Later the whale returned.')]),
    ];
    final List<SearchHit> hits = searchChapters(chapters, 'whale');

    expect(hits, hasLength(2));
    expect(hits.first.chapterIndex, 0);
    expect(hits.last.blockIndex, 1);
    expect(hits.last.fractionFor(chapters), 0.5);
    expect(searchChapters(chapters, '  '), isEmpty);
  });
}

void _annotationTests() {
  test('annotation survives a JSON round trip', () {
    final BookAnnotation note = BookAnnotation(
      id: 'a1',
      bookId: 'b1',
      kind: AnnotationKind.note,
      createdAt: DateTime(2025, 2, 3, 10, 30),
      quote: 'Selected words',
      note: 'My thought',
      chapterTitle: 'One',
      chapterIndex: 2,
      blockIndex: 3,
      fraction: 0.4,
    );
    final BookAnnotation copy = BookAnnotation.fromMap(note.toMap());

    expect(copy.id, 'a1');
    expect(copy.kind, AnnotationKind.note);
    expect(copy.quote, 'Selected words');
    expect(copy.note, 'My thought');
    expect(copy.chapterIndex, 2);
    expect(copy.fraction, 0.4);
  });

  test('unknown annotation kind falls back to bookmark', () {
    final BookAnnotation parsed = BookAnnotation.fromMap(<String, dynamic>{'id': 'x', 'kind': 'weird'});

    expect(parsed.kind, AnnotationKind.bookmark);
  });
}
