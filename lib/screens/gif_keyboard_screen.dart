import 'dart:io';
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

class GifKeyboardScreen extends StatefulWidget {
  const GifKeyboardScreen({super.key});

  @override
  State<GifKeyboardScreen> createState() => _GifKeyboardScreenState();
}

class _GifKeyboardScreenState extends State<GifKeyboardScreen> {
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _controller = TextEditingController();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleContentInserted(KeyboardInsertedContent content) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final data = content.data;
      if (data == null || data.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not read GIF data from keyboard'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isProcessing = false);
        }
        return;
      }

      // Determine file extension from MIME type
      String extension = 'gif';
      final mimeType = content.mimeType;
      if (mimeType.contains('png')) {
        extension = 'png';
      } else if (mimeType.contains('webp')) {
        extension = 'webp';
      } else if (mimeType.contains('jpeg') || mimeType.contains('jpg')) {
        extension = 'jpg';
      }

      // Save to temp file
      final tempDir = await FileUtils.getTempDirectory();
      final tempPath =
          '${tempDir.path}/keyboard_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(data);

      if (mounted) {
        Navigator.of(context).pop(tempPath);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process GIF: $e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('GIF from Keyboard'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppDimens.paddingXL),
        child: Column(
        children: [
          // Instructions
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppDimens.paddingL),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Column(
              children: [
                Icon(
                  Icons.gif_box,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: AppDimens.paddingM),
                Text(
                  'Pick a GIF from your keyboard',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppDimens.paddingS),
                Text(
                  'Tap the GIF button on your keyboard to search and select a GIF. '
                  'It will be automatically converted to a sticker.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.paddingL),
          // TextField to trigger keyboard
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
            child: _isProcessing
                ? Column(
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: AppDimens.paddingM),
                      Text(
                        'Processing GIF...',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  )
                : TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    contentInsertionConfiguration:
                        ContentInsertionConfiguration(
                      onContentInserted: _handleContentInserted,
                      allowedMimeTypes: const [
                        'image/gif',
                        'image/png',
                        'image/webp',
                        'image/jpeg',
                      ],
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tap the GIF button on your keyboard...',
                      prefixIcon: const Icon(Icons.gif),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusL),
                      ),
                      filled: true,
                    ),
                    readOnly: false,
                    maxLines: 1,
                  ),
          ),
          const SizedBox(height: AppDimens.paddingL),
          // Help tips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
            child: Column(
              children: [
                _buildHelpTip(
                  context,
                  Icons.keyboard,
                  'Open your keyboard and look for the GIF button',
                ),
                const SizedBox(height: AppDimens.paddingS),
                _buildHelpTip(
                  context,
                  Icons.search,
                  'Search for a GIF using the keyboard\'s GIF search',
                ),
                const SizedBox(height: AppDimens.paddingS),
                _buildHelpTip(
                  context,
                  Icons.touch_app,
                  'Tap a GIF to select it as a sticker',
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildHelpTip(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(width: AppDimens.paddingM),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
        ),
      ],
    );
  }
}
