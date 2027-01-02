import 'package:myreader/features/library/domain/book_category.dart';
import 'package:myreader/features/library/domain/book_format.dart';
import 'package:myreader/features/library/domain/book_item.dart';
import 'package:myreader/features/library/domain/reading_mode.dart';
import 'package:myreader/features/library/domain/reading_progress.dart';

/// Converts [BookItem] values to and from plain JSON maps.
abstract final class BookMapper {
  static Map<String, dynamic> toMap(BookItem item) {
    return <String, dynamic>{
      'id': item.id,
      'title': item.title,
      'filePath': item.filePath,
      'fileName': item.fileName,
      'format': item.format.name,
      'category': item.category.name,
      'categoryEdited': item.categoryEdited,
      'author': item.author,
      'series': item.series,
      'year': item.year,
      'volume': item.volume,
      'publisher': item.publisher,
      'description': item.description,
      'genres': item.genres,
      'language': item.language,
      'coverPath': item.coverPath,
      'pageCount': item.pageCount,
      'readingMode': item.readingMode?.name,
      'addedAt': item.addedAt.toIso8601String(),
      'fileSize': item.fileSize,
      'progress': progressToMap(item.progress),
      'sourceName': item.sourceName,
      'sourceUrl': item.sourceUrl,
      'editedFields': item.editedFields,
      'groupOverride': item.groupOverride,
      'groupSeparated': item.groupSeparated,
    };
  }

  static BookItem fromMap(Map<String, dynamic> map) {
    return BookItem(
      id: _string(map['id']) ?? '',
      title: _string(map['title']) ?? 'Untitled',
      filePath: _string(map['filePath']) ?? '',
      fileName: _string(map['fileName']) ?? '',
      format: _format(map['format']),
      category: BookCategory.fromName(map['category'] as String?) ?? BookCategory.other,
      categoryEdited: map['categoryEdited'] == true,
      author: _string(map['author']),
      series: _string(map['series']),
      year: _int(map['year']),
      volume: _string(map['volume']),
      publisher: _string(map['publisher']),
      description: _string(map['description']),
      genres: _genres(map['genres']),
      language: _string(map['language']),
      coverPath: _string(map['coverPath']),
      pageCount: _int(map['pageCount']),
      readingMode: ReadingMode.fromName(map['readingMode'] as String?),
      addedAt: DateTime.tryParse(_string(map['addedAt']) ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
      fileSize: _int(map['fileSize']) ?? 0,
      progress: progressFromMap(map['progress']),
      sourceName: _string(map['sourceName']),
      sourceUrl: _string(map['sourceUrl']),
      editedFields: _genres(map['editedFields']),
      groupOverride: _string(map['groupOverride']),
      groupSeparated: map['groupSeparated'] == true,
    );
  }

  static Map<String, dynamic> progressToMap(ReadingProgress progress) {
    return <String, dynamic>{
      'page': progress.page,
      'total': progress.total,
      'scroll': progress.scroll,
      'lastReadAt': progress.lastReadAt?.toIso8601String(),
      'finished': progress.finished,
    };
  }

  static ReadingProgress progressFromMap(Object? raw) {
    if (raw is! Map) return ReadingProgress.none;
    return ReadingProgress(
      page: _int(raw['page']) ?? 0,
      total: _int(raw['total']) ?? 0,
      scroll: _double(raw['scroll']) ?? 0,
      lastReadAt: DateTime.tryParse(_string(raw['lastReadAt']) ?? ''),
      finished: raw['finished'] == true,
    );
  }

  static BookFormat _format(Object? raw) {
    final String name = raw is String ? raw : '';
    for (final BookFormat format in BookFormat.values) {
      if (format.name == name) return format;
    }
    return BookFormat.unknown;
  }

  static List<String> _genres(Object? raw) {
    if (raw is! List) return const <String>[];
    return raw.whereType<String>().toList();
  }

  static String? _string(Object? raw) {
    if (raw is! String) return null;
    final String value = raw.trim();
    return value.isEmpty ? null : value;
  }

  static int? _int(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  static double? _double(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw);
    return null;
  }
}
