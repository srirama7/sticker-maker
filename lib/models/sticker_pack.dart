import 'sticker.dart';

class StickerPack {
  final String identifier;
  final String name;
  final String publisher;
  final String trayImageFile;
  final String? publisherWebsite;
  final String? privacyPolicyWebsite;
  final String? licenseAgreementWebsite;
  final List<Sticker> stickers;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const int minStickers = 3;
  static const int maxStickers = 30;

  StickerPack({
    required this.identifier,
    required this.name,
    required this.publisher,
    required this.trayImageFile,
    this.publisherWebsite,
    this.privacyPolicyWebsite,
    this.licenseAgreementWebsite,
    List<Sticker>? stickers,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : stickers = stickers ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isValid => stickers.length >= minStickers;
  bool get isFull => stickers.length >= maxStickers;
  bool get canAddSticker => stickers.length < maxStickers;
  int get stickerCount => stickers.length;
  bool get hasAnimatedStickers => stickers.any((s) => s.isAnimated);

  StickerPack copyWith({
    String? identifier,
    String? name,
    String? publisher,
    String? trayImageFile,
    String? publisherWebsite,
    String? privacyPolicyWebsite,
    String? licenseAgreementWebsite,
    List<Sticker>? stickers,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StickerPack(
      identifier: identifier ?? this.identifier,
      name: name ?? this.name,
      publisher: publisher ?? this.publisher,
      trayImageFile: trayImageFile ?? this.trayImageFile,
      publisherWebsite: publisherWebsite ?? this.publisherWebsite,
      privacyPolicyWebsite: privacyPolicyWebsite ?? this.privacyPolicyWebsite,
      licenseAgreementWebsite:
          licenseAgreementWebsite ?? this.licenseAgreementWebsite,
      stickers: stickers ?? this.stickers,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'identifier': identifier,
      'name': name,
      'publisher': publisher,
      'tray_image_file': trayImageFile,
      'publisher_website': publisherWebsite ?? '',
      'privacy_policy_website': privacyPolicyWebsite ?? '',
      'license_agreement_website': licenseAgreementWebsite ?? '',
      'stickers': stickers.map((s) => s.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StickerPack.fromJson(Map<String, dynamic> json) {
    return StickerPack(
      identifier: json['identifier'] as String,
      name: json['name'] as String,
      publisher: json['publisher'] as String,
      trayImageFile: json['tray_image_file'] as String,
      publisherWebsite: json['publisher_website'] as String?,
      privacyPolicyWebsite: json['privacy_policy_website'] as String?,
      licenseAgreementWebsite: json['license_agreement_website'] as String?,
      stickers: (json['stickers'] as List<dynamic>?)
              ?.map((s) => Sticker.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toWhatsAppJson() {
    return {
      'identifier': identifier,
      'name': name,
      'publisher': publisher,
      'tray_image_file': trayImageFile.split('/').last,
      'publisher_website': publisherWebsite ?? '',
      'privacy_policy_website': privacyPolicyWebsite ?? '',
      'license_agreement_website': licenseAgreementWebsite ?? '',
      'image_data_version': '1',
      'avoid_cache': false,
      'animated_sticker_pack': hasAnimatedStickers,
      'stickers': stickers.map((s) => s.toWhatsAppJson()).toList(),
    };
  }

  @override
  String toString() =>
      'StickerPack(identifier: $identifier, name: $name, stickers: ${stickers.length})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StickerPack && other.identifier == identifier;
  }

  @override
  int get hashCode => identifier.hashCode;
}
