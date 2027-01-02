// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'book_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BookItem {

 String get id; String get title; String get filePath; String get fileName; BookFormat get format; BookCategory get category; DateTime get addedAt; bool get categoryEdited; String? get author; String? get series; int? get year; String? get volume; String? get publisher; String? get description; List<String> get genres; String? get language; String? get coverPath; int? get pageCount; ReadingMode? get readingMode; int get fileSize; ReadingProgress get progress; String? get sourceName; String? get sourceUrl; List<String> get editedFields; String? get groupOverride; bool get groupSeparated;
/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookItemCopyWith<BookItem> get copyWith => _$BookItemCopyWithImpl<BookItem>(this as BookItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BookItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.filePath, _this.filePath) || other.filePath == _this.filePath)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&(identical(other.format, _this.format) || other.format == _this.format)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.addedAt, _this.addedAt) || other.addedAt == _this.addedAt)&&(identical(other.categoryEdited, _this.categoryEdited) || other.categoryEdited == _this.categoryEdited)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.series, _this.series) || other.series == _this.series)&&(identical(other.year, _this.year) || other.year == _this.year)&&(identical(other.volume, _this.volume) || other.volume == _this.volume)&&(identical(other.publisher, _this.publisher) || other.publisher == _this.publisher)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.genres, _this.genres)&&(identical(other.language, _this.language) || other.language == _this.language)&&(identical(other.coverPath, _this.coverPath) || other.coverPath == _this.coverPath)&&(identical(other.pageCount, _this.pageCount) || other.pageCount == _this.pageCount)&&(identical(other.readingMode, _this.readingMode) || other.readingMode == _this.readingMode)&&(identical(other.fileSize, _this.fileSize) || other.fileSize == _this.fileSize)&&(identical(other.progress, _this.progress) || other.progress == _this.progress)&&(identical(other.sourceName, _this.sourceName) || other.sourceName == _this.sourceName)&&(identical(other.sourceUrl, _this.sourceUrl) || other.sourceUrl == _this.sourceUrl)&&const DeepCollectionEquality().equals(other.editedFields, _this.editedFields)&&(identical(other.groupOverride, _this.groupOverride) || other.groupOverride == _this.groupOverride)&&(identical(other.groupSeparated, _this.groupSeparated) || other.groupSeparated == _this.groupSeparated));
}


@override
int get hashCode {
  final _this = this as BookItem;
  return Object.hashAll([runtimeType,_this.id,_this.title,_this.filePath,_this.fileName,_this.format,_this.category,_this.addedAt,_this.categoryEdited,_this.author,_this.series,_this.year,_this.volume,_this.publisher,_this.description,const DeepCollectionEquality().hash(_this.genres),_this.language,_this.coverPath,_this.pageCount,_this.readingMode,_this.fileSize,_this.progress,_this.sourceName,_this.sourceUrl,const DeepCollectionEquality().hash(_this.editedFields),_this.groupOverride,_this.groupSeparated]);
}

@override
String toString() {
  final _this = this as BookItem;
  return 'BookItem(id: ${_this.id}, title: ${_this.title}, filePath: ${_this.filePath}, fileName: ${_this.fileName}, format: ${_this.format}, category: ${_this.category}, addedAt: ${_this.addedAt}, categoryEdited: ${_this.categoryEdited}, author: ${_this.author}, series: ${_this.series}, year: ${_this.year}, volume: ${_this.volume}, publisher: ${_this.publisher}, description: ${_this.description}, genres: ${_this.genres}, language: ${_this.language}, coverPath: ${_this.coverPath}, pageCount: ${_this.pageCount}, readingMode: ${_this.readingMode}, fileSize: ${_this.fileSize}, progress: ${_this.progress}, sourceName: ${_this.sourceName}, sourceUrl: ${_this.sourceUrl}, editedFields: ${_this.editedFields}, groupOverride: ${_this.groupOverride}, groupSeparated: ${_this.groupSeparated})';
}


}

/// @nodoc
abstract mixin class $BookItemCopyWith<$Res>  {
  factory $BookItemCopyWith(BookItem value, $Res Function(BookItem) _then) = _$BookItemCopyWithImpl;
@useResult
$Res call({
 String id, String title, String filePath, String fileName, BookFormat format, BookCategory category, DateTime addedAt, bool categoryEdited, String? author, String? series, int? year, String? volume, String? publisher, String? description, List<String> genres, String? language, String? coverPath, int? pageCount, ReadingMode? readingMode, int fileSize, ReadingProgress progress, String? sourceName, String? sourceUrl, List<String> editedFields, String? groupOverride, bool groupSeparated
});


$ReadingProgressCopyWith<$Res> get progress;

}
/// @nodoc
class _$BookItemCopyWithImpl<$Res>
    implements $BookItemCopyWith<$Res> {
  _$BookItemCopyWithImpl(this._self, this._then);

  final BookItem _self;
  final $Res Function(BookItem) _then;

/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? filePath = null,Object? fileName = null,Object? format = null,Object? category = null,Object? addedAt = null,Object? categoryEdited = null,Object? author = freezed,Object? series = freezed,Object? year = freezed,Object? volume = freezed,Object? publisher = freezed,Object? description = freezed,Object? genres = null,Object? language = freezed,Object? coverPath = freezed,Object? pageCount = freezed,Object? readingMode = freezed,Object? fileSize = null,Object? progress = null,Object? sourceName = freezed,Object? sourceUrl = freezed,Object? editedFields = null,Object? groupOverride = freezed,Object? groupSeparated = null,}) {
  return _then(BookItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as BookFormat,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as BookCategory,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime,categoryEdited: null == categoryEdited ? _self.categoryEdited : categoryEdited // ignore: cast_nullable_to_non_nullable
as bool,author: freezed == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String?,series: freezed == series ? _self.series : series // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,volume: freezed == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as String?,publisher: freezed == publisher ? _self.publisher : publisher // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,genres: null == genres ? _self.genres : genres // ignore: cast_nullable_to_non_nullable
as List<String>,language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,coverPath: freezed == coverPath ? _self.coverPath : coverPath // ignore: cast_nullable_to_non_nullable
as String?,pageCount: freezed == pageCount ? _self.pageCount : pageCount // ignore: cast_nullable_to_non_nullable
as int?,readingMode: freezed == readingMode ? _self.readingMode : readingMode // ignore: cast_nullable_to_non_nullable
as ReadingMode?,fileSize: null == fileSize ? _self.fileSize : fileSize // ignore: cast_nullable_to_non_nullable
as int,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as ReadingProgress,sourceName: freezed == sourceName ? _self.sourceName : sourceName // ignore: cast_nullable_to_non_nullable
as String?,sourceUrl: freezed == sourceUrl ? _self.sourceUrl : sourceUrl // ignore: cast_nullable_to_non_nullable
as String?,editedFields: null == editedFields ? _self.editedFields : editedFields // ignore: cast_nullable_to_non_nullable
as List<String>,groupOverride: freezed == groupOverride ? _self.groupOverride : groupOverride // ignore: cast_nullable_to_non_nullable
as String?,groupSeparated: null == groupSeparated ? _self.groupSeparated : groupSeparated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReadingProgressCopyWith<$Res> get progress {
  
  return $ReadingProgressCopyWith<$Res>(_self.progress, (value) {
    return _then(_self.copyWith(progress: value));
  });
}
}


/// Adds pattern-matching-related methods to [BookItem].
extension BookItemPatterns on BookItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookItem value)  $default,){
final _that = this;
switch (_that) {
case _BookItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookItem value)?  $default,){
final _that = this;
switch (_that) {
case _BookItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String filePath,  String fileName,  BookFormat format,  BookCategory category,  DateTime addedAt,  bool categoryEdited,  String? author,  String? series,  int? year,  String? volume,  String? publisher,  String? description,  List<String> genres,  String? language,  String? coverPath,  int? pageCount,  ReadingMode? readingMode,  int fileSize,  ReadingProgress progress,  String? sourceName,  String? sourceUrl,  List<String> editedFields,  String? groupOverride,  bool groupSeparated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookItem() when $default != null:
return $default(_that.id,_that.title,_that.filePath,_that.fileName,_that.format,_that.category,_that.addedAt,_that.categoryEdited,_that.author,_that.series,_that.year,_that.volume,_that.publisher,_that.description,_that.genres,_that.language,_that.coverPath,_that.pageCount,_that.readingMode,_that.fileSize,_that.progress,_that.sourceName,_that.sourceUrl,_that.editedFields,_that.groupOverride,_that.groupSeparated);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String filePath,  String fileName,  BookFormat format,  BookCategory category,  DateTime addedAt,  bool categoryEdited,  String? author,  String? series,  int? year,  String? volume,  String? publisher,  String? description,  List<String> genres,  String? language,  String? coverPath,  int? pageCount,  ReadingMode? readingMode,  int fileSize,  ReadingProgress progress,  String? sourceName,  String? sourceUrl,  List<String> editedFields,  String? groupOverride,  bool groupSeparated)  $default,) {final _that = this;
switch (_that) {
case _BookItem():
return $default(_that.id,_that.title,_that.filePath,_that.fileName,_that.format,_that.category,_that.addedAt,_that.categoryEdited,_that.author,_that.series,_that.year,_that.volume,_that.publisher,_that.description,_that.genres,_that.language,_that.coverPath,_that.pageCount,_that.readingMode,_that.fileSize,_that.progress,_that.sourceName,_that.sourceUrl,_that.editedFields,_that.groupOverride,_that.groupSeparated);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String filePath,  String fileName,  BookFormat format,  BookCategory category,  DateTime addedAt,  bool categoryEdited,  String? author,  String? series,  int? year,  String? volume,  String? publisher,  String? description,  List<String> genres,  String? language,  String? coverPath,  int? pageCount,  ReadingMode? readingMode,  int fileSize,  ReadingProgress progress,  String? sourceName,  String? sourceUrl,  List<String> editedFields,  String? groupOverride,  bool groupSeparated)?  $default,) {final _that = this;
switch (_that) {
case _BookItem() when $default != null:
return $default(_that.id,_that.title,_that.filePath,_that.fileName,_that.format,_that.category,_that.addedAt,_that.categoryEdited,_that.author,_that.series,_that.year,_that.volume,_that.publisher,_that.description,_that.genres,_that.language,_that.coverPath,_that.pageCount,_that.readingMode,_that.fileSize,_that.progress,_that.sourceName,_that.sourceUrl,_that.editedFields,_that.groupOverride,_that.groupSeparated);case _:
  return null;

}
}

}

/// @nodoc


class _BookItem extends BookItem {
  const _BookItem({required this.id, required this.title, required this.filePath, required this.fileName, required this.format, required this.category, required this.addedAt, this.categoryEdited = false, this.author, this.series, this.year, this.volume, this.publisher, this.description,  List<String> genres = const <String>[], this.language, this.coverPath, this.pageCount, this.readingMode, this.fileSize = 0, this.progress = ReadingProgress.none, this.sourceName, this.sourceUrl,  List<String> editedFields = const <String>[], this.groupOverride, this.groupSeparated = false}): _genres = genres,_editedFields = editedFields,super._();
  

@override final  String id;
@override final  String title;
@override final  String filePath;
@override final  String fileName;
@override final  BookFormat format;
@override final  BookCategory category;
@override final  DateTime addedAt;
@override@JsonKey() final  bool categoryEdited;
@override final  String? author;
@override final  String? series;
@override final  int? year;
@override final  String? volume;
@override final  String? publisher;
@override final  String? description;
 final  List<String> _genres;
@override@JsonKey() List<String> get genres {
  if (_genres is EqualUnmodifiableListView) return _genres;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_genres);
}

@override final  String? language;
@override final  String? coverPath;
@override final  int? pageCount;
@override final  ReadingMode? readingMode;
@override@JsonKey() final  int fileSize;
@override@JsonKey() final  ReadingProgress progress;
@override final  String? sourceName;
@override final  String? sourceUrl;
 final  List<String> _editedFields;
@override@JsonKey() List<String> get editedFields {
  if (_editedFields is EqualUnmodifiableListView) return _editedFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_editedFields);
}

@override final  String? groupOverride;
@override@JsonKey() final  bool groupSeparated;

/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookItemCopyWith<_BookItem> get copyWith => __$BookItemCopyWithImpl<_BookItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookItem&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.filePath, filePath) || other.filePath == filePath)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.format, format) || other.format == format)&&(identical(other.category, category) || other.category == category)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt)&&(identical(other.categoryEdited, categoryEdited) || other.categoryEdited == categoryEdited)&&(identical(other.author, author) || other.author == author)&&(identical(other.series, series) || other.series == series)&&(identical(other.year, year) || other.year == year)&&(identical(other.volume, volume) || other.volume == volume)&&(identical(other.publisher, publisher) || other.publisher == publisher)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.genres, _genres)&&(identical(other.language, language) || other.language == language)&&(identical(other.coverPath, coverPath) || other.coverPath == coverPath)&&(identical(other.pageCount, pageCount) || other.pageCount == pageCount)&&(identical(other.readingMode, readingMode) || other.readingMode == readingMode)&&(identical(other.fileSize, fileSize) || other.fileSize == fileSize)&&(identical(other.progress, progress) || other.progress == progress)&&(identical(other.sourceName, sourceName) || other.sourceName == sourceName)&&(identical(other.sourceUrl, sourceUrl) || other.sourceUrl == sourceUrl)&&const DeepCollectionEquality().equals(other.editedFields, _editedFields)&&(identical(other.groupOverride, groupOverride) || other.groupOverride == groupOverride)&&(identical(other.groupSeparated, groupSeparated) || other.groupSeparated == groupSeparated));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,title,filePath,fileName,format,category,addedAt,categoryEdited,author,series,year,volume,publisher,description,const DeepCollectionEquality().hash(_genres),language,coverPath,pageCount,readingMode,fileSize,progress,sourceName,sourceUrl,const DeepCollectionEquality().hash(_editedFields),groupOverride,groupSeparated]);
}

@override
String toString() {
    return 'BookItem(id: $id, title: $title, filePath: $filePath, fileName: $fileName, format: $format, category: $category, addedAt: $addedAt, categoryEdited: $categoryEdited, author: $author, series: $series, year: $year, volume: $volume, publisher: $publisher, description: $description, genres: $genres, language: $language, coverPath: $coverPath, pageCount: $pageCount, readingMode: $readingMode, fileSize: $fileSize, progress: $progress, sourceName: $sourceName, sourceUrl: $sourceUrl, editedFields: $editedFields, groupOverride: $groupOverride, groupSeparated: $groupSeparated)';
}


}

/// @nodoc
abstract mixin class _$BookItemCopyWith<$Res> implements $BookItemCopyWith<$Res> {
  factory _$BookItemCopyWith(_BookItem value, $Res Function(_BookItem) _then) = __$BookItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String filePath, String fileName, BookFormat format, BookCategory category, DateTime addedAt, bool categoryEdited, String? author, String? series, int? year, String? volume, String? publisher, String? description, List<String> genres, String? language, String? coverPath, int? pageCount, ReadingMode? readingMode, int fileSize, ReadingProgress progress, String? sourceName, String? sourceUrl, List<String> editedFields, String? groupOverride, bool groupSeparated
});


@override $ReadingProgressCopyWith<$Res> get progress;

}
/// @nodoc
class __$BookItemCopyWithImpl<$Res>
    implements _$BookItemCopyWith<$Res> {
  __$BookItemCopyWithImpl(this._self, this._then);

  final _BookItem _self;
  final $Res Function(_BookItem) _then;

/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? filePath = null,Object? fileName = null,Object? format = null,Object? category = null,Object? addedAt = null,Object? categoryEdited = null,Object? author = freezed,Object? series = freezed,Object? year = freezed,Object? volume = freezed,Object? publisher = freezed,Object? description = freezed,Object? genres = null,Object? language = freezed,Object? coverPath = freezed,Object? pageCount = freezed,Object? readingMode = freezed,Object? fileSize = null,Object? progress = null,Object? sourceName = freezed,Object? sourceUrl = freezed,Object? editedFields = null,Object? groupOverride = freezed,Object? groupSeparated = null,}) {
  return _then(_BookItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as BookFormat,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as BookCategory,addedAt: null == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime,categoryEdited: null == categoryEdited ? _self.categoryEdited : categoryEdited // ignore: cast_nullable_to_non_nullable
as bool,author: freezed == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String?,series: freezed == series ? _self.series : series // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,volume: freezed == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as String?,publisher: freezed == publisher ? _self.publisher : publisher // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,genres: null == genres ? _self._genres : genres // ignore: cast_nullable_to_non_nullable
as List<String>,language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,coverPath: freezed == coverPath ? _self.coverPath : coverPath // ignore: cast_nullable_to_non_nullable
as String?,pageCount: freezed == pageCount ? _self.pageCount : pageCount // ignore: cast_nullable_to_non_nullable
as int?,readingMode: freezed == readingMode ? _self.readingMode : readingMode // ignore: cast_nullable_to_non_nullable
as ReadingMode?,fileSize: null == fileSize ? _self.fileSize : fileSize // ignore: cast_nullable_to_non_nullable
as int,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as ReadingProgress,sourceName: freezed == sourceName ? _self.sourceName : sourceName // ignore: cast_nullable_to_non_nullable
as String?,sourceUrl: freezed == sourceUrl ? _self.sourceUrl : sourceUrl // ignore: cast_nullable_to_non_nullable
as String?,editedFields: null == editedFields ? _self._editedFields : editedFields // ignore: cast_nullable_to_non_nullable
as List<String>,groupOverride: freezed == groupOverride ? _self.groupOverride : groupOverride // ignore: cast_nullable_to_non_nullable
as String?,groupSeparated: null == groupSeparated ? _self.groupSeparated : groupSeparated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of BookItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ReadingProgressCopyWith<$Res> get progress {
  
  return $ReadingProgressCopyWith<$Res>(_self.progress, (value) {
    return _then(_self.copyWith(progress: value));
  });
}
}

// dart format on
