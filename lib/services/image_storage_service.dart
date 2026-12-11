import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Persists leaf scan images inside the app's private documents folder so
/// temporary OS camera/picker caches never break saved scan history.
class ImageStorageService {
  /// Creates a storage service, optionally rooted at a test directory.
  ImageStorageService({Directory? rootDirectory})
      : _customRootDir = rootDirectory;

  static final ImageStorageService instance = ImageStorageService();

  static const String _folderName = 'scan_images';
  final Directory? _customRootDir;

  /// Creates and returns the private directory used for scan images.
  Future<Directory> _getImagesDirectory() async {
    final baseDir = _customRootDir ?? await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(baseDir.path, _folderName));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    return imagesDir;
  }

  /// Copies [sourceFile] into durable app storage under [scanId] and returns
  /// the new permanent path.
  Future<String> persistScanImage(File sourceFile, String scanId) async {
    final dir = await _getImagesDirectory();
    final ext = p.extension(sourceFile.path);
    final safeExt = ext.isNotEmpty ? ext : '.jpg';
    final destinationPath = p.join(dir.path, 'scan_$scanId$safeExt');
    final copied = await sourceFile.copy(destinationPath);
    return copied.path;
  }

  /// Deletes an image only if it lives inside the managed `scan_images` folder.
  Future<void> deleteScanImage(String imagePath) async {
    if (imagePath.isEmpty) return;
    try {
      final dir = await _getImagesDirectory();
      final normalizedTarget = p.normalize(imagePath);
      final normalizedDir = p.normalize(dir.path);
      if (!p.isWithin(normalizedDir, normalizedTarget)) return;

      final file = File(normalizedTarget);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup; DB state remains consistent even if file is gone.
    }
  }

  /// Removes the managed image folder when scan history is cleared.
  Future<void> clearAllImages() async {
    try {
      final dir = await _getImagesDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {
      // Ignore cleanup errors on missing directories.
    }
  }
}
