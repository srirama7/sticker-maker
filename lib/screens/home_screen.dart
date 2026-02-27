import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sticker_pack.dart';
import '../providers/sticker_pack_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import 'pack_manager_screen.dart';
import 'qr_code_screen.dart';
import 'sticker_pack_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StickerPackProvider>().loadPacks();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'View Source Code',
            onPressed: () => _navigateToQrCode(context),
          ),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
                tooltip: themeProvider.isDarkMode
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
                onPressed: () => themeProvider.toggleTheme(),
              );
            },
          ),
        ],
      ),
      body: Consumer<StickerPackProvider>(
        builder: (context, packProvider, _) {
          if (packProvider.isLoading && packProvider.packs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (packProvider.error != null && packProvider.packs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(packProvider.error!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => packProvider.loadPacks(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (packProvider.packs.isEmpty) {
            return _buildEmptyState(context);
          }

          return _buildPackList(context, packProvider);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToPackManager(context),
        icon: const Icon(Icons.add),
        label: const Text('New Pack'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.paddingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sticky_note_2_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'Welcome to ${AppConstants.appName}!',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Create your first sticker pack to get started.\n'
              'Convert images and GIFs into WhatsApp stickers.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _navigateToPackManager(context),
              icon: const Icon(Icons.add),
              label: const Text('Create Sticker Pack'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackList(BuildContext context, StickerPackProvider packProvider) {
    return ListView.builder(
      padding: const EdgeInsets.only(
        left: AppDimens.paddingM,
        right: AppDimens.paddingM,
        top: AppDimens.paddingM,
        bottom: 80, // Space for FAB
      ),
      itemCount: packProvider.packs.length,
      itemBuilder: (context, index) {
        final pack = packProvider.packs[index];
        return _buildPackCard(context, pack, packProvider);
      },
    );
  }

  Widget _buildPackCard(
    BuildContext context,
    StickerPack pack,
    StickerPackProvider packProvider,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppDimens.paddingM),
      child: InkWell(
        onTap: () => _navigateToPackScreen(context, pack.identifier),
        borderRadius: BorderRadius.circular(AppDimens.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.paddingM),
          child: Row(
            children: [
              // Tray icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppDimens.radiusM),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimens.radiusM),
                  child: _buildTrayIcon(pack.trayImageFile),
                ),
              ),
              const SizedBox(width: AppDimens.paddingM),
              // Pack info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack.name,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'by ${pack.publisher}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.image,
                          size: 16,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${pack.stickerCount} stickers',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.outline,
                                  ),
                        ),
                        if (!pack.isValid) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Min 3 needed',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.orange,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Arrow
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrayIcon(String path) {
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.image,
          size: 32,
          color: Theme.of(context).colorScheme.outline,
        );
      },
    );
  }

  void _navigateToPackManager(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PackManagerScreen()),
    );
  }

  void _navigateToPackScreen(BuildContext context, String packId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StickerPackScreen(packId: packId),
      ),
    );
  }

  void _navigateToQrCode(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const QrCodeScreen()),
    );
  }
}
