/// Base exception for domain and data-layer errors shown in the UI.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// Error raised by local persistence (library file, preferences) failures.
final class StorageException extends AppException {
  const StorageException(super.message, {super.cause});
}

/// Error raised when a picked file cannot be imported into the library.
final class ImportException extends AppException {
  const ImportException(super.message, {super.cause});
}

/// Error raised when a book is in a format this app cannot open yet.
final class UnsupportedBookException extends AppException {
  const UnsupportedBookException(super.message, {super.cause});
}

/// Error raised when a book file cannot be decoded or read.
final class BookReadException extends AppException {
  const BookReadException(super.message, {super.cause});
}

/// Error raised when a catalog source or download fails.
final class CatalogException extends AppException {
  const CatalogException(super.message, {super.cause});
}
