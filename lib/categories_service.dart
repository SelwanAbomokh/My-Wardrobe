import 'package:cloud_firestore/cloud_firestore.dart';

class CategoriesService {
  CategoriesService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _categories(String userId) {
    return _firestore.collection('users').doc(userId).collection('categories');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamCategories(String userId) {
    return _categories(userId).orderBy('createdAt').snapshots();
  }

  Future<String> addCategory({
    required String userId,
    required String name,
  }) async {
    final trimmedName = name.trim();
    final normalized = trimmedName.toLowerCase();

    final existing = await _categories(userId)
        .where('nameLower', isEqualTo: normalized)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return existing.docs.first.id;
    }

    final doc = _categories(userId).doc();
    await doc.set({
      'name': trimmedName,
      'nameLower': normalized,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }
}
