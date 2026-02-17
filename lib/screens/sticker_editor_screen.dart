import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sticker_pack_provider.dart';
import '../utils/constants.dart';
import '../utils/image_utils.dart';
import '../utils/file_utils.dart';
import '../widgets/crop_widget.dart';
import '../widgets/sticker_preview.dart';
import '../widgets/chat_bubble_preview.dart';

class StickerEditorScreen extends StatefulWidget {
  final String imagePath;
  final String packId;

  const StickerEditorScreen({
    super.key,
    required this.imagePath,
    required this.packId,
  });

  @override
  State<StickerEditorScreen> createState() => _StickerEditorScreenState();
}

class _StickerEditorScreenState extends State<StickerEditorScreen> {
  bool _isProcessing = false;
  bool _isCropping = false;
  String? _processedPath;
  String? _errorMessage;
  bool _isGif = false;

  @override
  void initState() {
    super.initState();
    _isGif = ImageUtils.isGif(widget.imagePath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Sticker'),
        actions: [
          if (!_isCropping && !_isGif)
            IconButton(
              icon: const Icon(Icons.crop),
              tooltip: 'Crop Image',
              onPressed: _startCropping,
            ),
        ],
      ),
      body: _isCropping ? _buildCropView() : _buildPreviewView(),
    );
  }

  Widget _buildCropView() {
    return CropWidget(
      imagePath: widget.imagePath,
      onCropped: _onCropped,
      onCancel: () => setState(() => _isCropping = false),
    );
  }

  Widget _buildPreviewView() {
    return Column(
      children: [
        // Preview Area
        Expanded(
          child: Center(
            child: _isProcessing
                ? _buildProcessingIndicator()
                : _buildStickerPreview(),
          ),
        ),

        // Info Section
        _buildInfoSection(),

        // Action Buttons
        _buildActionButtons(),
      ],
    );
  }

  Widget _buildProcessingIndicator() {
    return Consumer<StickerPackProvider>(
      builder: (context, provider, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                value: _isGif ? provider.conversionProgress : null,
                strokeWidth: 6,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _isGif ? 'Converting GIF...' : 'Processing...',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_isGif && provider.conversionProgress > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${(provider.conversionProgress * 100).toStringAsFixed(0)}%',
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStickerPreview() {
    final previewPath = _processedPath ?? widget.imagePath;

    return Padding(
      padding: const EdgeInsets.all(AppDimens.paddingL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StickerPreviewLarge(
            filePath: previewPath,
            isAnimated: _isGif,
            maxSize: 280,
          ),
          const SizedBox(height: 16),
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(AppDimens.paddingM),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimens.radiusM),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingM),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildInfoItem(
                'Type',
                _isGif ? 'Animated GIF' : 'Static Image',
                _isGif ? Icons.animation : Icons.image,
              ),
              _buildInfoItem(
                'Output',
                '512x512 WEBP',
                Icons.aspect_ratio,
              ),
              _buildInfoItem(
                'Max Size',
                _isGif ? '500 KB' : '100 KB',
                Icons.data_usage,
              ),
            ],
          ),
          if (_isGif)
            Padding(
              padding: const EdgeInsets.only(top: AppDimens.paddingS),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'GIF will be limited to 3 seconds',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.paddingM),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isProcessing ? null : _previewInChat,
                icon: const Icon(Icons.preview),
                label: const Text('Preview'),
              ),
            ),
            const SizedBox(width: AppDimens.paddingM),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _addToPack,
                icon: const Icon(Icons.add),
                label: const Text('Add to Pack'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startCropping() {
    setState(() => _isCropping = true);
  }

  Future<void> _onCropped(Uint8List croppedData) async {
    setState(() {
      _isCropping = false;
      _isProcessing = true;
    });

    try {
      // Save cropped image to temp
      final tempDir = await FileUtils.getTempDirectory();
      final tempPath = '${tempDir.path}/cropped_${DateTime.now().millisecondsSinceEpoch}.png';
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(croppedData);

      setState(() {
        _processedPath = tempPath;
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to process cropped image';
        _isProcessing = false;
      });
    }
  }

  void _previewInChat() {
    final previewPath = _processedPath ?? widget.imagePath;
    ChatBubblePreviewDialog.show(context, previewPath);
  }

  Future<void> _addToPack() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    final packProvider = context.read<StickerPackProvider>();
    final sourcePath = _processedPath ?? widget.imagePath;

    final sticker = await packProvider.addStickerFromFile(
      sourcePath,
      packId: widget.packId,
    );

    if (!mounted) return;

    setState(() => _isProcessing = false);

    if (sticker != null) {
      // Clean up temp file if we used one
      if (_processedPath != null) {
        await FileUtils.deleteFile(_processedPath!);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sticker added successfully!'),
          backgroundColor: AppColors.whatsAppGreen,
        ),
      );
    } else {
      setState(() {
        _errorMessage = packProvider.error ?? 'Failed to add sticker';
      });
    }
  }
}
