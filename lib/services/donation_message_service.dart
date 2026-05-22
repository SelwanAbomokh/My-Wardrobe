import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DonationMessageService {
  DonationMessageService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('donationChats');

  String buildChatId({
    required String postId,
    required String ownerId,
    required String otherUserId,
  }) {
    final ids = [ownerId, otherUserId]..sort();
    return '${postId}_${ids.first}_${ids.last}';
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamInboxChats() {
    final user = currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    return _chats
        .where('participantIds', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
          final docs = snapshot.docs.toList();
          docs.sort((a, b) {
            final aTime = a.data()['lastMessageAt'] as Timestamp?;
            final bTime = b.data()['lastMessageAt'] as Timestamp?;
            final aMs = aTime?.millisecondsSinceEpoch ?? 0;
            final bMs = bTime?.millisecondsSinceEpoch ?? 0;
            return bMs.compareTo(aMs);
          });
          return docs;
        });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamChatMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<String> sendMessage({
    required String ownerId,
    required String ownerName,
    required String postId,
    required String postTitle,
    required String message,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('You need to be logged in to send a message.');
    }

    final chatId = buildChatId(
      postId: postId,
      ownerId: ownerId,
      otherUserId: user.uid,
    );

    final senderName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'Someone');
    final trimmedMessage = message.trim();

    await _chats.doc(chatId).set({
      'chatId': chatId,
      'postId': postId,
      'postTitle': postTitle,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'participantIds': [ownerId, user.uid],
      'participantNames': {
        ownerId: ownerName,
        user.uid: senderName,
      },
      'lastMessage': trimmedMessage,
      'lastSenderId': user.uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _chats.doc(chatId).collection('messages').add({
      'senderId': user.uid,
      'senderName': senderName,
      'senderEmail': user.email,
      'message': trimmedMessage,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return chatId;
  }
}
