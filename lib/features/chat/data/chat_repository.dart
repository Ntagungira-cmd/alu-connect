import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import 'chat_models.dart';

/// Real-time 1:1 messaging between founders and students.
class ChatRepository {
  ChatRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection(FsPaths.chats);

  /// Ensures a chat doc exists between two users and returns its id.
  Future<String> openChat({
    required String currentUid,
    required String currentName,
    required String otherUid,
    required String otherName,
    String? context,
    String opportunityTitle = '',
  }) async {
    final id = Chat.idFor(currentUid, otherUid, context: context);
    final ref = _chats.doc(id);
    // Use a transaction so the document is only written when it doesn't yet
    // exist, avoiding a separate get() that would be denied under strict rules.
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(
          ref,
          Chat(
            id: id,
            participantIds: [currentUid, otherUid],
            participantNames: {currentUid: currentName, otherUid: otherName},
            opportunityTitle: opportunityTitle,
          ).toMap(),
        );
      }
    });
    return id;
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final batch = _db.batch();
    final msgRef =
        _chats.doc(chatId).collection(FsPaths.messages).doc();
    batch.set(
      msgRef,
      Message(id: '', senderId: senderId, text: trimmed).toMap(),
    );
    batch.set(_chats.doc(chatId), {
      'lastMessage': trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Stream<List<Chat>> watchChats(String uid) {
    return _chats
        .where('participantIds', arrayContains: uid)
        .snapshots()
        .map(
          (q) => q.docs.map((d) => Chat.fromMap(d.id, d.data())).toList()
            ..sort(
              (a, b) => (b.updatedAt ?? DateTime.now()).compareTo(
                a.updatedAt ?? DateTime.now(),
              ),
            ),
        );
  }

  Stream<List<Message>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection(FsPaths.messages)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((q) => q.docs.map((d) => Message.fromMap(d.id, d.data())).toList());
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.watch(firestoreProvider));
});

final chatsProvider = StreamProvider.family<List<Chat>, String>((ref, uid) {
  return ref.watch(chatRepositoryProvider).watchChats(uid);
});

final messagesProvider =
    StreamProvider.family<List<Message>, String>((ref, chatId) {
  return ref.watch(chatRepositoryProvider).watchMessages(chatId);
});
