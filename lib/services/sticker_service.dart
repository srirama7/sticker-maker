import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';

class StickerService {
  static const int stickerSize = 512;
  static const int minStickerSize = 96;

  static Future<File?> convertToSticker({
    required String imagePath,
    required int size,
    bool removeBackground = false,
    Color? backgroundColor,
    int borderWidth = 0,
    Color borderColor = Colors.white,
    bool addShadow = false,
  }) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      img.Image? image = img.decodeImage(bytes);

      if (image == null) return null;

      // Resize to sticker size while maintaining aspect ratio
      image = _resizeToFit(image, size);

      // Add padding to make it square
      image = _makeSquare(image, size, backgroundColor);

      // Add border if specified
      if (borderWidth > 0) {
        image = _addBorder(image, borderWidth, borderColor);
      }

      // Encode as PNG with transparency
      final pngBytes = img.encodePng(image);

      // Save to temp directory
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outputPath = '${tempDir.path}/sticker_$timestamp.png';
      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(pngBytes);

      return outputFile;
    } catch (e) {
      debugPrint('Error converting to sticker: $e');
      return null;
    }
  }

  static Future<List<File>> convertGifToStickers({
    required String gifPath,
    required int size,
    int borderWidth = 0,
    Color borderColor = Colors.white,
  }) async {
    try {
      final bytes = await File(gifPath).readAsBytes();
      final animation = img.decodeGif(bytes);

      if (animation == null) return [];

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final List<File> frames = [];

      for (int i = 0; i < animation.numFrames; i++) {
        var frame = animation.getFrame(i);

        // Resize and process each frame
        frame = _resizeToFit(frame, size);
        frame = _makeSquare(frame, size, null);

        if (borderWidth > 0) {
          frame = _addBorder(frame, borderWidth, borderColor);
        }

        final pngBytes = img.encodePng(frame);
        final outputPath = '${tempDir.path}/sticker_${timestamp}_frame_$i.png';
        final outputFile = File(outputPath);
        await outputFile.writeAsBytes(pngBytes);
        frames.add(outputFile);
      }

      return frames;
    } catch (e) {
      debugPrint('Error converting GIF to stickers: $e');
      return [];
    }
  }

  static Future<File?> convertGifToAnimatedSticker({
    required String gifPath,
    required int size,
    int borderWidth = 0,
    Color borderColor = Colors.white,
  }) async {
    try {
      final bytes = await File(gifPath).readAsBytes();
      final animation = img.decodeGif(bytes);

      if (animation == null) return null;

      // Use GifEncoder to properly encode all frames
      final encoder = img.GifEncoder();

      for (int i = 0; i < animation.numFrames; i++) {
        var frame = animation.getFrame(i);
        final duration = frame.frameDuration;

        frame = _resizeToFit(frame, size);
        frame = _makeSquare(frame, size, null);

        if (borderWidth > 0) {
          frame = _addBorder(frame, borderWidth, borderColor);
        }

        // Add frame to encoder with its duration
        encoder.addFrame(frame, duration: duration);
      }

      // Finish encoding and get the GIF bytes
      final gifBytes = encoder.finish();
      if (gifBytes == null) return null;

      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outputPath = '${tempDir.path}/animated_sticker_$timestamp.gif';
      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(gifBytes);

      return outputFile;
    } catch (e) {
      debugPrint('Error converting to animated sticker: $e');
      return null;
    }
  }

  static img.Image _resizeToFit(img.Image image, int maxSize) {
    if (image.width <= maxSize && image.height <= maxSize) {
      return image;
    }

    final aspectRatio = image.width / image.height;
    int newWidth, newHeight;

    if (aspectRatio > 1) {
      newWidth = maxSize;
      newHeight = (maxSize / aspectRatio).round();
    } else {
      newHeight = maxSize;
      newWidth = (maxSize * aspectRatio).round();
    }

    return img.copyResize(
      image,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.linear,
    );
  }

  static img.Image _makeSquare(img.Image image, int size, Color? backgroundColor) {
    if (image.width == size && image.height == size) {
      return image;
    }

    final bgColor = backgroundColor != null
        ? img.ColorRgba8(
            (backgroundColor.r * 255.0).round().clamp(0, 255),
            (backgroundColor.g * 255.0).round().clamp(0, 255),
            (backgroundColor.b * 255.0).round().clamp(0, 255),
            (backgroundColor.a * 255.0).round().clamp(0, 255),
          )
        : img.ColorRgba8(0, 0, 0, 0); // Transparent

    final square = img.Image(
      width: size,
      height: size,
      numChannels: 4,
    );

    // Fill with background color
    img.fill(square, color: bgColor);

    // Calculate position to center the image
    final x = (size - image.width) ~/ 2;
    final y = (size - image.height) ~/ 2;

    // Composite the image onto the square
    img.compositeImage(square, image, dstX: x, dstY: y);

    return square;
  }

  static img.Image _addBorder(img.Image image, int borderWidth, Color borderColor) {
    final newSize = image.width + (borderWidth * 2);
    final bordered = img.Image(
      width: newSize,
      height: newSize,
      numChannels: 4,
    );

    final color = img.ColorRgba8(
      (borderColor.r * 255.0).round().clamp(0, 255),
      (borderColor.g * 255.0).round().clamp(0, 255),
      (borderColor.b * 255.0).round().clamp(0, 255),
      255,
    );

    img.fill(bordered, color: color);
    img.compositeImage(bordered, image, dstX: borderWidth, dstY: borderWidth);

    return bordered;
  }

  static Future<File?> saveSticker(File sticker, String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stickersDir = Directory('${directory.path}/stickers');

      if (!await stickersDir.exists()) {
        await stickersDir.create(recursive: true);
      }

      final savePath = '${stickersDir.path}/$fileName';
      return await sticker.copy(savePath);
    } catch (e) {
      debugPrint('Error saving sticker: $e');
      return null;
    }
  }

  static Future<List<File>> getSavedStickers() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stickersDir = Directory('${directory.path}/stickers');

      if (!await stickersDir.exists()) {
        return [];
      }

      final files = await stickersDir.list().toList();
      return files
          .whereType<File>()
          .where((f) => f.path.endsWith('.png') || f.path.endsWith('.gif'))
          .toList();
    } catch (e) {
      debugPrint('Error getting saved stickers: $e');
      return [];
    }
  }
}
