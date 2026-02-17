import 'package:flutter/material.dart';
import '../models/sticker.dart';
import '../utils/constants.dart';
import 'sticker_preview.dart';

class StickerGrid extends StatelessWidget {
  final List<Sticker> stickers;
  final Function(Sticker)? onStickerTap;
  final Function(Sticker)? onStickerLongPress;
  final bool showAddButton;
  final VoidCallback? onAddPressed;
  final int crossAxisCount;
  final double spacing;
  final bool isEditing;
  final Set<String>? selectedIds;

  const StickerGrid({
    super.key,
    required this.stickers,
    this.onStickerTap,
    this.onStickerLongPress,
    this.showAddButton = false,
    this.onAddPressed,
    this.crossAxisCount = AppDimens.stickerGridCrossAxisCount,
    this.spacing = AppDimens.stickerGridSpacing,
    this.isEditing = false,
    this.selectedIds,
  });

  @override
  Widget build(BuildContext context) {
    final itemCount = stickers.length + (showAddButton ? 1 : 0);

    if (itemCount == 0) {
      return _buildEmptyState(context);
    }

    return GridView.builder(
      padding: const EdgeInsets.all(AppDimens.paddingM),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: 1.0,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (showAddButton && index == 0) {
          return _buildAddButton(context);
        }

        final stickerIndex = showAddButton ? index - 1 : index;
        final sticker = stickers[stickerIndex];
        final isSelected = selectedIds?.contains(sticker.id) ?? false;

        return _buildStickerItem(context, sticker, isSelected);
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'No stickers yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first sticker',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
          if (onAddPressed != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add),
              label: const Text('Add Sticker'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddButton(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppDimens.radiusM),
      child: InkWell(
        onTap: onAddPressed,
        borderRadius: BorderRadius.circular(AppDimens.radiusM),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
              width: 2,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
            borderRadius: BorderRadius.circular(AppDimens.radiusM),
          ),
          child: Icon(
            Icons.add,
            size: 32,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildStickerItem(BuildContext context, Sticker sticker, bool isSelected) {
    return Stack(
      children: [
        StickerPreview(
          sticker: sticker,
          size: double.infinity,
          onTap: () => onStickerTap?.call(sticker),
          onLongPress: () => onStickerLongPress?.call(sticker),
          showBorder: true,
          showAnimatedBadge: true,
        ),
        if (isEditing)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
          ),
      ],
    );
  }
}

class StickerGridSliver extends StatelessWidget {
  final List<Sticker> stickers;
  final Function(Sticker)? onStickerTap;
  final Function(Sticker)? onStickerLongPress;
  final bool showAddButton;
  final VoidCallback? onAddPressed;
  final int crossAxisCount;
  final double spacing;

  const StickerGridSliver({
    super.key,
    required this.stickers,
    this.onStickerTap,
    this.onStickerLongPress,
    this.showAddButton = false,
    this.onAddPressed,
    this.crossAxisCount = AppDimens.stickerGridCrossAxisCount,
    this.spacing = AppDimens.stickerGridSpacing,
  });

  @override
  Widget build(BuildContext context) {
    final itemCount = stickers.length + (showAddButton ? 1 : 0);

    return SliverPadding(
      padding: const EdgeInsets.all(AppDimens.paddingM),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: 1.0,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (showAddButton && index == 0) {
              return _buildAddButton(context);
            }

            final stickerIndex = showAddButton ? index - 1 : index;
            final sticker = stickers[stickerIndex];

            return StickerPreview(
              sticker: sticker,
              size: double.infinity,
              onTap: () => onStickerTap?.call(sticker),
              onLongPress: () => onStickerLongPress?.call(sticker),
            );
          },
          childCount: itemCount,
        ),
      ),
    );
  }

  Widget _buildAddButton(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppDimens.radiusM),
      child: InkWell(
        onTap: onAddPressed,
        borderRadius: BorderRadius.circular(AppDimens.radiusM),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(AppDimens.radiusM),
          ),
          child: Icon(
            Icons.add,
            size: 32,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
