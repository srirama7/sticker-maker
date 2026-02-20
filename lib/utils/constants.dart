import 'package:flutter/material.dart';

class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Sticker Maker';
  static const String appVersion = '1.3.0';
  static const String githubUrl = 'https://github.com/srirama7/sticker-maker';
  static const String downloadUrl = 'https://github.com/srirama7/sticker-maker/releases/latest/download/app-release.apk';

  // WhatsApp Sticker Specifications
  static const int stickerWidth = 512;
  static const int stickerHeight = 512;
  static const int trayIconWidth = 96;
  static const int trayIconHeight = 96;
  static const int maxStaticStickerSize = 100 * 1024; // 100 KB
  static const int maxAnimatedStickerSize = 500 * 1024; // 500 KB
  static const int maxAnimationDurationMs = 3000; // 3 seconds
  static const int minStickersPerPack = 3;
  static const int maxStickersPerPack = 30;

  // File Extensions
  static const List<String> supportedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
  static const List<String> supportedGifExtensions = ['gif'];
  static const List<String> supportedExtensions = [
    ...supportedImageExtensions,
    ...supportedGifExtensions,
  ];
  static const String outputExtension = 'webp';

  // Storage Keys
  static const String stickerPacksKey = 'sticker_packs';
  static const String themeKey = 'theme_mode';
  static const String firstLaunchKey = 'first_launch';

  // Directories
  static const String stickersDirectory = 'stickers';
  static const String packsDirectory = 'packs';
  static const String tempDirectory = 'temp';

  // Content Provider (Android)
  static const String contentProviderAuthority =
      'com.srirama.stickermaker.StickerContentProvider';
  static const String whatsAppPackage = 'com.whatsapp';
  static const String whatsAppBusinessPackage = 'com.whatsapp.w4b';

  // Default Values
  static const String defaultPublisher = 'Sticker Maker User';
  static const List<String> defaultEmojis = ['😀'];
}

class AppColors {
  AppColors._();

  // Light Theme
  static const Color primaryLight = Color(0xFF10B981);
  static const Color primaryVariantLight = Color(0xFF059669);
  static const Color secondaryLight = Color(0xFF34D399);
  static const Color backgroundLight = Color(0xFFFAFAFA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color errorLight = Color(0xFFB00020);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color onSecondaryLight = Color(0xFF000000);
  static const Color onBackgroundLight = Color(0xFF000000);
  static const Color onSurfaceLight = Color(0xFF000000);
  static const Color onErrorLight = Color(0xFFFFFFFF);

  // Dark Theme
  static const Color primaryDark = Color(0xFF6EE7B7);
  static const Color primaryVariantDark = Color(0xFF059669);
  static const Color secondaryDark = Color(0xFF34D399);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color errorDark = Color(0xFFCF6679);
  static const Color onPrimaryDark = Color(0xFF000000);
  static const Color onSecondaryDark = Color(0xFF000000);
  static const Color onBackgroundDark = Color(0xFFFFFFFF);
  static const Color onSurfaceDark = Color(0xFFFFFFFF);
  static const Color onErrorDark = Color(0xFF000000);

  // WhatsApp Colors
  static const Color whatsAppGreen = Color(0xFF25D366);
  static const Color whatsAppDarkGreen = Color(0xFF128C7E);
  static const Color whatsAppLight = Color(0xFFDCF8C6);
  static const Color chatBubbleLight = Color(0xFFDCF8C6);
  static const Color chatBubbleDark = Color(0xFF056162);
}

class AppDimens {
  AppDimens._();

  // Padding
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;

  // Border Radius
  static const double radiusS = 4.0;
  static const double radiusM = 8.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;

  // Icon Sizes
  static const double iconS = 16.0;
  static const double iconM = 24.0;
  static const double iconL = 32.0;
  static const double iconXL = 48.0;

  // Sticker Grid
  static const double stickerGridSpacing = 8.0;
  static const int stickerGridCrossAxisCount = 4;
  static const double stickerPreviewSize = 80.0;

  // Button
  static const double buttonHeight = 48.0;
  static const double buttonMinWidth = 120.0;
}
