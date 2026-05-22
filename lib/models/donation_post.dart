import 'package:cloud_firestore/cloud_firestore.dart';

class DonationPost {
  DonationPost({
    required this.id,
    required this.userId,
    required this.userName,
    required this.title,
    required this.description,
    this.pieceId,
    this.pieceName,
    this.imagePath,
    this.imageBase64,
    this.category,
    this.size,
    this.condition,
    this.color,
    this.season,
    this.authorPhotoUrl,
    this.isDonated = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String title;
  final String description;
  final String? pieceId;
  final String? pieceName;
  final String? imagePath;
  final String? imageBase64;
  final String? category;
  final String? size;
  final String? condition;
  final String? color;
  final String? season;
  final String? authorPhotoUrl;
  final bool isDonated;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'title': title,
      'description': description,
      'pieceId': pieceId,
      'pieceName': pieceName,
      'imagePath': imagePath,
      'imageBase64': imageBase64,
      'category': category,
      'size': size,
      'condition': condition,
      'color': color,
      'season': season,
      'authorPhotoUrl': authorPhotoUrl,
      'isDonated': isDonated,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  factory DonationPost.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final map = doc.data() ?? const <String, dynamic>{};
    final created = map['createdAt'];
    final updated = map['updatedAt'];

    return DonationPost(
      id: doc.id,
      userId: (map['userId'] ?? map['ownerId'] ?? '') as String,
      userName: (map['userName'] ?? map['authorName'] ?? 'Unknown user') as String,
      title: (map['title'] ?? map['pieceName'] ?? 'Donation Post') as String,
      description: (map['description'] ?? '') as String,
      pieceId: map['pieceId'] as String?,
      pieceName: map['pieceName'] as String?,
      imagePath: (map['imageUrl'] as String?) ?? (map['imagePath'] as String?),
      imageBase64: map['imageBase64'] as String?,
      category: (map['category'] as String?) ?? (map['pieceCategory'] as String?),
      size: map['size'] as String?,
      condition: map['condition'] as String?,
      color: (map['color'] as String?) ?? (map['pieceColor'] as String?),
      season: (map['season'] as String?) ?? (map['pieceSeason'] as String?),
      authorPhotoUrl:
          (map['authorPhotoUrl'] as String?) ?? (map['userPhotoUrl'] as String?),
      isDonated: (map['isDonated'] ?? false) as bool,
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}
