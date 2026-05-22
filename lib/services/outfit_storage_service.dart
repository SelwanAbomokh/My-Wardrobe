import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/outfit_model.dart';

class OutfitStorageService {
  OutfitStorageService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Future<void> saveOutfit(OutfitModel outfit) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('You need to be logged in to save outfits.');
    }

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('savedOutfits')
        .doc(outfit.id)
        .set({
      ...outfit.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'isFavorite': false,
    });
  }

  Future<void> favoriteOutfit(OutfitModel outfit) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('You need to be logged in to favorite outfits.');
    }

    final data = {
      ...outfit.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'isFavorite': true,
    };

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('favoriteOutfits')
        .doc(outfit.id)
        .set(data);

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('savedOutfits')
        .doc(outfit.id)
        .set(data, SetOptions(merge: true));
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamSavedOutfits() {
    final user = currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('savedOutfits')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamFavoriteOutfits() {
    final user = currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('favoriteOutfits')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
