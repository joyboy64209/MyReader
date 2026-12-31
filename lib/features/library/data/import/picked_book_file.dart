/// A file chosen by the user through the system picker.
class PickedBookFile {
  const PickedBookFile({required this.name, required this.copyTo});

  /// Display name, including the extension.
  final String name;

  /// Copies the picked document to a local path inside the app folder.
  final Future<void> Function(String destPath) copyTo;
}

/// Source of user-picked book files and folders.
abstract interface class ImportSource {
  /// Lets the user pick one or more book files. Returns an empty list on cancel.
  Future<List<PickedBookFile>> pickFiles();

  /// Lets the user pick a folder and returns the supported books inside it.
  Future<List<PickedBookFile>> pickFolder();
}
