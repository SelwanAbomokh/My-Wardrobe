import 'dart:convert';
import 'dart:typed_data';

class ClosetItem {
  ClosetItem({
    required this.id,
    required this.name,
    required this.category,
    this.collectionId,
    this.collectionName,
    this.categoryId,
    this.categoryName,
    required this.color,
    required this.occasion,
    required this.season,
    this.notes = '',
    this.imagePath,
    this.imageBase64,
    this.isFavorite = false,
    this.isDonationReady = false,
    this.wearCount = 0,
  });

  final String id;
  final String name;
  final String category;
  final String? collectionId;
  final String? collectionName;
  final String? categoryId;
  final String? categoryName;
  final String color;
  final String occasion;
  final String season;
  final String notes;
  final String? imagePath;
  final String? imageBase64;
  bool isFavorite;
  bool isDonationReady;
  int wearCount;
  Uint8List? _decodedImageBytes;

  Uint8List? get decodedImageBytes {
    final encoded = imageBase64;
    if (encoded == null || encoded.isEmpty) {
      return null;
    }

    return _decodedImageBytes ??= base64Decode(encoded);
  }

  Map<String, dynamic> toMap({bool includeImageBase64 = true}) {
    final map = <String, dynamic>{
      'name': name,
      'category': category,
      'categoryId': categoryId,
      'categoryName': categoryName ?? category,
      'collectionId': collectionId,
      'collectionName': collectionName,
      'color': color,
      'occasion': occasion,
      'season': season,
      'notes': notes,
      'imagePath': imagePath,
      'isFavorite': isFavorite,
      'isDonationReady': isDonationReady,
      'wearCount': wearCount,
    };

    if (includeImageBase64) {
      map['imageBase64'] = imageBase64;
    }

    return map;
  }

  factory ClosetItem.fromMap(String id, Map<String, dynamic> map) {
    final resolvedCategory = (map['categoryName'] ?? map['category'] ?? 'Other')
        as String;

    return ClosetItem(
      id: id,
      name: (map['name'] ?? '') as String,
      category: resolvedCategory,
      collectionId: map['collectionId'] as String?,
      collectionName: map['collectionName'] as String?,
      categoryId: map['categoryId'] as String?,
      categoryName: resolvedCategory,
      color: (map['color'] ?? 'Neutral') as String,
      occasion: (map['occasion'] ?? 'Casual') as String,
      season: (map['season'] ?? 'All Season') as String,
      notes: (map['notes'] ?? '') as String,
      imagePath: map['imagePath'] as String?,
      imageBase64: map['imageBase64'] as String?,
      isFavorite: (map['isFavorite'] ?? false) as bool,
      isDonationReady: (map['isDonationReady'] ?? false) as bool,
      wearCount: (map['wearCount'] ?? 0) as int,
    );
  }
}
