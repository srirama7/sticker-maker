import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/sticker_pack_provider.dart';
import 'providers/theme_provider.dart';
import 'services/storage_service.dart';
import 'services/image_converter_service.dart';
import 'services/gif_converter_service.dart';
import 'services/whatsapp_sticker_service.dart';
import 'services/permission_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  final storageService = StorageService();
  await storageService.init();

  final imageConverterService = ImageConverterService();
  final gifConverterService = GifConverterService();
  final whatsAppStickerService = WhatsAppStickerService(storageService);
  final permissionService = PermissionService();

  // Request permissions on Android
  await permissionService.requestStoragePermission();

  runApp(
    MultiProvider(
      providers: [
        // Theme Provider
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(storageService)..loadTheme(),
        ),
        // Sticker Pack Provider
        ChangeNotifierProvider(
          create: (_) => StickerPackProvider(
            storageService: storageService,
            imageConverter: imageConverterService,
            gifConverter: gifConverterService,
            whatsAppService: whatsAppStickerService,
          ),
        ),
      ],
      child: const StickerMakerApp(),
    ),
  );
}
