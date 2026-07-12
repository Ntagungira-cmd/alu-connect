import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

/// A 1:1 conversation between a founder and a student, keyed by a
/// deterministic id so both parties resolve the same thread. Stored at
/// `chats/{chatId}` with messages in a subcollection.
class Chat {
  const Chat({
    required this.id,
    required this.participantIds,
    this.participantNames = const {},
    this.opportunityTitle = '',
    this.lastMessage = '',
    this.updatedAt,
  });

  final String id;
  final List<String> participantIds;

  /// uid -> display name, so the list can render the other person's name.
  final Map<String, String> participantNames;
  final String opportunityTitle;
  final String lastMessage;
  final DateTime? updatedAt;

  /// Deterministic chat id from a sorted pair of uids (+ optional context),
  /// guaranteeing both users open the same document.
  static String idFor(String a, String b, {String? context}) {
    final pair = [a, b]..sort();
    final base = pair.join('_');
    return context == null ? base : '${base}_$context';
  }

  factory Chat.fromMap(String id, Map<String, dynamic> map) {
    return Chat(
      id: id,
      participantIds:
          (map['participantIds'] as List?)?.cast<String>() ?? const [],
      participantNames:
          (map['participantNames'] as Map?)?.map(
            (k, v) => MapEntry(k as String, v as String),
          ) ??
          const {},
      opportunityTitle: (map['opportunityTitle'] ?? '') as String,
      lastMessage: (map['lastMessage'] ?? '') as String,
      updatedAt: tsToDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'participantIds': participantIds,
    'participantNames': participantNames,
    'opportunityTitle': opportunityTitle,
    'lastMessage': lastMessage,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

/// A single message at `chats/{chatId}/messages/{id}`.
class Message {
  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;

  factory Message.fromMap(String id, Map<String, dynamic> map) {
    return Message(
      id: id,
      senderId: (map['senderId'] ?? '') as String,
      text: (map['text'] ?? '') as String,
      createdAt: tsToDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'text': text,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
