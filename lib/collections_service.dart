import 'package:cloud_firestore/cloud_firestore.dart';

class CollectionsService {
  CollectionsService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _collections(String userId) {
    return _firestore.collection('users').doc(userId).collection('collections');
  }

  CollectionReference<Map<String, dynamic>> _pieces(String userId) {
    return _firestore.collection('users').doc(userId).collection('closetItems');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamCollections(String userId) {
    return _collections(userId).orderBy('createdAt').snapshots();
  }

  Future<void> ensureDefaultCollections({required String userId}) async {
    final snapshot = await _collections(userId).get();
    if (snapshot.docs.isNotEmpty) {
      final defaults = <String, String>{
        'default_1': 'Tops',
        'default_2': 'Pants',
        'default_3': 'Accessories',
        'default_4': 'Shoes',
      };

      final batch = _firestore.batch();
      var needsUpdate = false;

      for (final doc in snapshot.docs) {
        final expectedName = defaults[doc.id];
        if (expectedName == null) continue;

        final currentName = (doc.data()['name'] as String?)?.trim() ?? '';
        if (currentName.isEmpty ||
            currentName == 'Collection ${doc.id.split('_').last}') {
          needsUpdate = true;
          batch.update(doc.reference, {
            'name': expectedName,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      if (needsUpdate) {
        await batch.commit();
      }
      return;
    }

    final batch = _firestore.batch();
    const defaults = ['Tops', 'Pants', 'Accessories', 'Shoes'];
    for (var i = 0; i < defaults.length; i++) {
      batch.set(_collections(userId).doc('default_${i + 1}'), {
        'name': defaults[i],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> addCollection({required String userId, required String name}) {
    return _collections(userId).add({
      'name': name.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCollection({
    required String userId,
    required String collectionId,
    required String name,
  }) {
    return _collections(userId).doc(collectionId).update({
      'name': name.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCollection({
    required String userId,
    required String collectionId,
  }) async {
    final linkedPieces = await _pieces(
      userId,
    ).where('collectionId', isEqualTo: collectionId).get();

    final batch = _firestore.batch();
    for (final piece in linkedPieces.docs) {
      batch.update(piece.reference, {
        'collectionId': FieldValue.delete(),
        'collectionName': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.delete(_collections(userId).doc(collectionId));
    await batch.commit();
  }
}
