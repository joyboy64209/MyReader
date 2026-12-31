import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:myreader/core/formats/comic_archive.dart';
import 'package:myreader/core/formats/comic_info.dart';
import 'package:myreader/core/formats/cp1251.dart';
import 'package:myreader/core/formats/epub_package.dart';
import 'package:myreader/core/formats/fb2_document.dart';
import 'package:myreader/core/formats/mobi_document.dart';
import 'package:myreader/features/library/data/metadata/book_metadata_reader.dart';
import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_metadata.dart';
import 'package:myreader/features/library/domain/category_detector.dart';
import 'package:myreader/features/reader/data/ebook_content_loader.dart';

const String fb2Xml = '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink">
<description><title-info>
<genre>Science Fiction</genre>
<author><first-name>Mary</first-name><last-name>Writer</last-name></author>
<book-title>Star Shelf</book-title>
<annotation><p>A short note.</p></annotation>
<date value="2021-01-01">2021</date>
<coverpage><image l:href="#cover.jpg"/></coverpage>
<lang>en</lang>
<sequence name="Star Saga" number="4"/>
</title-info></description>
<body><title><p>Star Shelf</p></title>
<section><title><p>Chapter One</p></title><p>Hello world.</p><subtitle>Part</subtitle><p>More text.</p></section>
<section><title><p>Chapter Two</p></title><p>Second chapter.</p></section>
</body>
<binary id="cover.jpg" content-type="image/jpeg">/9j/2Q==</binary>
</FictionBook>''';

const String _epubOpf = '''<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
 <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
  <dc:title>The Golden Shelf</dc:title><dc:creator>Ada Reader</dc:creator><dc:date>2018-05-01</dc:date>
  <dc:publisher>Shelf Press</dc:publisher><dc:language>en</dc:language>
  <dc:subject>Fantasy</dc:subject>
  <dc:description>&lt;p&gt;A &lt;b&gt;golden&lt;/b&gt; tale.&lt;/p&gt;</dc:description>
  <meta name="calibre:series" content="Shelf Saga"/><meta name="calibre:series_index" content="2"/>
  <meta name="cover" content="cover-img"/>
 </metadata>
 <manifest>
  <item id="cover-img" href="images/cover.jpg" media-type="image/jpeg"/>
  <item id="ch1" href="text/ch1.xhtml" media-type="application/xhtml+xml"/>
  <item id="ch2" href="text/ch2.xhtml" media-type="application/xhtml+xml"/>
  <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
 </manifest>
 <spine><itemref idref="ch1"/><itemref idref="ch2"/></spine>
</package>''';

Uint8List buildEpub() {
  final Archive archive = Archive();
  void addText(String name, String text) => archive.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
  addText('mimetype', 'application/epub+zip');
  addText('META-INF/container.xml', '<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>');
  addText('OEBPS/content.opf', _epubOpf);
  archive.addFile(ArchiveFile.bytes('OEBPS/images/cover.jpg', <int>[0xFF, 0xD8, 0xFF, 0xD9]));
  addText('OEBPS/text/ch1.xhtml', '<html><body><h1>Chapter One</h1><p>First   paragraph.</p><div><p>Second paragraph.</p></div><ul><li>Item <em>one</em></li></ul></body></html>');
  addText('OEBPS/text/ch2.xhtml', '<html><body><h2>Chapter Two</h2><p>Last words.</p></body></html>');
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List buildCbz() {
  final Archive archive = Archive();
  archive.addFile(ArchiveFile.bytes('ComicInfo.xml', utf8.encode('<ComicInfo><Series>My Comic</Series><Title>Origin</Title><Number>3</Number><Writer>Sam Artist</Writer><Year>2020</Year><Genre>Action, Adventure</Genre><Tags>Superhero</Tags><Summary>A hero.</Summary><Manga>Yes</Manga></ComicInfo>')));
  archive.addFile(ArchiveFile.bytes('pages/10.png', <int>[1, 2, 3]));
  archive.addFile(ArchiveFile.bytes('pages/2.png', <int>[4, 5, 6]));
  archive.addFile(ArchiveFile.bytes('notes.txt', utf8.encode('ignore me')));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Directory _tempDirForTest() {
  final Directory dir = Directory.systemTemp.createTempSync('myreader_formats_test');
  addTearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });
  return dir;
}

void main() {
  _comicInfoTest();
  _comicArchiveTest();
  _cbzMetadataTest();
  _epubPackageTest();
  _epubChaptersTest();
  _brokenEpubTest();
  _fb2Test();
  _decoderTests();
}

void _comicInfoTest() {
  test('ComicInfo.parse reads series, number, writer, year, genres and manga flag', () {
    const String xml = '<ComicInfo><Series>Solo Leveling</Series><Number>3</Number><Volume>2</Volume><Writer>Chugong</Writer>'
        '<Penciller>Dubu</Penciller><Year>2019</Year><Genre>Action, Fantasy</Genre><Tags>Webtoon; Magic</Tags>'
        '<Summary>Hunters.</Summary><Manga>YesAndRightToLeft</Manga></ComicInfo>';
    final ComicInfo? info = ComicInfo.parse(xml);
    expect(info, isNotNull);
    expect(info!.series, 'Solo Leveling');
    expect(info.number, '3');
    expect(info.volume, '2');
    expect(info.writer, 'Chugong');
    expect(info.artist, 'Dubu');
    expect(info.year, 2019);
    expect(info.genres, <String>['Action', 'Fantasy', 'Webtoon', 'Magic']);
    expect(info.manga, 'YesAndRightToLeft');
    expect(ComicInfo.parse('<not-valid'), isNull);
    expect(ComicInfo.parse('<ComicInfo><Series> </Series></ComicInfo>'), isNull);
  });
}

void _comicArchiveTest() {
  test('ComicArchive lists image pages in natural order and reads ComicInfo', () async {
    final File file = File(p.join(_tempDirForTest().path, 'comic.cbz'));
    final Uint8List bytes = buildCbz();
    await file.writeAsBytes(bytes);

    final ComicArchive archive = await ComicArchive.open(file.path);
    addTearDown(archive.close);

    expect(archive.pages, <String>['pages/2.png', 'pages/10.png']);
    expect(archive.comicInfoXml, contains('My Comic'));
    expect(await archive.readPage(0), <int>[4, 5, 6]);
    expect(await archive.readPage(1), <int>[1, 2, 3]);
    expect(() => archive.readPage(5), throwsA(isA<Exception>()));
  });
}

void _cbzMetadataTest() {
  test('BookMetadataReader reads CBZ metadata, cover and page count', () async {
    final File file = File(p.join(_tempDirForTest().path, 'My Comic 003.cbz'));
    await file.writeAsBytes(buildCbz());

    final BookMetadata meta = await const BookMetadataReader().read(filePath: file.path, fileName: 'My Comic 003.cbz', format: BookFormat.cbz);

    expect(meta.title, 'My Comic');
    expect(meta.author, 'Sam Artist');
    expect(meta.volume, '#3');
    expect(meta.year, 2020);
    expect(meta.pageCount, 2);
    expect(meta.coverBytes, <int>[4, 5, 6]);
    expect(meta.genres, contains('Superhero'));
    expect(detectCategory(format: BookFormat.cbz, pathHint: file.path, genres: meta.genres, mangaHint: meta.mangaHint), BookCategory.manga);
  });
}

void _epubPackageTest() {
  test('parseEpubPackage reads OPF metadata, cover bytes and spine order', () {
    final EpubPackage package = parseEpubPackage(buildEpub());

    expect(package.title, 'The Golden Shelf');
    expect(package.author, 'Ada Reader');
    expect(package.series, 'Shelf Saga');
    expect(package.volume, '2');
    expect(package.year, 2018);
    expect(package.publisher, 'Shelf Press');
    expect(package.language, 'en');
    expect(package.genres, <String>['Fantasy']);
    expect(package.description, 'A golden tale.');
    expect(package.coverBytes, <int>[0xFF, 0xD8, 0xFF, 0xD9]);
    expect(package.chapters.map((EpubChapterRef c) => c.path), <String>['OEBPS/text/ch1.xhtml', 'OEBPS/text/ch2.xhtml']);
  });
}

void _epubChaptersTest() {
  test('loadEbookChapters converts EPUB XHTML into titled chapters', () async {
    final File file = File(p.join(_tempDirForTest().path, 'golden.epub'));
    await file.writeAsBytes(buildEpub());

    final List<dynamic> chapters = loadEbookChapters(file.path, 'epub');

    expect(chapters, hasLength(2));
    expect(chapters.first.title, 'Chapter One');
    expect(chapters.first.blocks.map((dynamic b) => b.text), <String>['Chapter One', 'First paragraph.', 'Second paragraph.', 'Item one']);
    expect(chapters.last.title, 'Chapter Two');
    expect(chapters.last.blocks.last.text, 'Last words.');
  });
}

void _brokenEpubTest() {
  test('BookMetadataReader falls back to the file name when EPUB is damaged', () async {
    final File file = File(p.join(_tempDirForTest().path, 'Broken Book (2019).epub'));
    await file.writeAsString('not an epub');

    final BookMetadata meta = await const BookMetadataReader().read(filePath: file.path, fileName: 'Broken Book (2019).epub', format: BookFormat.epub);

    expect(meta.title, 'Broken Book');
    expect(meta.year, 2019);
    expect(meta.pageCount, isNull);
  });
}

void _fb2Test() {
  test('parseFb2 reads metadata, cover bytes and sections as chapters', () {
    final Fb2Document document = parseFb2(Uint8List.fromList(utf8.encode(fb2Xml)));

    expect(document.title, 'Star Shelf');
    expect(document.author, 'Mary Writer');
    expect(document.series, 'Star Saga');
    expect(document.volume, '4');
    expect(document.year, 2021);
    expect(document.language, 'en');
    expect(document.genres, <String>['Science Fiction']);
    expect(document.description, 'A short note.');
    expect(document.coverBytes, isNotNull);
    expect(document.chapters, hasLength(2));
    expect(document.chapters.first.title, 'Chapter One');
    expect(document.chapters.first.blocks.map((dynamic b) => b.text), <String>['Hello world.', 'Part', 'More text.']);
  });
}

void _decoderTests() {
  test('decodeCp1251 converts Windows-1251 bytes to Cyrillic text', () {
    expect(decodeCp1251(<int>[0xCF, 0xF0, 0xE8, 0xE2, 0xE5, 0xF2]), 'Привет');
    expect(decodeCp1251(<int>[0x41, 0x42]), 'AB');
  });

  test('palmDocDecompress handles literals, spaces and back-references', () {
    expect(utf8.decode(palmDocDecompress(Uint8List.fromList(<int>[0x61, 0x62, 0x63]))), 'abc');
    expect(utf8.decode(palmDocDecompress(Uint8List.fromList(<int>[0xC1]))), ' A');
    expect(utf8.decode(palmDocDecompress(Uint8List.fromList(<int>[0x61, 0x62, 0x63, 0x80, 0x19, 0x58]))), 'abcabcaX');
    expect(utf8.decode(palmDocDecompress(Uint8List.fromList(<int>[0x05, 0x58, 0x59, 0x5A, 0x57, 0x56]))), 'XYZWV');
  });
}
