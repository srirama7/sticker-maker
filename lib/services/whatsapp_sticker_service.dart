import 'dart:io';
import 'package:flutter/services.dart';
import '../models/sticker_pack.dart';
import '../utils/constants.dart';
import 'storage_service.dart';

class WhatsAppStickerService {
  static const MethodChannel _channel =
      MethodChannel('com.srirama.stickermaker/whatsapp');

  final StorageService _storageService;

  WhatsAppStickerService(this._storageService);

  Future<bool> isWhatsAppInstalled() async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isWhatsAppInstalled');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isWhatsAppBusinessInstalled() async {
    if (!Platform.isAndroid) return false;

    try {
      final result =
          await _channel.invokeMethod<bool>('isWhatsAppBusinessInstalled');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<AddToWhatsAppResult> addStickerPackToWhatsApp(
    StickerPack pack, {
    bool useWhatsAppBusiness = false,
  }) async {
    if (!Platform.isAndroid) {
      return AddToWhatsAppResult(
        success: false,
        error: 'WhatsApp sticker packs can only be added on Android',
      );
    }

    if (!pack.isValid) {
      return AddToWhatsAppResult(
        success: false,
        error:
            'Pack must have at least ${StickerPack.minStickers} stickers to add to WhatsApp',
      );
    }

    try {
      // Pre-validate sticker files before sending to WhatsApp
      final validationError = await _validatePackFiles(pack);
      if (validationError != null) {
        return AddToWhatsAppResult(
          success: false,
          error: validationError,
        );
      }

      // Create contents.json for the pack
      await _storageService.createContentsJson(pack);

      final result = await _channel.invokeMethod<Map>('addStickerPackToWhatsApp', {
        'identifier': pack.identifier,
        'name': pack.name,
        'useWhatsAppBusiness': useWhatsAppBusiness,
      });

      if (result != null && result['success'] == true) {
        return AddToWhatsAppResult(success: true);
      } else {
        return AddToWhatsAppResult(
          success: false,
          error: result?['error'] ?? 'Unknown error occurred',
        );
      }
    } on PlatformException catch (e) {
      return AddToWhatsAppResult(
        success: false,
        error: _parseWhatsAppError(e.code, e.message),
      );
    } catch (e) {
      return AddToWhatsAppResult(
        success: false,
        error: 'Failed to add sticker pack: $e',
      );
    }
  }

  String _parseWhatsAppError(String code, String? message) {
    switch (code) {
      case 'PACK_ALREADY_ADDED':
        return 'This sticker pack is already added to WhatsApp';
      case 'WHATSAPP_NOT_INSTALLED':
        return 'WhatsApp is not installed on this device';
      case 'INVALID_PACK':
        return 'The sticker pack is invalid or corrupted';
      case 'USER_CANCELLED':
        return 'User cancelled the operation';
      case 'VALIDATION_ERROR':
        return 'WhatsApp rejected the sticker pack. '
            'Please remove all stickers and re-add them. '
            'Each sticker must be a valid 512x512 animated WebP under 500KB (or static WebP under 100KB).';
      case 'ACTIVITY_NOT_FOUND':
        return 'Could not open WhatsApp. Please make sure WhatsApp is installed and up to date.';
      case 'UNKNOWN_ERROR':
      default:
        return message ?? 'An unknown error occurred';
    }
  }

  /// Validates all sticker files exist and are within size limits before sending to WhatsApp.
  Future<String?> _validatePackFiles(StickerPack pack) async {
    // Check tray icon exists
    final trayFile = File(pack.trayImageFile);
    if (!await trayFile.exists()) {
      return 'Tray icon is missing. Please recreate the sticker pack.';
    }

    final traySize = await trayFile.length();
    if (traySize > 50 * 1024) {
      return 'Tray icon is too large (${_formatSize(traySize)}). Maximum is 50 KB.';
    }

    // Check each sticker
    for (int i = 0; i < pack.stickers.length; i++) {
      final sticker = pack.stickers[i];
      final stickerFile = File(sticker.filePath);

      if (!await stickerFile.exists()) {
        return 'Sticker ${i + 1} is missing from disk. Please remove it and add it again.';
      }

      final fileSize = await stickerFile.length();
      final maxSize = sticker.isAnimated
          ? AppConstants.maxAnimatedStickerSize
          : AppConstants.maxStaticStickerSize;

      if (fileSize > maxSize) {
        return 'Sticker ${i + 1} is too large (${_formatSize(fileSize)}). '
            'Maximum is ${_formatSize(maxSize)}.';
      }
    }

    return null;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<bool> isStickerPackAddedToWhatsApp(String packIdentifier) async {
    if (!Platform.isAndroid) return false;

    try {
      final result = await _channel.invokeMethod<bool>(
        'isStickerPackAdded',
        {'identifier': packIdentifier},
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  String getWhatsAppLimitationsMessage() {
    if (Platform.isWindows) {
      return 'WhatsApp Desktop does not support adding third-party sticker packs. '
          'You can export your stickers and use the Android app to add them to WhatsApp.';
    }
    return '';
  }

  bool get supportsWhatsAppIntegration => Platform.isAndroid;
}

class AddToWhatsAppResult {
  final bool success;
  final String? error;

  AddToWhatsAppResult({
    required this.success,
    this.error,
  });
}
