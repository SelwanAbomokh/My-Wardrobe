import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../closet_item.dart';
import '../models/donation_post.dart';

class DonationPostService {
  DonationPostService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('donationPosts');

  User? get currentUser => _auth.currentUser;

  Stream<List<DonationPost>> streamDonationPosts() {
    return _posts
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(DonationPost.fromFirestore).toList());
  }

  Future<void> createDonationPost({
    required ClosetItem piece,
    required String title,
    required String description,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('You need to be logged in to create donation posts.');
    }

    final doc = _posts.doc();
    await doc.set({
      'id': doc.id,
      'userId': user.uid,
      'userName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'You'),
      'userPhotoUrl': user.photoURL,
      'title': title.trim(),
      'description': description.trim(),
      'pieceId': piece.id,
      'pieceName': piece.name,
      'imageUrl': piece.imagePath,
      'imageBase64': piece.imageBase64,
      'category': piece.category,
      'size': null,
      'condition': piece.notes.trim().isNotEmpty ? piece.notes.trim() : null,
      'color': piece.color,
      'season': piece.season,
      'isDonated': piece.isDonationReady,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateDonationStatus({
    required String postId,
    required bool isDonated,
  }) async {
    await _posts.doc(postId).update({
      'isDonated': isDonated,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteDonationPost({
    required String postId,
  }) async {
    await _posts.doc(postId).delete();
  }
}
