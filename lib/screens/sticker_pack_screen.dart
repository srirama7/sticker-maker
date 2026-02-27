import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sticker.dart';
import '../models/sticker_pack.dart';
import '../providers/sticker_pack_provider.dart';
import '../utils/constants.dart';
import '../widgets/media_picker_widget.dart';
import '../widgets/sticker_grid.dart';
import '../widgets/chat_bubble_preview.dart';
import 'sticker_editor_screen.dart';
import 'pack_manager_screen.dart';

class StickerPackScreen extends StatefulWidget {
  final String packId;

  const StickerPackScreen({super.key, required this.packId});

  @override
  State<StickerPackScreen> createState() => _StickerPackScreenState();
}

class _StickerPackScreenState extends State<StickerPackScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StickerPackProvider>().selectPack(widget.packId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StickerPackProvider>(
      builder: (context, packProvider, _) {
        final pack = packProvider.currentPack;

        if (pack == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Sticker Pack')),
            body: const Center(child: Text('Pack not found')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(pack.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit Pack Info',
                onPressed: () => _editPack(context),
              ),
              PopupMenuButton<String>(
                onSelected: (value) => _handleMenuAction(context, value),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete Pack', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              // Pack Info Header
              _buildPackHeader(context, pack, packProvider),

              // Sticker Grid
              Expanded(
                child: packProvider.isLoading && packProvider.conversionProgress > 0
                    ? _buildConversionProgress(packProvider)
                    : StickerGrid(
                        stickers: pack.stickers,
                        showAddButton: pack.canAddSticker,
                        onAddPressed: () => _addSticker(context),
                        onStickerTap: (sticker) => _viewSticker(context, sticker),
                        onStickerLongPress: (sticker) =>
                            _showStickerOptions(context, sticker),
                      ),
              ),
            ],
          ),
          bottomNavigationBar: pack.isValid
              ? _buildWhatsAppButton(context, packProvider)
              : null,
        );
      },
    );
  }

  Widget _buildPackHeader(
    BuildContext context,
    dynamic pack,
    StickerPackProvider packProvider,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingM),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor,
          ),
        ),
      ),
      child: Row(
        children: [
          // Tray Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppDimens.radiusM),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radiusM),
              child: Image.file(
                File(pack.trayImageFile),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.image,
                    color: Theme.of(context).colorScheme.outline,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: AppDimens.paddingM),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'by ${pack.publisher}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildInfoChip(
                      context,
                      Icons.image,
                      '${pack.stickerCount}/${StickerPack.maxStickers}',
                    ),
                    const SizedBox(width: 8),
                    if (pack.hasAnimatedStickers)
                      _buildInfoChip(
                        context,
                        Icons.animation,
                        'Animated',
                        color: AppColors.whatsAppGreen,
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Status
          if (!pack.isValid)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Need ${StickerPack.minStickers - pack.stickerCount} more',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.orange,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(
    BuildContext context,
    IconData icon,
    String label, {
    Color? color,
  }) {
    final chipColor = color ?? Theme.of(context).colorScheme.outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: chipColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: chipColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversionProgress(StickerPackProvider packProvider) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: CircularProgressIndicator(
              value: packProvider.conversionProgress,
              strokeWidth: 8,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Converting...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '${(packProvider.conversionProgress * 100).toStringAsFixed(0)}%',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppButton(
    BuildContext context,
    StickerPackProvider packProvider,
  ) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.paddingM),
        child: SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            onPressed: packProvider.isLoading
                ? null
                : () => _addToWhatsApp(context),
            icon: const Icon(Icons.send),
            label: const Text('Add to WhatsApp'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.whatsAppGreen,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _addSticker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(AppDimens.paddingM),
              child: Text(
                'Add Sticker',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            MediaPickerWidget(
              onMediaSelected: (path) {
                Navigator.of(sheetContext).pop();
                _navigateToEditor(context, path);
              },
            ),
            const SizedBox(height: AppDimens.paddingM),
          ],
        ),
      ),
    );
  }

  void _navigateToEditor(BuildContext context, String imagePath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StickerEditorScreen(
          imagePath: imagePath,
          packId: widget.packId,
        ),
      ),
    );
  }

  void _viewSticker(BuildContext context, Sticker sticker) {
    ChatBubblePreviewDialog.show(context, sticker.filePath);
  }

  void _showStickerOptions(BuildContext context, Sticker sticker) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.preview),
              title: const Text('Preview in Chat'),
              onTap: () {
                Navigator.pop(context);
                ChatBubblePreviewDialog.show(context, sticker.filePath);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete Sticker',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteSticker(context, sticker);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteSticker(BuildContext context, Sticker sticker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sticker'),
        content: const Text('Are you sure you want to delete this sticker?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<StickerPackProvider>().removeStickerFromPack(
                    sticker.id,
                    packId: widget.packId,
                  );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _editPack(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PackManagerScreen(editPackId: widget.packId),
      ),
    );
  }

  void _handleMenuAction(BuildContext context, String action) {
    switch (action) {
      case 'delete':
        _confirmDeletePack(context);
        break;
    }
  }

  void _confirmDeletePack(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Pack'),
        content: const Text(
          'Are you sure you want to delete this sticker pack? '
          'All stickers will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await context
                  .read<StickerPackProvider>()
                  .deletePack(widget.packId);
              if (success && context.mounted) {
                Navigator.of(context).pop(); // Return to home
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _addToWhatsApp(BuildContext context) async {
    if (!Platform.isAndroid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Adding sticker packs to WhatsApp is only supported on Android. '
            'Build and install the APK to use this feature.',
          ),
        ),
      );
      return;
    }

    final packProvider = context.read<StickerPackProvider>();

    // Ensure pack consistency before sending to WhatsApp
    await packProvider.ensurePackConsistency(packId: widget.packId);

    final result = await packProvider.addCurrentPackToWhatsApp();

    if (!context.mounted) return;

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sticker pack added to WhatsApp!'),
          backgroundColor: AppColors.whatsAppGreen,
        ),
      );
    } else {
      final errorMsg = result.error ?? 'Failed to add to WhatsApp';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Details',
            textColor: Colors.white,
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Failed to Add to WhatsApp'),
                  content: Text(
                    '$errorMsg\n\n'
                    'Tip: Try removing all stickers from this pack '
                    'and re-adding them. This will re-convert them '
                    'with the latest format fixes.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }
  }
}
