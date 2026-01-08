import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../services/sticker_service.dart';

class EditorScreen extends StatefulWidget {
  final File imageFile;
  final bool isGif;

  const EditorScreen({
    super.key,
    required this.imageFile,
    required this.isGif,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  File? _processedSticker;
  bool _isProcessing = false;
  int _stickerSize = 512;
  int _borderWidth = 0;
  Color _borderColor = Colors.white;
  Color? _backgroundColor;
  bool _keepAnimated = true;

  @override
  void initState() {
    super.initState();
    _processImage();
  }

  Future<void> _processImage() async {
    setState(() {
      _isProcessing = true;
    });

    File? result;

    if (widget.isGif && _keepAnimated) {
      result = await StickerService.convertGifToAnimatedSticker(
        gifPath: widget.imageFile.path,
        size: _stickerSize,
        borderWidth: _borderWidth,
        borderColor: _borderColor,
      );
    } else {
      result = await StickerService.convertToSticker(
        imagePath: widget.imageFile.path,
        size: _stickerSize,
        backgroundColor: _backgroundColor,
        borderWidth: _borderWidth,
        borderColor: _borderColor,
      );
    }

    if (mounted) {
      setState(() {
        _processedSticker = result;
        _isProcessing = false;
      });
    }
  }

  Future<void> _saveSticker() async {
    if (_processedSticker == null) return;

    setState(() {
      _isProcessing = true;
    });

    final extension = widget.isGif && _keepAnimated ? 'gif' : 'png';
    final fileName = 'sticker_${DateTime.now().millisecondsSinceEpoch}.$extension';
    final saved = await StickerService.saveSticker(_processedSticker!, fileName);

    if (mounted) {
      setState(() {
        _isProcessing = false;
      });

      if (saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sticker saved to gallery!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save sticker')),
        );
      }
    }
  }

  Future<void> _shareSticker() async {
    if (_processedSticker == null) return;

    try {
      await Share.shareXFiles(
        [XFile(_processedSticker!.path)],
        text: 'Check out this sticker!',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing: $e')),
        );
      }
    }
  }

  Future<void> _exportSticker() async {
    if (_processedSticker == null) return;

    try {
      final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      final extension = widget.isGif && _keepAnimated ? 'gif' : 'png';
      final fileName = 'sticker_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final exportPath = '${directory.path}/$fileName';

      await _processedSticker!.copy(exportPath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported to: $exportPath')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting: $e')),
        );
      }
    }
  }

  void _showColorPicker(bool isBorder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isBorder ? 'Border Color' : 'Background Color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: isBorder ? _borderColor : (_backgroundColor ?? Colors.transparent),
            onColorChanged: (color) {
              setState(() {
                if (isBorder) {
                  _borderColor = color;
                } else {
                  _backgroundColor = color;
                }
              });
            },
            enableAlpha: !isBorder,
          ),
        ),
        actions: [
          if (!isBorder)
            TextButton(
              onPressed: () {
                setState(() {
                  _backgroundColor = null;
                });
                Navigator.pop(context);
                _processImage();
              },
              child: const Text('Transparent'),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _processImage();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Sticker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _processedSticker != null ? _shareSticker : null,
            tooltip: 'Share',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _processedSticker != null ? _exportSticker : null,
            tooltip: 'Export',
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _processedSticker != null ? _saveSticker : null,
            tooltip: 'Save to Gallery',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: _buildPreview(),
          ),
          Expanded(
            flex: 2,
            child: _buildControls(),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Center(
        child: _isProcessing
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Processing...'),
                ],
              )
            : _processedSticker != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      _processedSticker!,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  )
                : const Text('No sticker generated'),
      ),
    );
  }

  Widget _buildControls() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sticker Size: $_stickerSize px',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Slider(
            value: _stickerSize.toDouble(),
            min: 96,
            max: 512,
            divisions: 8,
            label: '$_stickerSize px',
            onChanged: (value) {
              setState(() {
                _stickerSize = value.toInt();
              });
            },
            onChangeEnd: (value) => _processImage(),
          ),
          const SizedBox(height: 8),
          Text(
            'Border Width: $_borderWidth px',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Slider(
            value: _borderWidth.toDouble(),
            min: 0,
            max: 20,
            divisions: 20,
            label: '$_borderWidth px',
            onChanged: (value) {
              setState(() {
                _borderWidth = value.toInt();
              });
            },
            onChangeEnd: (value) => _processImage(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showColorPicker(true),
                  icon: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _borderColor,
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  label: const Text('Border Color'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showColorPicker(false),
                  icon: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _backgroundColor ?? Colors.transparent,
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: _backgroundColor == null
                        ? const Icon(Icons.texture, size: 16)
                        : null,
                  ),
                  label: const Text('Background'),
                ),
              ),
            ],
          ),
          if (widget.isGif) ...[
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Keep Animation'),
              subtitle: const Text('Export as animated GIF'),
              value: _keepAnimated,
              onChanged: (value) {
                setState(() {
                  _keepAnimated = value;
                });
                _processImage();
              },
            ),
          ],
        ],
      ),
    );
  }
}
