import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';
import '../models/conversion_settings.dart';
import '../models/sticker.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

class GifConverterService {
  final Uuid _uuid = const Uuid();

  Future<Sticker?> convertGifToAnimatedWebp(
    String sourcePath, {
    ConversionSettings settings = ConversionSettings.whatsAppSticker,
    String? packId,
    Function(double)? onProgress,
  }) async {
    try {
      final stickerId = _uuid.v4();
      final packDir = packId != null
          ? await FileUtils.getPackDirectory(packId)
          : await FileUtils.getTempDirectory();
      var outputPath = '${packDir.path}/$stickerId.webp';

      // Read the GIF file
      final file = File(sourcePath);
      final bytes = await file.readAsBytes();

      onProgress?.call(0.1);

      // Decode the GIF
      final animation = img.decodeGif(bytes);

      if (animation == null) {
        throw Exception('Failed to decode GIF');
      }

      onProgress?.call(0.3);

      // Calculate max frames for 3 second limit
      int maxDurationMs = settings.maxDurationMs;
      int currentDuration = 0;
      int maxFrameIndex = animation.numFrames;

      for (int i = 0; i < animation.numFrames; i++) {
        if (currentDuration >= maxDurationMs) {
          maxFrameIndex = i;
          break;
        }
        currentDuration += animation.frames[i].frameDuration;
      }

      onProgress?.call(0.5);

      // Create output animation
      final outputAnimation = img.Image(
        width: settings.targetWidth,
        height: settings.targetHeight,
        numChannels: 4,
      );

      // Process each frame - resize and center on 512x512 canvas
      for (int i = 0; i < maxFrameIndex; i++) {
        final frame = animation.frames[i];
        final processed = _processFrame(frame, settings);
        processed.frameDuration = frame.frameDuration;

        if (i == 0) {
          // Copy first frame's pixels to the output animation
          for (int y = 0; y < processed.height; y++) {
            for (int x = 0; x < processed.width; x++) {
              outputAnimation.setPixel(x, y, processed.getPixel(x, y));
            }
          }
          outputAnimation.frameDuration = processed.frameDuration;
        } else {
          outputAnimation.addFrame(processed);
        }

        onProgress?.call(0.5 + (0.4 * (i / maxFrameIndex)));
      }

      onProgress?.call(0.9);

      Uint8List finalData;
      if (Platform.isAndroid || Platform.isIOS) {
        final tempGifPath = '${packDir.path}/$stickerId.tmp.gif';

        // Try with all frames first, then reduce frames if still too large
        Uint8List? webpData;
        int frameStep = 1; // 1 = all frames, 2 = every other, 3 = every third...
        const maxFrameStep = 4;

        while (frameStep <= maxFrameStep) {
          // Build animation with current frame step
          final attemptAnimation = img.Image(
            width: settings.targetWidth,
            height: settings.targetHeight,
            numChannels: 4,
          );

          bool isFirst = true;
          for (int i = 0; i < maxFrameIndex; i += frameStep) {
            final frame = animation.frames[i];
            final processed = _processFrame(frame, settings);
            // Scale frame duration to account for skipped frames
            processed.frameDuration = frame.frameDuration * frameStep;

            if (isFirst) {
              for (int y = 0; y < processed.height; y++) {
                for (int x = 0; x < processed.width; x++) {
                  attemptAnimation.setPixel(x, y, processed.getPixel(x, y));
                }
              }
              attemptAnimation.frameDuration = processed.frameDuration;
              isFirst = false;
            } else {
              attemptAnimation.addFrame(processed);
            }
          }

          // Encode frames as GIF (image package has no WebP encoder)
          final gifData = Uint8List.fromList(img.encodeGif(attemptAnimation));
          await File(tempGifPath).writeAsBytes(gifData);

          // Try converting with decreasing quality until it fits 500KB
          int quality = settings.quality;
          bool fits = false;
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
                fits = true;
                break;
              }
            }
            quality -= 10;
          }

          if (fits) break;
          frameStep++;
        }

        // Clean up temp file
        try {
          await File(tempGifPath).delete();
        } catch (_) {}

        if (webpData != null) {
          finalData = webpData;
        } else {
          throw Exception('Failed to convert GIF to animated WebP');
        }
      } else {
        // Desktop: save as GIF (WhatsApp integration is Android-only)
        final gifData = Uint8List.fromList(img.encodeGif(outputAnimation));
        finalData = gifData;
        // Update output path to use .gif extension on desktop
        outputPath = '${packDir.path}/$stickerId.gif';
      }

      // Save the file
      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(finalData);

      onProgress?.call(1.0);

      return Sticker(
        id: stickerId,
        filePath: outputPath,
        originalPath: sourcePath,
        isAnimated: true,
        fileSize: finalData.length,
        emojis: AppConstants.defaultEmojis,
      );
    } catch (e) {
      debugPrint('GIF conversion error: $e');
      return null;
    }
  }

  img.Image _processFrame(img.Image frame, ConversionSettings settings) {
    // Resize to fit within target dimensions while maintaining aspect ratio
    final aspectRatio = frame.width / frame.height;
    int newWidth, newHeight;

    if (aspectRatio > 1) {
      newWidth = settings.targetWidth;
      newHeight = (settings.targetWidth / aspectRatio).round();
    } else {
      newHeight = settings.targetHeight;
      newWidth = (settings.targetHeight * aspectRatio).round();
    }

    final resized = img.copyResize(
      frame,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.cubic,
    );

    // Center on 512x512 canvas with transparency
    final canvas = img.Image(
      width: settings.targetWidth,
      height: settings.targetHeight,
      numChannels: 4,
    );

    // Fill with transparent
    img.fill(canvas, color: img.ColorRgba8(0, 0, 0, 0));

    // Center the resized frame
    final x = (settings.targetWidth - newWidth) ~/ 2;
    final y = (settings.targetHeight - newHeight) ~/ 2;

    img.compositeImage(canvas, resized, dstX: x, dstY: y);

    return canvas;
  }

  Future<double> getGifDuration(String gifPath) async {
    try {
      final file = File(gifPath);
      final bytes = await file.readAsBytes();
      final animation = img.decodeGif(bytes);

      if (animation == null) return 0;

      int totalDurationMs = 0;
      for (var frame in animation.frames) {
        totalDurationMs += frame.frameDuration;
      }

      return totalDurationMs / 1000.0; // Convert to seconds
    } catch (e) {
      return 0;
    }
  }

  bool isValidAnimatedStickerSize(int fileSize) {
    return fileSize <= AppConstants.maxAnimatedStickerSize;
  }
}
