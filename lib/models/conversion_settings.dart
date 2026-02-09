class ConversionSettings {
  final int targetWidth;
  final int targetHeight;
  final int maxFileSizeStatic;
  final int maxFileSizeAnimated;
  final int maxDurationMs;
  final int quality;
  final bool addPadding;
  final int paddingSize;

  static const ConversionSettings whatsAppSticker = ConversionSettings(
    targetWidth: 512,
    targetHeight: 512,
    maxFileSizeStatic: 100 * 1024, // 100 KB
    maxFileSizeAnimated: 500 * 1024, // 500 KB
    maxDurationMs: 3000, // 3 seconds
    quality: 80,
    addPadding: false,
    paddingSize: 0,
  );

  static const ConversionSettings trayIcon = ConversionSettings(
    targetWidth: 96,
    targetHeight: 96,
    maxFileSizeStatic: 50 * 1024, // 50 KB
    maxFileSizeAnimated: 50 * 1024,
    maxDurationMs: 0,
    quality: 90,
    addPadding: false,
    paddingSize: 0,
  );

  const ConversionSettings({
    this.targetWidth = 512,
    this.targetHeight = 512,
    this.maxFileSizeStatic = 100 * 1024,
    this.maxFileSizeAnimated = 500 * 1024,
    this.maxDurationMs = 3000,
    this.quality = 80,
    this.addPadding = false,
    this.paddingSize = 16,
  });

  ConversionSettings copyWith({
    int? targetWidth,
    int? targetHeight,
    int? maxFileSizeStatic,
    int? maxFileSizeAnimated,
    int? maxDurationMs,
    int? quality,
    bool? addPadding,
    int? paddingSize,
  }) {
    return ConversionSettings(
      targetWidth: targetWidth ?? this.targetWidth,
      targetHeight: targetHeight ?? this.targetHeight,
      maxFileSizeStatic: maxFileSizeStatic ?? this.maxFileSizeStatic,
      maxFileSizeAnimated: maxFileSizeAnimated ?? this.maxFileSizeAnimated,
      maxDurationMs: maxDurationMs ?? this.maxDurationMs,
      quality: quality ?? this.quality,
      addPadding: addPadding ?? this.addPadding,
      paddingSize: paddingSize ?? this.paddingSize,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'targetWidth': targetWidth,
      'targetHeight': targetHeight,
      'maxFileSizeStatic': maxFileSizeStatic,
      'maxFileSizeAnimated': maxFileSizeAnimated,
      'maxDurationMs': maxDurationMs,
      'quality': quality,
      'addPadding': addPadding,
      'paddingSize': paddingSize,
    };
  }

  factory ConversionSettings.fromJson(Map<String, dynamic> json) {
    return ConversionSettings(
      targetWidth: json['targetWidth'] as int? ?? 512,
      targetHeight: json['targetHeight'] as int? ?? 512,
      maxFileSizeStatic: json['maxFileSizeStatic'] as int? ?? 100 * 1024,
      maxFileSizeAnimated: json['maxFileSizeAnimated'] as int? ?? 500 * 1024,
      maxDurationMs: json['maxDurationMs'] as int? ?? 3000,
      quality: json['quality'] as int? ?? 80,
      addPadding: json['addPadding'] as bool? ?? false,
      paddingSize: json['paddingSize'] as int? ?? 16,
    );
  }
}
