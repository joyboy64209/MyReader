import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import 'package:myreader/features/library/data/import/picked_book_file.dart';
import 'package:myreader/features/library/domain/book_format.dart';

/// Desktop and fallback picker used outside Android (for previews and tests).
class FilePickerImportSource implements ImportSource {
  const FilePickerImportSource();

  @override
  Future<List<PickedBookFile>> pickFiles() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: BookFormat.supportedExtensions,
    );
    return <PickedBookFile>[
      for (final PlatformFile file in files)
        if (BookFormat.fromFileName(file.name) != BookFormat.unknown)
          PickedBookFile(name: file.name, copyTo: (String dest) => file.xFile.saveTo(dest)),
    ];
  }

  @override
  Future<List<PickedBookFile>> pickFolder() async {
    final Uri? directory = await FilePicker.pickDirectory();
    if (directory == null || directory.scheme != 'file') return <PickedBookFile>[];
    final List<PickedBookFile> result = <PickedBookFile>[];
    await for (final FileSystemEntity entity in Directory(directory.toFilePath()).list(recursive: true)) {
      if (entity is! File) continue;
      final String name = p.basename(entity.path);
      if (BookFormat.fromFileName(name) == BookFormat.unknown) continue;
      result.add(PickedBookFile(name: name, copyTo: (String dest) => entity.copy(dest)));
    }
    return result;
  }
}
