import 'package:flutter_test/flutter_test.dart';

import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/category_detector.dart';
import 'package:myreader/features/library/domain/title_cleaner.dart';

void main() {
  _bookFormatTests();
  _detectCategoryTests();
  _titleCleanerTests();
}

void _bookFormatTests() {
  test('detects known formats by extension, case-insensitively', () {
    expect(BookFormat.fromFileName('Book.EPUB'), BookFormat.epub);
    expect(BookFormat.fromFileName('story.fb2'), BookFormat.fb2);
    expect(BookFormat.fromFileName('novel.mobi'), BookFormat.mobi);
    expect(BookFormat.fromFileName('kindle.azw3'), BookFormat.azw3);
    expect(BookFormat.fromFileName('paper.pdf'), BookFormat.pdf);
    expect(BookFormat.fromFileName('scan.djvu'), BookFormat.djvu);
    expect(BookFormat.fromFileName('Vol 1.cbz'), BookFormat.cbz);
    expect(BookFormat.fromFileName('Vol 1.cbr'), BookFormat.cbr);
    expect(BookFormat.fromFileName('pack.zip'), BookFormat.zip);
    expect(BookFormat.fromFileName('pack.7z'), BookFormat.sevenZ);
    expect(BookFormat.fromFileName('readme.txt'), BookFormat.txt);
    expect(BookFormat.fromFileName('noextension'), BookFormat.unknown);
  });

  test('groups formats into ebooks, archives and readable formats', () {
    expect(BookFormat.epub.isEbook, isTrue);
    expect(BookFormat.cbz.isComicArchive, isTrue);
    expect(BookFormat.djvu.isReadable, isFalse);
    expect(BookFormat.pdf.isReadable, isTrue);
    expect(BookFormat.supportedExtensions, contains('cbz'));
  });
}

void _detectCategoryTests() {
  test('ebook formats and PDF/DJVU start as Books', () {
    for (final BookFormat format in <BookFormat>[BookFormat.epub, BookFormat.txt, BookFormat.fb2, BookFormat.mobi, BookFormat.azw3, BookFormat.pdf, BookFormat.djvu]) {
      expect(detectCategory(format: format), BookCategory.books, reason: format.name);
    }
  });

  test('comic archives default to Comics', () {
    expect(detectCategory(format: BookFormat.cbz), BookCategory.comics);
    expect(detectCategory(format: BookFormat.cbr, pathHint: 'Comics/Horimiya v01.cbr'), BookCategory.comics);
  });

  test('manga hints from ComicInfo, genre or folder name select Manga', () {
    expect(detectCategory(format: BookFormat.cbz, mangaHint: 'YesAndRightToLeft'), BookCategory.manga);
    expect(detectCategory(format: BookFormat.cbz, mangaHint: 'No'), BookCategory.comics);
    expect(detectCategory(format: BookFormat.cbz, genres: <String>['Manga', 'Action']), BookCategory.manga);
    expect(detectCategory(format: BookFormat.cbz, pathHint: 'Manga/Solo Leveling v01.cbz'), BookCategory.manga);
    expect(detectCategory(format: BookFormat.sevenZ, pathHint: 'Manhwa/Ch1.7z'), BookCategory.manga);
  });

  test('unknown formats fall back to Other', () {
    expect(detectCategory(format: BookFormat.unknown), BookCategory.other);
  });
}

void _titleCleanerTests() {
  test('cleans release-style names and extracts year and volume', () {
    const String name = 'Solo_Leveling_Vol_3_(2019)_(Digital)_(1r0n).cbz';
    expect(TitleCleaner.cleanTitle(name), 'Solo Leveling');
    expect(TitleCleaner.yearFrom(name), 2019);
    expect(TitleCleaner.volumeFrom(name), '3');
  });

  test('handles dotted v01 names and plain volume markers', () {
    expect(TitleCleaner.cleanTitle('One.Piece.v01.cbz'), 'One Piece');
    expect(TitleCleaner.volumeFrom('One.Piece.v01.cbz'), '01');
    expect(TitleCleaner.cleanTitle('Horimiya - Vol 1.cbz'), 'Horimiya');
    expect(TitleCleaner.cleanTitle('Dune.epub'), 'Dune');
    expect(TitleCleaner.yearFrom('Dune.epub'), isNull);
  });

  test('keeps the base name when nothing is left after cleaning', () {
    expect(TitleCleaner.cleanTitle('(2018).cbz'), '(2018)');
  });
}
