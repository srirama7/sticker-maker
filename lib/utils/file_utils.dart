import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'constants.dart';

class FileUtils {
  FileUtils._();

  static Future<Directory> getAppDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return appDir;
  }

  static Future<Directory> getStickersDirectory() async {
    final appDir = await getAppDirectory();
    final stickersDir =
        Directory('${appDir.path}/${AppConstants.stickersDirectory}');
    if (!await stickersDir.exists()) {
      await stickersDir.create(recursive: true);
    }
    return stickersDir;
  }

  static Future<Directory> getPackDirectory(String packId) async {
    final stickersDir = await getStickersDirectory();
    final packDir = Directory('${stickersDir.path}/$packId');
    if (!await packDir.exists()) {
      await packDir.create(recursive: true);
    }
    return packDir;
  }

  static Future<Directory> getTempDirectory() async {
    final appDir = await getAppDirectory();
    final tempDir = Directory('${appDir.path}/${AppConstants.tempDirectory}');
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    return tempDir;
  }

  static Future<File> copyFile(String sourcePath, String destPath) async {
    final sourceFile = File(sourcePath);
    return await sourceFile.copy(destPath);
  }

  static Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<void> deleteDirectory(String path) async {
    final dir = Directory(path);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  static Future<bool> fileExists(String path) async {
    return await File(path).exists();
  }

  static Future<bool> directoryExists(String path) async {
    return await Directory(path).exists();
  }

  static Future<List<FileSystemEntity>> listDirectory(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) return [];
    return await dir.list().toList();
  }

  static String getFileName(String path) {
    return path.split(Platform.pathSeparator).last;
  }

  static String getFileNameWithoutExtension(String path) {
    final fileName = getFileName(path);
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot == -1) return fileName;
    return fileName.substring(0, lastDot);
  }

  static String getFileExtension(String path) {
    final fileName = getFileName(path);
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot == -1) return '';
    return fileName.substring(lastDot + 1).toLowerCase();
  }

  static Future<void> clearTempDirectory() async {
    final tempDir = await getTempDirectory();
    if (await tempDir.exists()) {
      await for (final entity in tempDir.list()) {
        await entity.delete(recursive: true);
      }
    }
  }

  static Future<int> getDirectorySize(String path) async {
    int totalSize = 0;
    final dir = Directory(path);
    if (!await dir.exists()) return 0;

    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        totalSize += await entity.length();
      }
    }
    return totalSize;
  }

  static String sanitizeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .toLowerCase();
  }

  static Future<String> generateUniqueFileName(
    String directory,
    String baseName,
    String extension,
  ) async {
    var fileName = '$baseName.$extension';
    var filePath = '$directory/$fileName';
    var counter = 1;

    while (await fileExists(filePath)) {
      fileName = '${baseName}_$counter.$extension';
      filePath = '$directory/$fileName';
      counter++;
    }

    return filePath;
  }
}
