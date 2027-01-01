/// Kinds of saved reader notes.
enum AnnotationKind { bookmark, highlight, note }

/// A bookmark, highlight or note attached to a position in one book.
class BookAnnotation {
  const BookAnnotation({
    required this.id,
    required this.bookId,
    required this.kind,
    required this.createdAt,
    this.quote = '',
    this.note = '',
    this.chapterTitle = '',
    this.chapterIndex = 0,
    this.page = 0,
    this.blockIndex = 0,
    this.fraction = 0,
  });

  final String id;
  final String bookId;
  final AnnotationKind kind;
  final DateTime createdAt;

  /// Selected excerpt for highlights and notes.
  final String quote;

  /// User text for notes.
  final String note;

  final String chapterTitle;
  final int chapterIndex;
  final int page;

  /// Index of the text block inside the chapter, for jumping back.
  final int blockIndex;

  /// Scroll fraction inside the chapter, for jumping back.
  final double fraction;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'bookId': bookId,
      'kind': kind.name,
      'createdAt': createdAt.toIso8601String(),
      'quote': quote,
      'note': note,
      'chapterTitle': chapterTitle,
      'chapterIndex': chapterIndex,
      'page': page,
      'blockIndex': blockIndex,
      'fraction': fraction,
    };
  }

  static BookAnnotation fromMap(Map<String, dynamic> map) {
    return BookAnnotation(
      id: _string(map['id']),
      bookId: _string(map['bookId']),
      kind: _kind(map['kind']),
      createdAt: DateTime.tryParse(_string(map['createdAt'])) ?? DateTime.fromMillisecondsSinceEpoch(0),
      quote: _string(map['quote']),
      note: _string(map['note']),
      chapterTitle: _string(map['chapterTitle']),
      chapterIndex: _int(map['chapterIndex']),
      page: _int(map['page']),
      blockIndex: _int(map['blockIndex']),
      fraction: _double(map['fraction']),
    );
  }

  String get kindLabel {
    return switch (kind) {
      AnnotationKind.bookmark => 'Bookmark',
      AnnotationKind.highlight => 'Highlight',
      AnnotationKind.note => 'Note',
    };
  }

  static AnnotationKind _kind(Object? raw) {
    for (final AnnotationKind kind in AnnotationKind.values) {
      if (kind.name == raw) return kind;
    }
    return AnnotationKind.bookmark;
  }

  static String _string(Object? raw) => raw is String ? raw : '';

  static int _int(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  static double _double(Object? raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? 0;
    return 0;
  }
}
