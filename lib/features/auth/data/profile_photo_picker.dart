import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Lets the user choose a profile picture from the gallery.
abstract interface class ProfilePhotoPicker {
  /// Returns the saved path of the picked picture, or null when cancelled.
  Future<String?> pick();
}

class GalleryProfilePhotoPicker implements ProfilePhotoPicker {
  const GalleryProfilePhotoPicker();

  @override
  Future<String?> pick() async {
    final XFile? picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory folder = Directory(p.join(documents.path, 'MyReader', 'profile'));
    await folder.create(recursive: true);
    final String extension = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
    final String destination = p.join(folder.path, 'avatar$extension');
    await File(picked.path).copy(destination);
    return destination;
  }
}

final profilePhotoPickerProvider = Provider<ProfilePhotoPicker>((ref) {
  return const GalleryProfilePhotoPicker();
});
