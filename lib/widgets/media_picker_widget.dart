import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../utils/constants.dart';
import '../utils/image_utils.dart';
import '../screens/gif_keyboard_screen.dart';

class MediaPickerWidget extends StatelessWidget {
  final Function(String) onMediaSelected;
  final bool showGallery;
  final bool showCamera;
  final bool showFilePicker;
  final bool showGifKeyboard;

  const MediaPickerWidget({
    super.key,
    required this.onMediaSelected,
    this.showGallery = true,
    this.showCamera = true,
    this.showFilePicker = true,
    this.showGifKeyboard = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showGallery)
          _buildPickerOption(
            context,
            icon: Icons.photo_library,
            label: 'Gallery (Images & GIFs)',
            subtitle: 'Pick from your photo library',
            onTap: () => _pickFromGallery(context),
          ),
        if (showGifKeyboard && Platform.isAndroid)
          _buildPickerOption(
            context,
            icon: Icons.gif_box,
            label: 'GIF Keyboard',
            subtitle: 'Search GIFs from your keyboard',
            onTap: () => _pickFromGifKeyboard(context),
          ),
        if (showFilePicker)
          _buildPickerOption(
            context,
            icon: Icons.folder_open,
            label: 'File Manager',
            subtitle: 'Browse files on your device',
            onTap: () => _pickFromFiles(context),
          ),
        if (showCamera && !Platform.isWindows)
          _buildPickerOption(
            context,
            icon: Icons.camera_alt,
            label: 'Camera',
            subtitle: 'Take a new photo',
            onTap: () => _pickFromCamera(context),
          ),
      ],
    );
  }

  Widget _buildPickerOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(icon, color: Theme.of(context).colorScheme.primary),
      ),
      title: Text(label),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            )
          : null,
      trailing: Icon(
        Icons.chevron_right,
        color: Theme.of(context).colorScheme.outline,
      ),
      onTap: onTap,
    );
  }

  Future<void> _pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    try {
      // Use pickMedia to support both static images and GIFs
      final media = await picker.pickMedia();
      if (media != null) {
        if (_isValidFormat(media.path)) {
          onMediaSelected(media.path);
        } else {
          if (context.mounted) _showInvalidFormatError(context);
        }
      }
    } catch (e) {
      // Fallback to pickImage if pickMedia is not supported
      try {
        final image = await picker.pickImage(source: ImageSource.gallery);
        if (image != null) {
          if (_isValidFormat(image.path)) {
            onMediaSelected(image.path);
          } else {
            if (context.mounted) _showInvalidFormatError(context);
          }
        }
      } catch (e2) {
        if (context.mounted) {
          _showError(context, 'Failed to pick image from gallery');
        }
      }
    }
  }

  Future<void> _pickFromGifKeyboard(BuildContext context) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => const GifKeyboardScreen(),
      ),
    );

    if (result != null) {
      onMediaSelected(result);
    }
  }

  Future<void> _pickFromCamera(BuildContext context) async {
    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        onMediaSelected(image.path);
      }
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Failed to capture image');
      }
    }
  }

  Future<void> _pickFromFiles(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedExtensions,
      );

      if (result != null && result.files.single.path != null) {
        final path = result.files.single.path!;
        if (_isValidFormat(path)) {
          onMediaSelected(path);
        } else {
          if (context.mounted) _showInvalidFormatError(context);
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showError(context, 'Failed to pick file');
      }
    }
  }

  bool _isValidFormat(String path) {
    return ImageUtils.isSupportedFormat(path);
  }

  void _showInvalidFormatError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Unsupported format. Please select: ${AppConstants.supportedExtensions.join(", ")}',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}

class MediaPickerDialog extends StatelessWidget {
  final Function(String) onMediaSelected;

  const MediaPickerDialog({
    super.key,
    required this.onMediaSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Image or GIF'),
      content: MediaPickerWidget(
        onMediaSelected: (path) {
          Navigator.of(context).pop();
          onMediaSelected(path);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  static Future<String?> show(BuildContext context) async {
    String? selectedPath;
    await showDialog(
      context: context,
      builder: (context) => MediaPickerDialog(
        onMediaSelected: (path) {
          selectedPath = path;
        },
      ),
    );
    return selectedPath;
  }
}
