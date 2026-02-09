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
      case 'UNKNOWN_ERROR':
      default:
        return message ?? 'An unknown error occurred';
    }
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
