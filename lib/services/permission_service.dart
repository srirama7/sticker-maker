import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<bool> requestStoragePermission() async {
    if (Platform.isWindows) {
      return true; // Windows doesn't require runtime permissions
    }

    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), we need different permissions
      final sdkInt = await _getAndroidSdkVersion();
      PermissionStatus status;

      if (sdkInt >= 33) {
        // Android 13+ uses granular media permissions
        status = await Permission.photos.request();
      } else {
        // Android 12 and below
        status = await Permission.storage.request();
      }

      if (status.isPermanentlyDenied) {
        debugPrint('PermissionService: Storage permission permanently denied');
      }
      return status.isGranted;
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

  Future<void> launchAppSettings() async {
    await openAppSettings();
  }

  Future<int> _getAndroidSdkVersion() async {
    try {
      // Query the Android SDK version via method channel
      const channel = MethodChannel('com.srirama.stickermaker/device_info');
      final sdkInt = await channel.invokeMethod<int>('getSdkVersion');
      return sdkInt ?? 33;
    } catch (e) {
      debugPrint('PermissionService: Failed to get SDK version: $e, defaulting to 33');
      return 33;
    }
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
