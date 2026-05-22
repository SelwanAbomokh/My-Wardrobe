import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../closet_item.dart';

class ClothingItem {
  ClothingItem({
    required this.id,
    required this.name,
    required this.category,
    this.collectionId,
    this.imageUrl,
    this.imageBase64,
    this.color,
    this.style,
    this.occasion,
    this.season,
    this.notes,
  });

  final String id;
  final String name;
  final String category;
  final String? collectionId;
  final String? imageUrl;
  final String? imageBase64;
  final String? color;
  final String? style;
  final String? occasion;
  final String? season;
  final String? notes;

  Uint8List? _decodedImageBytes;

  String get normalizedCategory {
    final lower = category.toLowerCase();
    if (lower.contains('top') || lower.contains('shirt') || lower.contains('blouse')) {
      return 'top';
    }
    if (lower.contains('bottom') ||
        lower.contains('pant') ||
        lower.contains('skirt') ||
        lower.contains('trouser')) {
      return 'bottom';
    }
    if (lower.contains('shoe') || lower.contains('sneaker') || lower.contains('heel')) {
      return 'shoes';
    }
    if (lower.contains('jacket') ||
        lower.contains('coat') ||
        lower.contains('outerwear')) {
      return 'outerwear';
    }
    if (lower.contains('accessory') ||
        lower.contains('hijab') ||
        lower.contains('scarf') ||
        lower.contains('hat') ||
        lower.contains('bag')) {
      return 'accessory';
    }
    if (lower.contains('dress')) {
      return 'top';
    }
    return lower;
  }

  Uint8List? get decodedImageBytes {
    final encoded = imageBase64;
    if (encoded == null || encoded.isEmpty) {
      return null;
    }

    return _decodedImageBytes ??= base64Decode(encoded);
  }

  bool matchesCollectionTokens(Iterable<String> tokens) {
    if (tokens.isEmpty) return true;
    final haystack = <String>[
      name,
      category,
      collectionId ?? '',
      color ?? '',
      style ?? '',
      occasion ?? '',
      season ?? '',
      notes ?? '',
    ].join(' ').toLowerCase();

    return tokens.any((token) => haystack.contains(token.toLowerCase()));
  }

  ImageSourceKind get imageSourceKind {
    if (decodedImageBytes != null) return ImageSourceKind.memory;
    if (imageUrl != null && imageUrl!.startsWith('http')) return ImageSourceKind.network;
    if (imageUrl != null && imageUrl!.isNotEmpty) return ImageSourceKind.file;
    return ImageSourceKind.none;
  }

  File? get imageFile {
    final path = imageUrl;
    if (path == null || path.isEmpty) return null;
    return File(path);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'collectionId': collectionId,
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
      'color': color,
      'style': style,
      'occasion': occasion,
      'season': season,
      'notes': notes,
    };
  }

  factory ClothingItem.fromFirestore(String id, Map<String, dynamic> map) {
    final resolvedCategory =
        (map['categoryName'] as String?) ?? (map['category'] as String?) ?? '';

    return ClothingItem(
      id: id,
      name: (map['name'] ?? '') as String,
      category: resolvedCategory,
      collectionId: map['collectionId'] as String?,
      imageUrl: (map['imageUrl'] as String?) ?? (map['imagePath'] as String?),
      imageBase64: map['imageBase64'] as String?,
      color: map['color'] as String?,
      style: map['style'] as String?,
      occasion: map['occasion'] as String?,
      season: map['season'] as String?,
      notes: map['notes'] as String?,
    );
  }

  factory ClothingItem.fromClosetItem(ClosetItem item) {
    return ClothingItem(
      id: item.id,
      name: item.name,
      category: item.category,
      collectionId: item.collectionId,
      imageUrl: item.imagePath,
      imageBase64: item.imageBase64,
      color: item.color,
      style: item.occasion,
      occasion: item.occasion,
      season: item.season,
      notes: item.notes,
    );
  }
}

enum ImageSourceKind {
  memory,
  file,
  network,
  none,
}
