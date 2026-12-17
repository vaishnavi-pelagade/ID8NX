import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Keeps shop-front photos in the app's own documents folder.
///
/// The image picker hands back a file in a cache directory that the OS may
/// clear at any time. So every photo is copied in here before its visit is
/// saved, and only the file name is stored on the visit.
class PhotoStore {
  PhotoStore._(this._directory);

  static const String _folderName = 'visit_photos';

  static Future<PhotoStore> open() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/$_folderName');
    if (!directory.existsSync()) await directory.create(recursive: true);
    return PhotoStore._(directory);
  }

  final Directory _directory;

  /// Copies the file at [sourcePath] into the store. Returns its file name.
  Future<String> import(String sourcePath) async {
    final extension = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    final fileName = '${const Uuid().v4()}.$extension';
    await File(sourcePath).copy('${_directory.path}/$fileName');
    return fileName;
  }

  /// The photo saved as [fileName], or null if it is missing.
  File? resolve(String? fileName) {
    if (fileName == null) return null;
    final file = File('${_directory.path}/$fileName');
    return file.existsSync() ? file : null;
  }

  Future<void> delete(String fileName) async {
    final file = resolve(fileName);
    if (file != null) await file.delete();
  }
}
