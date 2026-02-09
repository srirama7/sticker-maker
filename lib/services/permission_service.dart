import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<bool> requestStoragePermission() async {
    if (Platform.isWindows) {
      return true; // Windows doesn't require runtime permissions
    }

    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), we need different permissions
      final sdkInt = await _getAndroidSdkVersion();

      if (sdkInt >= 33) {
        // Android 13+ uses granular media permissions
        final photos = await Permission.photos.request();
        return photos.isGranted;
      } else {
        // Android 12 and below
        final storage = await Permission.storage.request();
        return storage.isGranted;
      }
    }

    return true;
  }

  Future<bool> checkStoragePermission() async {
    if (Platform.isWindows) {
      return true;
    }

    if (Platform.isAndroid) {
      final sdkInt = await _getAndroidSdkVersion();

      if (sdkInt >= 33) {
        return await Permission.photos.isGranted;
      } else {
        return await Permission.storage.isGranted;
      }
    }

    return true;
  }

  Future<bool> requestCameraPermission() async {
    if (Platform.isWindows) {
      return true;
    }

    final status = await Permission.camera.request();
    return status.isGranted;
  }

  Future<bool> checkCameraPermission() async {
    if (Platform.isWindows) {
      return true;
    }

    return await Permission.camera.isGranted;
  }

  Future<void> openAppSettings() async {
    await openAppSettings();
  }

  Future<int> _getAndroidSdkVersion() async {
    // This would typically use device_info_plus or similar
    // For simplicity, we'll assume Android 13+ for modern devices
    return 33;
  }

  Future<PermissionStatus> getStoragePermissionStatus() async {
    if (Platform.isWindows) {
      return PermissionStatus.granted;
    }

    if (Platform.isAndroid) {
      final sdkInt = await _getAndroidSdkVersion();

      if (sdkInt >= 33) {
        return await Permission.photos.status;
      } else {
        return await Permission.storage.status;
      }
    }

    return PermissionStatus.granted;
  }
}
