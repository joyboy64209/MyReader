import 'package:saf/saf.dart';

import 'package:myreader/features/library/data/import/picked_book_file.dart';
import 'package:myreader/features/library/domain/book_format.dart';

/// Android implementation using the Storage Access Framework pickers.
/// No storage permissions are requested; chosen files are copied into the
/// app's own library folder right away.
class SafImportSource implements ImportSource {
  SafImportSource([Saf? saf]) : _saf = saf ?? Saf();

  final Saf _saf;

  @override
  Future<List<PickedBookFile>> pickFiles() async {
    final List<SafDocumentFile> documents = await _saf.pickFiles(
      mimeTypes: const <String>['*/*'],
    );
    return <PickedBookFile>[
      for (final SafDocumentFile document in documents)
        if (BookFormat.fromFileName(document.name) != BookFormat.unknown)
          _picked(document),
    ];
  }

  @override
  Future<List<PickedBookFile>> pickFolder() async {
    final SafDocumentFile? directory = await _saf.pickDirectory();
    if (directory == null) return <PickedBookFile>[];
    final List<PickedBookFile> result = <PickedBookFile>[];
    await for (final SafWalkEntry entry in _saf.walk(directory.uri)) {
      if (entry.file.isDir) continue;
      if (BookFormat.fromFileName(entry.file.name) == BookFormat.unknown) continue;
      result.add(_picked(entry.file));
    }
    return result;
  }

  PickedBookFile _picked(SafDocumentFile document) {
    return PickedBookFile(
      name: document.name,
      copyTo: (String destPath) => _saf.copyToLocalFile(document.uri, destPath),
    );
  }
}
