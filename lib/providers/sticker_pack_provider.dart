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
      // Validate animated/static consistency for WhatsApp
      final isGif = ImageUtils.isGif(filePath);
      final bool packHasAnimated = pack.stickers.isNotEmpty && pack.hasAnimatedStickers;
      final bool packHasStatic = pack.stickers.isNotEmpty && pack.stickers.any((s) => !s.isAnimated);

      // Block animated GIFs in static packs (they'd lose animation)
      if (isGif && packHasStatic) {
        _error = 'Cannot add animated sticker to a pack with static stickers. WhatsApp requires all stickers in a pack to be the same type.';
        _setLoading(false);
        return null;
      }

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

      // Update pack with new sticker
      final updatedPack = pack.copyWith(
        stickers: [...pack.stickers, sticker],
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
