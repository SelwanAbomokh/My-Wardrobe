import 'clothing_item.dart';

class OutfitSlotModel {
  OutfitSlotModel({
    required this.collectionId,
    required this.collectionName,
    this.piece,
  });

  final String collectionId;
  final String collectionName;
  final ClothingItem? piece;

  Map<String, dynamic> toMap() {
    return {
      'collectionId': collectionId,
      'collectionName': collectionName,
      'pieceId': piece?.id,
      'pieceName': piece?.name,
      'pieceImageUrl': piece?.imageUrl,
    };
  }
}

class OutfitModel {
  OutfitModel({
    required this.id,
    this.top,
    this.bottom,
    this.shoes,
    this.outerwear,
    this.accessory,
    this.collectionsUsed = const [],
    this.slots = const [],
    this.isFavorite = false,
  });

  final String id;
  final ClothingItem? top;
  final ClothingItem? bottom;
  final ClothingItem? shoes;
  final ClothingItem? outerwear;
  final ClothingItem? accessory;
  final List<String> collectionsUsed;
  final List<OutfitSlotModel> slots;
  final bool isFavorite;

  bool get hasCorePieces => slots.isNotEmpty || (top != null || bottom != null || shoes != null);

  Map<String, dynamic> toMap() {
    final slotNames = slots
        .map((slot) => slot.piece?.name)
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .toList(growable: false);

    return {
      'topId': top?.id,
      'bottomId': bottom?.id,
      'shoesId': shoes?.id,
      'outerwearId': outerwear?.id,
      'accessoryId': accessory?.id,
      'topName': top?.name ?? (slotNames.isNotEmpty ? slotNames.first : null),
      'bottomName': bottom?.name ?? (slotNames.length > 1 ? slotNames[1] : null),
      'shoesName': shoes?.name ?? (slotNames.length > 2 ? slotNames[2] : null),
      'outerwearName': outerwear?.name,
      'accessoryName': accessory?.name,
      'collectionsUsed': collectionsUsed,
      'slots': slots.map((slot) => slot.toMap()).toList(growable: false),
      'isFavorite': isFavorite,
    };
  }

  factory OutfitModel.fromMap(String id, Map<String, dynamic> map) {
    return OutfitModel(
      id: id,
      collectionsUsed: List<String>.from(map['collectionsUsed'] ?? const []),
      isFavorite: (map['isFavorite'] ?? false) as bool,
    );
  }
}
