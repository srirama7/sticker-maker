import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:crop_your_image/crop_your_image.dart';
import '../utils/constants.dart';

class CropWidget extends StatefulWidget {
  final String imagePath;
  final Function(Uint8List) onCropped;
  final VoidCallback? onCancel;

  const CropWidget({
    super.key,
    required this.imagePath,
    required this.onCropped,
    this.onCancel,
  });

  @override
  State<CropWidget> createState() => _CropWidgetState();
}

class _CropWidgetState extends State<CropWidget> {
  final _cropController = CropController();
  bool _isLoading = true;
  bool _isCropping = false;
  Uint8List? _imageData;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final file = File(widget.imagePath);
      final bytes = await file.readAsBytes();
      setState(() {
        _imageData = bytes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onCrop() {
    if (_isCropping) return;
    setState(() => _isCropping = true);
    _cropController.crop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_imageData == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            const Text('Failed to load image'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: widget.onCancel,
              child: const Text('Go Back'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Crop(
            image: _imageData!,
            controller: _cropController,
            onCropped: (croppedData) {
              setState(() => _isCropping = false);
              widget.onCropped(croppedData);
            },
            aspectRatio: 1.0, // Square for stickers
            initialSize: 0.8,
            withCircleUi: false,
            baseColor: Theme.of(context).scaffoldBackgroundColor,
            maskColor: Colors.black.withValues(alpha: 0.5),
            cornerDotBuilder: (size, edgeAlignment) => DotControl(
              color: Theme.of(context).colorScheme.primary,
            ),
            interactive: true,
            fixCropRect: false,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(AppDimens.paddingM),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: widget.onCancel,
                icon: const Icon(Icons.close),
                label: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: _isCropping ? null : _onCrop,
                icon: _isCropping
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(_isCropping ? 'Cropping...' : 'Crop'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CropDialog extends StatelessWidget {
  final String imagePath;
  final Function(Uint8List) onCropped;

  const CropDialog({
    super.key,
    required this.imagePath,
    required this.onCropped,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crop Image'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: CropWidget(
        imagePath: imagePath,
        onCropped: (croppedData) {
          Navigator.of(context).pop();
          onCropped(croppedData);
        },
        onCancel: () => Navigator.of(context).pop(),
      ),
    );
  }

  static Future<Uint8List?> show(
    BuildContext context,
    String imagePath,
  ) async {
    Uint8List? result;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CropDialog(
          imagePath: imagePath,
          onCropped: (data) {
            result = data;
          },
        ),
      ),
    );
    return result;
  }
}
