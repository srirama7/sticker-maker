import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../utils/constants.dart';
import '../utils/image_utils.dart';

class MediaPickerWidget extends StatelessWidget {
  final Function(String) onMediaSelected;
  final bool showGallery;
  final bool showCamera;
  final bool showFilePicker;

  const MediaPickerWidget({
    super.key,
    required this.onMediaSelected,
    this.showGallery = true,
    this.showCamera = true,
    this.showFilePicker = true,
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
            label: 'Gallery',
            onTap: () => _pickFromGallery(context),
          ),
        if (showCamera && !Platform.isWindows)
          _buildPickerOption(
            context,
            icon: Icons.camera_alt,
            label: 'Camera',
            onTap: () => _pickFromCamera(context),
          ),
        if (showFilePicker)
          _buildPickerOption(
            context,
            icon: Icons.folder_open,
            label: 'File Manager',
            onTap: () => _pickFromFiles(context),
          ),
      ],
    );
  }

  Widget _buildPickerOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(label),
      onTap: onTap,
    );
  }

  Future<void> _pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        if (_isValidFormat(image.path)) {
          onMediaSelected(image.path);
        } else {
          _showInvalidFormatError(context);
        }
      }
    } catch (e) {
      _showError(context, 'Failed to pick image from gallery');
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
      _showError(context, 'Failed to capture image');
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
          _showInvalidFormatError(context);
        }
      }
    } catch (e) {
      _showError(context, 'Failed to pick file');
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
      title: const Text('Select Image'),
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
