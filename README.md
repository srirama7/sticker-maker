# Sticker Maker

A cross-platform Flutter app that converts images and GIFs into WhatsApp-compatible stickers.

## Features

- Convert static images (JPG, PNG, WEBP) to WhatsApp stickers
- Convert animated GIFs to animated WhatsApp stickers
- Crop and edit images before conversion
- Create and manage multiple sticker packs
- Add stickers directly to WhatsApp (Android only)
- WhatsApp-style chat preview
- Dark/Light mode support
- Export stickers as WEBP files (Windows)

## Screenshots

*Coming soon*

## Requirements

### WhatsApp Sticker Specifications

| Type | Dimensions | Max Size | Duration |
|------|-----------|----------|----------|
| Static Sticker | 512x512 px | 100 KB | - |
| Animated Sticker | 512x512 px | 500 KB | 3 seconds |
| Tray Icon | 96x96 px | 50 KB | - |

- Minimum 3 stickers per pack
- Maximum 30 stickers per pack
- Format: WEBP

## Getting Started

### Prerequisites

- Flutter SDK (3.2.0 or later)
- Android Studio / VS Code with Flutter extensions
- For Android: Android SDK 21+
- For Windows: Windows 10 SDK

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/srirama7/sticker-maker.git
   cd sticker-maker
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   # For Android
   flutter run -d android

   # For Windows
   flutter run -d windows
   ```

## Building

### Android APK

```bash
# Debug APK
flutter build apk --debug

# Release APK
flutter build apk --release

# Split APKs by ABI (smaller file size)
flutter build apk --split-per-abi --release
```

The APK will be generated at:
- `build/app/outputs/flutter-apk/app-release.apk`

### Windows MSIX

1. Install the `msix` package:
   ```bash
   flutter pub add msix --dev
   ```

2. Add MSIX configuration to `pubspec.yaml`:
   ```yaml
   msix_config:
     display_name: Sticker Maker
     publisher_display_name: srirama7
     identity_name: StickerMaker
     msix_version: 1.0.0.0
     logo_path: assets/icons/app_icon.png
   ```

3. Build MSIX:
   ```bash
   flutter pub run msix:create
   ```

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # MaterialApp configuration
├── screens/
│   ├── home_screen.dart      # Main screen with pack list
│   ├── pack_manager_screen.dart  # Create/edit packs
│   ├── sticker_pack_screen.dart  # View pack contents
│   ├── sticker_editor_screen.dart # Edit stickers
│   └── qr_code_screen.dart   # QR code to source
├── widgets/
│   ├── media_picker_widget.dart  # Image selection
│   ├── sticker_preview.dart  # Sticker display
│   ├── crop_widget.dart      # Image cropping
│   ├── sticker_grid.dart     # Sticker grid layout
│   └── chat_bubble_preview.dart  # WhatsApp preview
├── services/
│   ├── image_converter_service.dart  # Static image conversion
│   ├── gif_converter_service.dart    # GIF conversion
│   ├── whatsapp_sticker_service.dart # WhatsApp integration
│   ├── storage_service.dart  # Local storage
│   └── permission_service.dart # Permissions
├── models/
│   ├── sticker.dart          # Sticker model
│   ├── sticker_pack.dart     # Pack model
│   └── conversion_settings.dart # Settings
├── providers/
│   ├── sticker_pack_provider.dart # Pack state
│   └── theme_provider.dart   # Theme state
└── utils/
    ├── constants.dart        # App constants
    ├── image_utils.dart      # Image helpers
    └── file_utils.dart       # File helpers
```

## WhatsApp Integration (Android)

The app uses Android's Content Provider to share sticker packs with WhatsApp:

1. **StickerContentProvider** - Exposes sticker pack data
2. **MainActivity** - Handles WhatsApp intents

### How it works:

1. User creates a sticker pack with at least 3 stickers
2. Taps "Add to WhatsApp" button
3. App sends an intent to WhatsApp with pack identifier
4. WhatsApp queries the Content Provider for sticker data
5. User confirms adding the pack in WhatsApp

## Windows Limitations

WhatsApp Desktop does **not** support third-party sticker packs. The Windows version allows:
- Creating and managing sticker packs
- Exporting stickers as WEBP files
- Viewing the QR code to download the Android app

## Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| provider | ^6.1.1 | State management |
| image_picker | ^1.0.7 | Image selection |
| image | ^4.1.7 | Image processing |
| ffmpeg_kit_flutter_full_gpl | ^6.0.3 | GIF to WEBP conversion |
| crop_your_image | ^1.0.2 | Image cropping |
| flutter_image_compress | ^2.1.0 | Image compression |
| qr_flutter | ^4.1.0 | QR code generation |
| shared_preferences | ^2.2.2 | Local storage |
| permission_handler | ^11.3.0 | Runtime permissions |
| path_provider | ^2.1.2 | File system paths |
| uuid | ^4.3.3 | Unique IDs |
| file_picker | ^6.1.1 | File selection |

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is open source. See the repository for license details.

## Acknowledgments

- WhatsApp Sticker API documentation
- Flutter team for the amazing framework
- FFmpeg for media processing capabilities

## Contact

- GitHub: [@srirama7](https://github.com/srirama7)
- Project: [https://github.com/srirama7/sticker-maker](https://github.com/srirama7/sticker-maker)
