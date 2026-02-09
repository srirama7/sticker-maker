import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';
import '../models/conversion_settings.dart';
import '../models/sticker.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';
import '../utils/image_utils.dart';

class ImageConverterService {
  final Uuid _uuid = const Uuid();

  Future<Sticker?> convertToSticker(
    String sourcePath, {
    ConversionSettings settings = ConversionSettings.whatsAppSticker,
    String? packId,
  }) async {
    try {
      // Load the image
      final image = await ImageUtils.loadImage(sourcePath);
      if (image == null) {
        throw Exception('Failed to load image');
      }

      // Process the image
      final processedImage = _processImage(image, settings);

      // Encode to WEBP
      Uint8List webpData = await ImageUtils.encodeToWebp(
        processedImage,
        quality: settings.quality,
      );

      // Compress if needed
      if (webpData.length > settings.maxFileSizeStatic) {
        webpData = await _compressUntilFits(
          processedImage,
          settings.maxFileSizeStatic,
          settings.quality,
        );
      }

      // Save the file
      final stickerId = _uuid.v4();
      final packDir = packId != null
          ? await FileUtils.getPackDirectory(packId)
          : await FileUtils.getTempDirectory();
      final outputPath = '${packDir.path}/$stickerId.webp';

      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(webpData);

      return Sticker(
        id: stickerId,
        filePath: outputPath,
        originalPath: sourcePath,
        isAnimated: false,
        fileSize: webpData.length,
        emojis: AppConstants.defaultEmojis,
      );
    } catch (e) {
      return null;
    }
  }

  Future<Sticker?> createTrayIcon(
    String sourcePath, {
    String? packId,
  }) async {
    try {
      final image = await ImageUtils.loadImage(sourcePath);
      if (image == null) {
        throw Exception('Failed to load image');
      }

      // Resize to tray icon size
      final resized = img.copyResize(
        image,
        width: AppConstants.trayIconWidth,
        height: AppConstants.trayIconHeight,
        interpolation: img.Interpolation.cubic,
      );

      // Encode to WEBP
      final webpData = await ImageUtils.encodeToWebp(resized, quality: 90);

      // Save the file
      final packDir = packId != null
          ? await FileUtils.getPackDirectory(packId)
          : await FileUtils.getTempDirectory();
      final outputPath = '${packDir.path}/tray_icon.webp';

      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(webpData);

      return Sticker(
        id: 'tray_icon',
        filePath: outputPath,
        originalPath: sourcePath,
        isAnimated: false,
        fileSize: webpData.length,
      );
    } catch (e) {
      return null;
    }
  }

  img.Image _processImage(img.Image image, ConversionSettings settings) {
    // Step 1: Resize to fit within target dimensions
    var processed = ImageUtils.resizeToFit(
      image,
      targetWidth: settings.targetWidth,
      targetHeight: settings.targetHeight,
    );

    // Step 2: Add padding if requested
    if (settings.addPadding && settings.paddingSize > 0) {
      processed = ImageUtils.addPadding(processed, padding: settings.paddingSize);

      // Resize again to fit target after padding
      processed = ImageUtils.resizeToFit(
        processed,
        targetWidth: settings.targetWidth,
        targetHeight: settings.targetHeight,
      );
    }

    // Step 3: Center on 512x512 canvas
    processed = ImageUtils.centerOnCanvas(
      processed,
      canvasWidth: settings.targetWidth,
      canvasHeight: settings.targetHeight,
    );

    return processed;
  }

  Future<Uint8List> _compressUntilFits(
    img.Image image,
    int maxSize,
    int startQuality,
  ) async {
    var quality = startQuality;
    Uint8List data = await ImageUtils.encodeToWebp(image, quality: quality);

    while (data.length > maxSize && quality > 10) {
      quality -= 10;
      data = await ImageUtils.encodeToWebp(image, quality: quality);
    }

    // If still too large, try scaling down
    if (data.length > maxSize) {
      var scale = 0.9;
      while (data.length > maxSize && scale > 0.3) {
        final scaledWidth = (image.width * scale).round();
        final scaledHeight = (image.height * scale).round();

        final scaled = img.copyResize(
          image,
          width: scaledWidth,
          height: scaledHeight,
          interpolation: img.Interpolation.cubic,
        );

        // Re-center on canvas
        final centered = ImageUtils.centerOnCanvas(scaled);
        data = await ImageUtils.encodeToWebp(centered, quality: quality);
        scale -= 0.1;
      }
    }

    return data;
  }

  Future<Uint8List?> cropAndConvert(
    String sourcePath,
    int x,
    int y,
    int width,
    int height, {
    ConversionSettings settings = ConversionSettings.whatsAppSticker,
  }) async {
    try {
      final image = await ImageUtils.loadImage(sourcePath);
      if (image == null) return null;

      // Crop the image
      final cropped = img.copyCrop(
        image,
        x: x,
        y: y,
        width: width,
        height: height,
      );

      // Process and convert
      final processed = _processImage(cropped, settings);

      // Encode to WEBP
      var webpData = await ImageUtils.encodeToWebp(processed, quality: settings.quality);

      // Compress if needed
      if (webpData.length > settings.maxFileSizeStatic) {
        webpData = await _compressUntilFits(
          processed,
          settings.maxFileSizeStatic,
          settings.quality,
        );
      }

      return webpData;
    } catch (e) {
      return null;
    }
  }

  bool isValidStickerSize(int fileSize) {
    return fileSize <= AppConstants.maxStaticStickerSize;
  }
}
