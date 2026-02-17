import 'dart:io';
import 'package:flutter/foundation.dart';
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
      debugPrint('ImageConverterService: Failed to convert to sticker: $e');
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

      // Encode to PNG (WhatsApp requires 96x96 PNG for tray icons, < 50KB)
      const maxTraySize = 50 * 1024; // 50 KB
      var pngData = Uint8List.fromList(img.encodePng(resized));

      // If PNG is too large, reduce by scaling down quality via re-encoding
      if (pngData.length > maxTraySize) {
        // Try reducing color depth by re-encoding at smaller size then back
        var scale = 0.9;
        while (pngData.length > maxTraySize && scale > 0.3) {
          final scaledWidth = (resized.width * scale).round();
          final scaledHeight = (resized.height * scale).round();
          final scaled = img.copyResize(resized, width: scaledWidth, height: scaledHeight);
          final reScaled = img.copyResize(scaled,
            width: AppConstants.trayIconWidth,
            height: AppConstants.trayIconHeight,
          );
          pngData = Uint8List.fromList(img.encodePng(reScaled));
          scale -= 0.1;
        }
      }

      // Save the file
      final packDir = packId != null
          ? await FileUtils.getPackDirectory(packId)
          : await FileUtils.getTempDirectory();
      final outputPath = '${packDir.path}/tray_icon.png';

      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(pngData);

      return Sticker(
        id: 'tray_icon',
        filePath: outputPath,
        originalPath: sourcePath,
        isAnimated: false,
        fileSize: pngData.length,
      );
    } catch (e) {
      debugPrint('ImageConverterService: Failed to create tray icon: $e');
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
      debugPrint('ImageConverterService: Failed to crop and convert: $e');
      return null;
    }
  }

  /// Converts a static image to a single-frame animated WebP.
  /// Used when adding a static image to an animated sticker pack.
  Future<Sticker?> convertToAnimatedSticker(
    String sourcePath, {
    String? packId,
  }) async {
    try {
      final image = await ImageUtils.loadImage(sourcePath);
      if (image == null) {
        throw Exception('Failed to load image');
      }

      // Process the image (resize + center on 512x512)
      const settings = ConversionSettings.whatsAppSticker;
      final processedImage = _processImage(image, settings);

      // Create a single-frame animation as GIF
      final animation = img.Image(
        width: settings.targetWidth,
        height: settings.targetHeight,
        numChannels: 4,
      );
      // Copy pixels to the animation's first frame
      for (int y = 0; y < processedImage.height; y++) {
        for (int x = 0; x < processedImage.width; x++) {
          animation.setPixel(x, y, processedImage.getPixel(x, y));
        }
      }
      animation.frameDuration = 100; // 100ms single frame

      final stickerId = _uuid.v4();
      final packDir = packId != null
          ? await FileUtils.getPackDirectory(packId)
          : await FileUtils.getTempDirectory();
      final outputPath = '${packDir.path}/$stickerId.webp';

      if (Platform.isAndroid || Platform.isIOS) {
        // Encode as single-frame GIF, then convert to animated WebP
        final gifData = Uint8List.fromList(img.encodeGif(animation));
        final tempGifPath = '${packDir.path}/$stickerId.tmp.gif';
        await File(tempGifPath).writeAsBytes(gifData);

        Uint8List? webpData;
        int quality = settings.quality;
        while (quality >= 10) {
          final compressedFile = await FlutterImageCompress.compressAndGetFile(
            tempGifPath,
            outputPath,
            format: CompressFormat.webp,
            quality: quality,
          );
          if (compressedFile != null) {
            webpData = await File(compressedFile.path).readAsBytes();
            if (webpData.length <= settings.maxFileSizeAnimated) {
              break;
            }
          }
          quality -= 10;
        }

        // Clean up temp file
        try { await File(tempGifPath).delete(); } catch (_) {}

        if (webpData == null) {
          throw Exception('Failed to create animated WebP from static image');
        }

        await File(outputPath).writeAsBytes(webpData);

        return Sticker(
          id: stickerId,
          filePath: outputPath,
          originalPath: sourcePath,
          isAnimated: true,
          fileSize: webpData.length,
          emojis: AppConstants.defaultEmojis,
        );
      } else {
        // Desktop fallback: save as GIF
        final gifData = Uint8List.fromList(img.encodeGif(animation));
        final desktopPath = '${packDir.path}/$stickerId.gif';
        await File(desktopPath).writeAsBytes(gifData);

        return Sticker(
          id: stickerId,
          filePath: desktopPath,
          originalPath: sourcePath,
          isAnimated: true,
          fileSize: gifData.length,
          emojis: AppConstants.defaultEmojis,
        );
      }
    } catch (e) {
      debugPrint('ImageConverterService: Failed to convert to animated sticker: $e');
      return null;
    }
  }

  bool isValidStickerSize(int fileSize) {
    return fileSize <= AppConstants.maxStaticStickerSize;
  }
}
