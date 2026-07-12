import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Thin wrapper around Firebase Cloud Messaging. Kept intentionally defensive:
/// on the stub Firebase config (or platforms without push support) permission
/// requests can throw, so everything is wrapped and failures are swallowed —
/// push is an enhancement, never a blocker for core flows.
///
/// In production a Cloud Function would send pushes on the same events that
/// write in-app notifications (see [NotificationRepository]); the FCM token
/// obtained here would be stored on the user doc for targeting.
class MessagingService {
  MessagingService(this._messaging);
  final FirebaseMessaging _messaging;

  Future<String?> init() async {
    try {
      await _messaging.requestPermission();
      final token = await _messaging.getToken();
      debugPrint('FCM token: $token');
      return token;
    } catch (e) {
      debugPrint('MessagingService init skipped: $e');
      return null;
    }
  }
}
