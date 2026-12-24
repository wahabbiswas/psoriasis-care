import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class MediaStorageService {
  static final MediaStorageService instance = MediaStorageService._internal();
  MediaStorageService._internal();

  static const Uuid _uuid = Uuid();

  Future<String> saveImagePermanently(
    String sourcePath, {
    required String subfolder,
  }) async {
    final appDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(appDir.path, subfolder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final extRaw = p.extension(sourcePath).toLowerCase();
    final ext = (extRaw.isEmpty || extRaw.length > 5) ? '.jpg' : extRaw;
    final fileName = '${_uuid.v4()}$ext';
    final destinationPath = p.join(targetDir.path, fileName);

    final copied = await File(sourcePath).copy(destinationPath);
    return copied.path;
  }

  Future<void> deleteFileIfExists(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors for missing or already-removed files.
    }
  }
}
