import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

/// In-app notification stored at `users/{uid}/notifications/{id}`. Written by
/// the app when meaningful events happen (new application, status change, new
/// matching opportunity). FCM push is layered on top of the same events.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.route,
    this.read = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;

  /// Optional deep-link route to open when tapped.
  final String? route;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      title: (map['title'] ?? '') as String,
      body: (map['body'] ?? '') as String,
      route: map['route'] as String?,
      read: (map['read'] ?? false) as bool,
      createdAt: tsToDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'body': body,
    'route': route,
    'read': read,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
