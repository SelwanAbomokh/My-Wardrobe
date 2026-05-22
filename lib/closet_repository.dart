import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_config.dart';
import 'closet_item.dart';

class ClosetRepository extends ChangeNotifier {
  ClosetRepository._();

  static final ClosetRepository instance = ClosetRepository._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<ClosetItem> _items = [];
  final Map<String, String?> _imageCache = {};
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _itemsSubscription;
  bool _initialized = false;

  List<ClosetItem> get items => List.unmodifiable(_items);

  int get totalItems => _items.length;
  int get favoritesCount => _items.where((item) => item.isFavorite).length;
  int get donationReadyCount =>
      _items.where((item) => item.isDonationReady).length;
  int get mostWornCount => _items.isEmpty
      ? 0
      : _items.map((item) => item.wearCount).reduce((a, b) => a > b ? a : b);

  List<ClosetItem> get favorites =>
      _items.where((item) => item.isFavorite).toList(growable: false);

  List<ClosetItem> byCategory(String category) {
    return _items.where((item) => item.category == category).toList();
  }

  List<ClosetItem> byCollectionId(String collectionId) {
    return _items
        .where((item) => item.collectionId == collectionId)
        .toList(growable: false);
  }

  List<ClosetItem> donationCandidates() {
    return _items.where((item) => item.isDonationReady).toList();
  }

  Future<void> addItem(ClosetItem item) async {
    final user = FirebaseAuth.instance.currentUser;
    if (kDemoMode || user == null) {
      _items.insert(0, item);
      if (item.imageBase64 != null && item.imageBase64!.isNotEmpty) {
        _imageCache[item.id] = item.imageBase64;
      }
      notifyListeners();
      return;
    }

    await _itemsCollection(user.uid).doc(item.id).set({
      ...item.toMap(includeImageBase64: false),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (item.imageBase64 != null && item.imageBase64!.isNotEmpty) {
      await _imagesCollection(user.uid).doc(item.id).set({
        'imageBase64': item.imageBase64,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _imageCache[item.id] = item.imageBase64;
    }
  }

  Future<void> toggleFavorite(String id) async {
    final item = _items.firstWhere((element) => element.id == id);
    final user = FirebaseAuth.instance.currentUser;
    if (kDemoMode || user == null) {
      item.isFavorite = !item.isFavorite;
      notifyListeners();
      return;
    }

    await _itemsCollection(user.uid).doc(id).update({
      'isFavorite': !item.isFavorite,
    });
  }

  Future<void> toggleDonationReady(String id) async {
    final item = _items.firstWhere((element) => element.id == id);
    final user = FirebaseAuth.instance.currentUser;
    if (kDemoMode || user == null) {
      item.isDonationReady = !item.isDonationReady;
      notifyListeners();
      return;
    }

    await _itemsCollection(user.uid).doc(id).update({
      'isDonationReady': !item.isDonationReady,
    });
  }

  Future<void> incrementWearCount(String id) async {
    final item = _items.firstWhere((element) => element.id == id);
    final user = FirebaseAuth.instance.currentUser;
    if (kDemoMode || user == null) {
      item.wearCount += 1;
      notifyListeners();
      return;
    }

    await _itemsCollection(user.uid).doc(id).update({
      'wearCount': item.wearCount + 1,
    });
  }

  Future<String?> fetchImageBase64(String itemId) async {
    if (_imageCache.containsKey(itemId)) {
      return _imageCache[itemId];
    }

    final user = FirebaseAuth.instance.currentUser;
    if (kDemoMode || user == null) {
      return null;
    }

    final snapshot = await _imagesCollection(user.uid).doc(itemId).get();
    final imageBase64 = snapshot.data()?['imageBase64'] as String?;
    _imageCache[itemId] = imageBase64;
    return imageBase64;
  }

  void ensureInitialized() {
    if (_initialized) return;
    if (kDemoMode) return;
    _initialized = true;

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      _scheduleAuthSync,
    );
    _scheduleAuthSync(FirebaseAuth.instance.currentUser);
  }

  void _scheduleAuthSync(User? user) {
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      _handleAuthChanged(user);
    });
  }

  void _handleAuthChanged(User? user) {
    _itemsSubscription?.cancel();
    _items.clear();
    _imageCache.clear();
    notifyListeners();

    if (user == null) {
      return;
    }

    _itemsSubscription = _itemsCollection(user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
          _items
            ..clear()
            ..addAll(
              snapshot.docs.map((doc) {
                final data = doc.data();
                final legacyImageBase64 = data['imageBase64'] as String?;
                if (legacyImageBase64 != null && legacyImageBase64.isNotEmpty) {
                  _imageCache[doc.id] = legacyImageBase64;
                  unawaited(_migrateLegacyImageField(
                    user.uid,
                    itemId: doc.id,
                    imageBase64: legacyImageBase64,
                  ));
                }
                return ClosetItem.fromMap(doc.id, doc.data());
              }),
            );
          notifyListeners();
        });
  }

  CollectionReference<Map<String, dynamic>> _itemsCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('closetItems');
  }

  CollectionReference<Map<String, dynamic>> _imagesCollection(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('closetItemImages');
  }

  Future<void> _migrateLegacyImageField(
    String userId, {
    required String itemId,
    required String imageBase64,
  }) async {
    await _imagesCollection(userId).doc(itemId).set({
      'imageBase64': imageBase64,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _itemsCollection(userId).doc(itemId).update({
      'imageBase64': FieldValue.delete(),
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _itemsSubscription?.cancel();
    super.dispose();
  }
}
