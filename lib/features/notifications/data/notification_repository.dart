import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import 'app_notification.dart';

/// Writes and reads in-app notifications under `users/{uid}/notifications`.
/// In production the same events would trigger FCM via a Cloud Function; here
/// the app writes the notification doc directly and FCM is scaffolded in
/// [MessagingService].
class NotificationRepository {
  NotificationRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection(FsPaths.users).doc(uid).collection(FsPaths.notifications);

  Future<void> push({
    required String uid,
    required String title,
    required String body,
    String? route,
  }) async {
    await _col(uid).add(
      AppNotification(id: '', title: title, body: body, route: route).toMap(),
    );
  }

  Stream<List<AppNotification>> watch(String uid) {
    return _col(uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (q) =>
              q.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList(),
        );
  }

  Stream<int> watchUnreadCount(String uid) {
    return _col(uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((q) => q.docs.length);
  }

  Future<void> markRead(String uid, String id) async {
    await _col(uid).doc(id).update({'read': true});
  }

  Future<void> markAllRead(String uid) async {
    final unread = await _col(uid).where('read', isEqualTo: false).get();
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(firestoreProvider));
});

final notificationsProvider =
    StreamProvider.family<List<AppNotification>, String>((ref, uid) {
  return ref.watch(notificationRepositoryProvider).watch(uid);
});

final unreadCountProvider = StreamProvider.family<int, String>((ref, uid) {
  return ref.watch(notificationRepositoryProvider).watchUnreadCount(uid);
});
