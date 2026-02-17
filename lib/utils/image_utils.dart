import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'constants.dart';

class ImageUtils {
  ImageUtils._();

  static bool isGif(String path) {
    final extension = path.split('.').last.toLowerCase();
    return AppConstants.supportedGifExtensions.contains(extension);
  }

  static bool isImage(String path) {
    final extension = path.split('.').last.toLowerCase();
    return AppConstants.supportedImageExtensions.contains(extension);
  }

  static bool isSupportedFormat(String path) {
    final extension = path.split('.').last.toLowerCase();
    return AppConstants.supportedExtensions.contains(extension);
  }

  static String getExtension(String path) {
    return path.split('.').last.toLowerCase();
  }

  static Future<img.Image?> loadImage(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      return img.decodeImage(bytes);
    } catch (e) {
      debugPrint('ImageUtils: Failed to load image at $path: $e');
      return null;
    }
  }

  static img.Image resizeToFit(
    img.Image image, {
    int targetWidth = AppConstants.stickerWidth,
    int targetHeight = AppConstants.stickerHeight,
    bool maintainAspectRatio = true,
  }) {
    if (!maintainAspectRatio) {
      return img.copyResize(
        image,
        width: targetWidth,
        height: targetHeight,
        interpolation: img.Interpolation.cubic,
      );
    }

    final aspectRatio = image.width / image.height;
    int newWidth, newHeight;

    if (aspectRatio > 1) {
      newWidth = targetWidth;
      newHeight = (targetWidth / aspectRatio).round();
    } else {
      newHeight = targetHeight;
      newWidth = (targetHeight * aspectRatio).round();
    }

    return img.copyResize(
      image,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.cubic,
    );
  }

  static img.Image centerOnCanvas(
    img.Image image, {
    int canvasWidth = AppConstants.stickerWidth,
    int canvasHeight = AppConstants.stickerHeight,
  }) {
    final canvas = img.Image(
      width: canvasWidth,
      height: canvasHeight,
      numChannels: 4,
    );

    // Fill with transparent
    img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));

    final x = (canvasWidth - image.width) ~/ 2;
    final y = (canvasHeight - image.height) ~/ 2;

    img.compositeImage(canvas, image, dstX: x, dstY: y);

    return canvas;
  }

  static img.Image cropToSquare(img.Image image) {
    final size = image.width < image.height ? image.width : image.height;
    final x = (image.width - size) ~/ 2;
    final y = (image.height - size) ~/ 2;

    return img.copyCrop(image, x: x, y: y, width: size, height: size);
  }

  static img.Image addPadding(
    img.Image image, {
    int padding = 16,
  }) {
    final newWidth = image.width + (padding * 2);
    final newHeight = image.height + (padding * 2);

    final canvas = img.Image(
      width: newWidth,
      height: newHeight,
      numChannels: 4,
    );

    img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));
    img.compositeImage(canvas, image, dstX: padding, dstY: padding);

    return canvas;
  }

  static Future<Uint8List> encodeToWebp(img.Image image, {int quality = 80}) async {
    final pngBytes = Uint8List.fromList(img.encodePng(image));

    // Use flutter_image_compress for real WebP on Android/iOS
    if (Platform.isAndroid || Platform.isIOS) {
      final webpBytes = await FlutterImageCompress.compressWithList(
        pngBytes,
        format: CompressFormat.webp,
        quality: quality,
      );
      return webpBytes;
    }

    // Desktop: WebP encoding not available, using PNG data
    // Files will be saved with .webp extension but contain PNG data
    // This is acceptable since WhatsApp integration is Android-only
    debugPrint('ImageUtils: WebP encoding not available on ${Platform.operatingSystem}, using PNG fallback');
    return pngBytes;
  }

  static bool get supportsWebpEncoding => Platform.isAndroid || Platform.isIOS;

  static Future<int> getFileSize(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        return await file.length();
      }
      return 0;
    } catch (e) {
      debugPrint('ImageUtils: Failed to get file size for $path: $e');
      return 0;
    }
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static bool isFileSizeValid(int fileSize, {required bool isAnimated}) {
    final maxSize = isAnimated
        ? AppConstants.maxAnimatedStickerSize
        : AppConstants.maxStaticStickerSize;
    return fileSize <= maxSize;
  }
}
