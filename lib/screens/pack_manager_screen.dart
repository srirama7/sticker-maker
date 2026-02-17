import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sticker_pack_provider.dart';
import '../utils/constants.dart';
import '../widgets/media_picker_widget.dart';
import 'sticker_pack_screen.dart';

class PackManagerScreen extends StatefulWidget {
  final String? editPackId;

  const PackManagerScreen({super.key, this.editPackId});

  @override
  State<PackManagerScreen> createState() => _PackManagerScreenState();
}

class _PackManagerScreenState extends State<PackManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _publisherController = TextEditingController();
  String? _trayImagePath;
  bool _isCreating = false;

  bool get isEditing => widget.editPackId != null;

  @override
  void initState() {
    super.initState();
    _publisherController.text = AppConstants.defaultPublisher;

    if (isEditing) {
      _loadPackData();
    }
  }

  void _loadPackData() {
    final packProvider = context.read<StickerPackProvider>();
    final pack = packProvider.packs.firstWhere(
      (p) => p.identifier == widget.editPackId,
    );
    _nameController.text = pack.name;
    _publisherController.text = pack.publisher;
    _trayImagePath = pack.trayImageFile;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _publisherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Pack' : 'Create Sticker Pack'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.paddingM),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tray Icon
              _buildTrayIconSection(),
              const SizedBox(height: AppDimens.paddingL),

              // Pack Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Pack Name',
                  hintText: 'My Awesome Stickers',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a pack name';
                  }
                  if (value.trim().length < 3) {
                    return 'Name must be at least 3 characters';
                  }
                  return null;
                },
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: AppDimens.paddingM),

              // Publisher
              TextFormField(
                controller: _publisherController,
                decoration: const InputDecoration(
                  labelText: 'Publisher / Author',
                  hintText: 'Your Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter publisher name';
                  }
                  return null;
                },
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: AppDimens.paddingL),

              // Info Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimens.paddingM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'WhatsApp Requirements',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildRequirement('Minimum ${AppConstants.minStickersPerPack} stickers per pack'),
                      _buildRequirement('Maximum ${AppConstants.maxStickersPerPack} stickers per pack'),
                      _buildRequirement('Stickers must be 512x512 pixels'),
                      _buildRequirement('Tray icon must be 96x96 pixels'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimens.paddingL),

              // Create Button
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isCreating ? null : _createOrUpdatePack,
                  child: _isCreating
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Save Changes' : 'Create Pack'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrayIconSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tray Icon',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'This icon appears in the WhatsApp sticker tray (96x96 px)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
        const SizedBox(height: AppDimens.paddingM),
        Center(
          child: GestureDetector(
            onTap: _selectTrayIcon,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppDimens.radiusL),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: _trayImagePath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppDimens.radiusL - 2),
                      child: Image.file(
                        File(_trayImagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildPlaceholder();
                        },
                      ),
                    )
                  : _buildPlaceholder(),
            ),
          ),
        ),
        if (_trayImagePath == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: Text(
                'Tap to select icon',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 40,
          color: Theme.of(context).colorScheme.outline,
        ),
        const SizedBox(height: 4),
        Text(
          'Select Icon',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }

  Widget _buildRequirement(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 16,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _selectTrayIcon() async {
    final path = await MediaPickerDialog.show(context);
    if (path != null) {
      setState(() {
        _trayImagePath = path;
      });
    }
  }

  Future<void> _createOrUpdatePack() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_trayImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a tray icon'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    final packProvider = context.read<StickerPackProvider>();

    if (isEditing) {
      final success = await packProvider.updatePackInfo(
        packId: widget.editPackId!,
        name: _nameController.text.trim(),
        publisher: _publisherController.text.trim(),
      );

      setState(() => _isCreating = false);

      if (!mounted) return;
      if (success) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pack updated successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(packProvider.error ?? 'Failed to update pack'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      final pack = await packProvider.createPack(
        name: _nameController.text.trim(),
        publisher: _publisherController.text.trim(),
        trayImagePath: _trayImagePath!,
      );

      setState(() => _isCreating = false);

      if (!mounted) return;
      if (pack != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => StickerPackScreen(packId: pack.identifier),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(packProvider.error ?? 'Failed to create pack'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
