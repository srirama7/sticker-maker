import 'dart:convert';

class Sticker {
  final String id;
  final String filePath;
  final String? originalPath;
  final bool isAnimated;
  final int fileSize;
  final List<String> emojis;
  final DateTime createdAt;

  Sticker({
    required this.id,
    required this.filePath,
    this.originalPath,
    this.isAnimated = false,
    this.fileSize = 0,
    this.emojis = const ['😀'],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Sticker copyWith({
    String? id,
    String? filePath,
    String? originalPath,
    bool? isAnimated,
    int? fileSize,
    List<String>? emojis,
    DateTime? createdAt,
  }) {
    return Sticker(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      originalPath: originalPath ?? this.originalPath,
      isAnimated: isAnimated ?? this.isAnimated,
      fileSize: fileSize ?? this.fileSize,
      emojis: emojis ?? this.emojis,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'originalPath': originalPath,
      'isAnimated': isAnimated,
      'fileSize': fileSize,
      'emojis': emojis,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Sticker.fromJson(Map<String, dynamic> json) {
    return Sticker(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      originalPath: json['originalPath'] as String?,
      isAnimated: json['isAnimated'] as bool? ?? false,
      fileSize: json['fileSize'] as int? ?? 0,
      emojis: (json['emojis'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['😀'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toWhatsAppJson() {
    return {
      'image_file': filePath.split('/').last,
      'emojis': emojis,
    };
  }

  @override
  String toString() => 'Sticker(id: $id, filePath: $filePath, isAnimated: $isAnimated)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Sticker && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
