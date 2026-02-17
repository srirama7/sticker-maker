import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sticker_pack.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

class StorageService {
  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) await init();
  }

  // Sticker Pack Operations
  Future<List<StickerPack>> loadStickerPacks() async {
    await _ensureInitialized();
    final packsJson = _prefs.getString(AppConstants.stickerPacksKey);

    if (packsJson == null || packsJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = json.decode(packsJson);
      return decoded
          .map((packJson) => StickerPack.fromJson(packJson))
          .toList();
    } catch (e) {
      debugPrint('StorageService: Failed to load sticker packs: $e');
      return [];
    }
  }

  Future<void> saveStickerPacks(List<StickerPack> packs) async {
    await _ensureInitialized();
    final packsJson = json.encode(packs.map((p) => p.toJson()).toList());
    await _prefs.setString(AppConstants.stickerPacksKey, packsJson);
  }

  Future<void> saveStickerPack(StickerPack pack) async {
    final packs = await loadStickerPacks();
    final index = packs.indexWhere((p) => p.identifier == pack.identifier);

    if (index >= 0) {
      packs[index] = pack;
    } else {
      packs.add(pack);
    }

    await saveStickerPacks(packs);
  }

  Future<void> deleteStickerPack(String packId) async {
    final packs = await loadStickerPacks();
    packs.removeWhere((p) => p.identifier == packId);
    await saveStickerPacks(packs);

    // Also delete the pack directory
    final packDir = await FileUtils.getPackDirectory(packId);
    await FileUtils.deleteDirectory(packDir.path);
  }

  Future<StickerPack?> getStickerPack(String packId) async {
    final packs = await loadStickerPacks();
    try {
      return packs.firstWhere((p) => p.identifier == packId);
    } catch (e) {
      return null;
    }
  }

  // Create WhatsApp contents.json for a pack
  Future<void> createContentsJson(StickerPack pack) async {
    final packDir = await FileUtils.getPackDirectory(pack.identifier);
    final contentsFile = File('${packDir.path}/contents.json');
    final contentsJson = json.encode(pack.toWhatsAppJson());
    await contentsFile.writeAsString(contentsJson);
  }

  // Theme Preference
  Future<bool> isDarkMode() async {
    await _ensureInitialized();
    return _prefs.getBool(AppConstants.themeKey) ?? false;
  }

  Future<void> setDarkMode(bool isDark) async {
    await _ensureInitialized();
    await _prefs.setBool(AppConstants.themeKey, isDark);
  }

  // First Launch
  Future<bool> isFirstLaunch() async {
    await _ensureInitialized();
    return _prefs.getBool(AppConstants.firstLaunchKey) ?? true;
  }

  Future<void> setFirstLaunchComplete() async {
    await _ensureInitialized();
    await _prefs.setBool(AppConstants.firstLaunchKey, false);
  }

  // Utility Methods
  Future<void> clearAllData() async {
    await _ensureInitialized();
    await _prefs.clear();

    // Clear stickers directory
    final stickersDir = await FileUtils.getStickersDirectory();
    await FileUtils.deleteDirectory(stickersDir.path);

    // Clear temp directory
    await FileUtils.clearTempDirectory();
  }

  Future<int> getTotalStorageUsed() async {
    final stickersDir = await FileUtils.getStickersDirectory();
    return await FileUtils.getDirectorySize(stickersDir.path);
  }
}
