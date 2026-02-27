import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/sticker.dart';
import '../models/sticker_pack.dart';
import '../services/storage_service.dart';
import '../services/image_converter_service.dart';
import '../services/gif_converter_service.dart';
import '../services/whatsapp_sticker_service.dart';
import '../utils/image_utils.dart';
import '../utils/file_utils.dart';

class StickerPackProvider extends ChangeNotifier {
  final StorageService _storageService;
  final ImageConverterService _imageConverter;
  final GifConverterService _gifConverter;
  final WhatsAppStickerService _whatsAppService;

  List<StickerPack> _packs = [];
  StickerPack? _currentPack;
  bool _isLoading = false;
  String? _error;
  double _conversionProgress = 0;

  final Uuid _uuid = const Uuid();

  StickerPackProvider({
    required StorageService storageService,
    required ImageConverterService imageConverter,
    required GifConverterService gifConverter,
    required WhatsAppStickerService whatsAppService,
  })  : _storageService = storageService,
        _imageConverter = imageConverter,
        _gifConverter = gifConverter,
        _whatsAppService = whatsAppService;

  List<StickerPack> get packs => _packs;
  StickerPack? get currentPack => _currentPack;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get conversionProgress => _conversionProgress;

  int get totalStickerCount => _packs.fold(0, (sum, pack) => sum + pack.stickerCount);

  Future<void> loadPacks() async {
    _setLoading(true);
    try {
      _packs = await _storageService.loadStickerPacks();
      _error = null;
    } catch (e) {
      _error = 'Failed to load sticker packs: $e';
    }
    _setLoading(false);
  }

  Future<StickerPack?> createPack({
    required String name,
    required String publisher,
    required String trayImagePath,
  }) async {
    _setLoading(true);
    try {
      final packId = _uuid.v4();

      // Create tray icon
      final trayIcon = await _imageConverter.createTrayIcon(
        trayImagePath,
        packId: packId,
      );

      if (trayIcon == null) {
        _error = 'Failed to create tray icon';
        _setLoading(false);
        return null;
      }

      final pack = StickerPack(
        identifier: packId,
        name: name,
        publisher: publisher,
        trayImageFile: trayIcon.filePath,
      );

      _packs.add(pack);
      await _storageService.saveStickerPacks(_packs);

      _currentPack = pack;
      _error = null;
      _setLoading(false);
      return pack;
    } catch (e) {
      _error = 'Failed to create pack: $e';
      _setLoading(false);
      return null;
    }
  }

  Future<bool> deletePack(String packId) async {
    _setLoading(true);
    try {
      await _storageService.deleteStickerPack(packId);
      _packs.removeWhere((p) => p.identifier == packId);

      if (_currentPack?.identifier == packId) {
        _currentPack = null;
      }

      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to delete pack: $e';
      _setLoading(false);
      return false;
    }
  }

  void selectPack(String packId) {
    try {
      _currentPack = _packs.firstWhere((p) => p.identifier == packId);
      notifyListeners();
    } catch (e) {
      _currentPack = null;
    }
  }

  Future<Sticker?> addStickerFromFile(
    String filePath, {
    String? packId,
  }) async {
    final targetPackId = packId ?? _currentPack?.identifier;
    if (targetPackId == null) {
      _error = 'No pack selected';
      notifyListeners();
      return null;
    }

    final pack = _packs.firstWhere((p) => p.identifier == targetPackId);
    if (pack.isFull) {
      _error = 'Pack is full (max ${StickerPack.maxStickers} stickers)';
      notifyListeners();
      return null;
    }

    _setLoading(true);
    _conversionProgress = 0;

    try {
      final isGif = ImageUtils.isGif(filePath);
      final bool packHasAnimated = pack.stickers.isNotEmpty && pack.hasAnimatedStickers;
      final bool packHasStatic = pack.stickers.isNotEmpty && pack.stickers.any((s) => !s.isAnimated);

      // Auto-convert: static image going into an animated pack
      final bool needsAnimatedConversion = !isGif && packHasAnimated;

      Sticker? sticker;

      if (isGif) {
        sticker = await _gifConverter.convertGifToAnimatedWebp(
          filePath,
          packId: targetPackId,
          onProgress: (progress) {
            _conversionProgress = progress;
            notifyListeners();
          },
        );
      } else if (ImageUtils.isImage(filePath)) {
        if (needsAnimatedConversion) {
          // Convert static image to single-frame animated WebP
          sticker = await _imageConverter.convertToAnimatedSticker(
            filePath,
            packId: targetPackId,
          );
        } else {
          sticker = await _imageConverter.convertToSticker(
            filePath,
            packId: targetPackId,
          );
        }
      } else {
        _error = 'Unsupported file format';
        _setLoading(false);
        return null;
      }

      if (sticker == null) {
        _error = 'Failed to convert image';
        _setLoading(false);
        return null;
      }

      // If adding a GIF to a pack that has existing static stickers,
      // re-convert all static stickers to animated format so WhatsApp
      // won't reject the pack for mixing types.
      var updatedStickers = [...pack.stickers];
      if (isGif && packHasStatic) {
        updatedStickers = await _convertStaticStickersToAnimated(
          updatedStickers,
          targetPackId,
        );
      }

      // Update pack with new sticker
      final updatedPack = pack.copyWith(
        stickers: [...updatedStickers, sticker],
      );

      // Update in list
      final index = _packs.indexWhere((p) => p.identifier == targetPackId);
      _packs[index] = updatedPack;
      _currentPack = updatedPack;

      // Save to storage
      await _storageService.saveStickerPacks(_packs);

      _error = null;
      _conversionProgress = 1;
      _setLoading(false);
      return sticker;
    } catch (e) {
      _error = 'Failed to add sticker: $e';
      _setLoading(false);
      return null;
    }
  }

  /// Re-converts all static stickers in a list to single-frame animated WebP
  /// so the pack is homogeneous for WhatsApp.
  Future<List<Sticker>> _convertStaticStickersToAnimated(
    List<Sticker> stickers,
    String packId,
  ) async {
    final result = <Sticker>[];
    for (final sticker in stickers) {
      if (!sticker.isAnimated) {
        // Use the existing file as source for re-conversion
        final sourcePath = sticker.filePath;
        final animatedSticker = await _imageConverter.convertToAnimatedSticker(
          sourcePath,
          packId: packId,
        );
        if (animatedSticker != null) {
          // Delete the old static file
          await FileUtils.deleteFile(sourcePath);
          // Preserve the original sticker's metadata but update file info
          result.add(sticker.copyWith(
            id: animatedSticker.id,
            filePath: animatedSticker.filePath,
            isAnimated: true,
            fileSize: animatedSticker.fileSize,
          ));
        } else {
          // If conversion fails, keep the original
          result.add(sticker);
        }
      } else {
        result.add(sticker);
      }
    }
    return result;
  }

  Future<bool> removeStickerFromPack(String stickerId, {String? packId}) async {
    final targetPackId = packId ?? _currentPack?.identifier;
    if (targetPackId == null) {
      _error = 'No pack selected';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      final pack = _packs.firstWhere((p) => p.identifier == targetPackId);

      // Find and delete the sticker file
      final stickerIndex = pack.stickers.indexWhere((s) => s.id == stickerId);
      if (stickerIndex >= 0) {
        final sticker = pack.stickers[stickerIndex];
        await FileUtils.deleteFile(sticker.filePath);
      }

      // Update pack
      final updatedStickers =
          pack.stickers.where((s) => s.id != stickerId).toList();
      final updatedPack = pack.copyWith(stickers: updatedStickers);

      // Update in list
      final index = _packs.indexWhere((p) => p.identifier == targetPackId);
      _packs[index] = updatedPack;
      _currentPack = updatedPack;

      // Save to storage
      await _storageService.saveStickerPacks(_packs);

      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to remove sticker: $e';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updatePackInfo({
    required String packId,
    String? name,
    String? publisher,
  }) async {
    _setLoading(true);
    try {
      final index = _packs.indexWhere((p) => p.identifier == packId);
      if (index < 0) {
        _error = 'Pack not found';
        _setLoading(false);
        return false;
      }

      final pack = _packs[index];
      final updatedPack = pack.copyWith(
        name: name ?? pack.name,
        publisher: publisher ?? pack.publisher,
      );

      _packs[index] = updatedPack;
      if (_currentPack?.identifier == packId) {
        _currentPack = updatedPack;
      }

      await _storageService.saveStickerPacks(_packs);

      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to update pack: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Ensures all stickers in a pack are the same type (all animated or all static)
  /// before sending to WhatsApp. If the pack has mixed types, converts static
  /// stickers to animated format.
  Future<void> ensurePackConsistency({required String packId}) async {
    final index = _packs.indexWhere((p) => p.identifier == packId);
    if (index < 0) return;

    final pack = _packs[index];
    if (pack.stickers.isEmpty) return;

    final hasAnimated = pack.stickers.any((s) => s.isAnimated);
    final hasStatic = pack.stickers.any((s) => !s.isAnimated);

    // If pack has mixed types, convert static stickers to animated
    if (hasAnimated && hasStatic) {
      _setLoading(true);
      try {
        final convertedStickers = await _convertStaticStickersToAnimated(
          pack.stickers,
          packId,
        );
        final updatedPack = pack.copyWith(stickers: convertedStickers);
        _packs[index] = updatedPack;
        _currentPack = updatedPack;
        await _storageService.saveStickerPacks(_packs);
      } catch (e) {
        debugPrint('Failed to ensure pack consistency: $e');
      }
      _setLoading(false);
    }
  }

  Future<AddToWhatsAppResult> addCurrentPackToWhatsApp({
    bool useWhatsAppBusiness = false,
  }) async {
    if (_currentPack == null) {
      return AddToWhatsAppResult(
        success: false,
        error: 'No pack selected',
      );
    }

    _setLoading(true);
    try {
      final result = await _whatsAppService.addStickerPackToWhatsApp(
        _currentPack!,
        useWhatsAppBusiness: useWhatsAppBusiness,
      );
      _setLoading(false);
      return result;
    } catch (e) {
      _setLoading(false);
      return AddToWhatsAppResult(
        success: false,
        error: 'Failed to add to WhatsApp: $e',
      );
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
