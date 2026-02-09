import 'dart:io';
import 'package:flutter/material.dart';
import '../models/sticker.dart';
import '../utils/constants.dart';

class StickerPreview extends StatelessWidget {
  final Sticker sticker;
  final double size;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showBorder;
  final bool showAnimatedBadge;

  const StickerPreview({
    super.key,
    required this.sticker,
    this.size = AppDimens.stickerPreviewSize,
    this.onTap,
    this.onLongPress,
    this.showBorder = true,
    this.showAnimatedBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: showBorder
              ? Border.all(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                )
              : null,
          borderRadius: BorderRadius.circular(AppDimens.radiusM),
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radiusM - 1),
              child: _buildImage(),
            ),
            if (showAnimatedBadge && sticker.isAnimated)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'GIF',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    final file = File(sticker.filePath);

    if (!file.existsSync()) {
      return Center(
        child: Icon(
          Icons.broken_image,
          size: size * 0.4,
          color: Colors.grey,
        ),
      );
    }

    return Image.file(
      file,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Center(
          child: Icon(
            Icons.error_outline,
            size: size * 0.4,
            color: Colors.red,
          ),
        );
      },
    );
  }
}

class StickerPreviewLarge extends StatelessWidget {
  final String filePath;
  final bool isAnimated;
  final double maxSize;

  const StickerPreviewLarge({
    super.key,
    required this.filePath,
    this.isAnimated = false,
    this.maxSize = 256,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: maxSize,
        maxHeight: maxSize,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
        child: Stack(
          children: [
            // Checkered background to show transparency
            _buildCheckeredBackground(),
            // The sticker
            Center(
              child: _buildImage(),
            ),
            // Animated badge
            if (isAnimated)
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.animation, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Animated',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckeredBackground() {
    return CustomPaint(
      size: Size(maxSize, maxSize),
      painter: _CheckeredPainter(),
    );
  }

  Widget _buildImage() {
    final file = File(filePath);

    if (!file.existsSync()) {
      return Icon(
        Icons.broken_image,
        size: maxSize * 0.3,
        color: Colors.grey,
      );
    }

    return Image.file(
      file,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.error_outline,
          size: maxSize * 0.3,
          color: Colors.red,
        );
      },
    );
  }
}

class _CheckeredPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const squareSize = 10.0;
    final lightPaint = Paint()..color = Colors.grey.shade200;
    final darkPaint = Paint()..color = Colors.grey.shade300;

    for (var y = 0.0; y < size.height; y += squareSize) {
      for (var x = 0.0; x < size.width; x += squareSize) {
        final isLight = ((x ~/ squareSize) + (y ~/ squareSize)) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, squareSize, squareSize),
          isLight ? lightPaint : darkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
