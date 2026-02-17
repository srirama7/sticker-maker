import 'dart:io';
import 'package:flutter/material.dart';
import '../utils/constants.dart';

class ChatBubblePreview extends StatelessWidget {
  final String stickerPath;
  final bool isDarkMode;
  final double stickerSize;

  const ChatBubblePreview({
    super.key,
    required this.stickerPath,
    this.isDarkMode = false,
    this.stickerSize = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingM),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF0B141A) : const Color(0xFFEFEBE4),
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimens.paddingM),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.amber,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const Spacer(),
                Text(
                  'WhatsApp Preview',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white54 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          // Chat area
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimens.paddingS),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Received message
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? const Color(0xFF1F2C34)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Nice sticker!',
                        style: TextStyle(
                          color: isDarkMode ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Sticker message (sent)
                  Align(
                    alignment: Alignment.centerRight,
                    child: _buildStickerImage(),
                  ),
                  const SizedBox(height: 4),
                  // Timestamp
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '12:00',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDarkMode ? Colors.white38 : Colors.black38,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all,
                        size: 16,
                        color: AppColors.whatsAppGreen,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickerImage() {
    final file = File(stickerPath);

    if (!file.existsSync()) {
      return Container(
        width: stickerSize,
        height: stickerSize,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.broken_image, color: Colors.grey),
      );
    }

    return SizedBox(
      width: stickerSize,
      height: stickerSize,
      child: Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: stickerSize,
            height: stickerSize,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.error_outline, color: Colors.red),
          );
        },
      ),
    );
  }
}

class ChatBubblePreviewDialog extends StatefulWidget {
  final String stickerPath;

  const ChatBubblePreviewDialog({
    super.key,
    required this.stickerPath,
  });

  @override
  State<ChatBubblePreviewDialog> createState() =>
      _ChatBubblePreviewDialogState();

  static void show(BuildContext context, String stickerPath) {
    showDialog(
      context: context,
      builder: (context) => ChatBubblePreviewDialog(stickerPath: stickerPath),
    );
  }
}

class _ChatBubblePreviewDialogState extends State<ChatBubblePreviewDialog> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: 320,
        height: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Toggle
            Padding(
              padding: const EdgeInsets.all(AppDimens.paddingS),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Light'),
                  Switch(
                    value: _isDarkMode,
                    onChanged: (value) {
                      setState(() => _isDarkMode = value);
                    },
                  ),
                  const Text('Dark'),
                ],
              ),
            ),
            // Preview
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.paddingM,
                  0,
                  AppDimens.paddingM,
                  AppDimens.paddingM,
                ),
                child: ChatBubblePreview(
                  stickerPath: widget.stickerPath,
                  isDarkMode: _isDarkMode,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
