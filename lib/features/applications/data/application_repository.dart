import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import '../../notifications/data/notification_repository.dart';
import 'application.dart';

/// Applications pipeline. Submitting an application also atomically bumps the
/// opportunity's applicant counter and notifies the founder.
class ApplicationRepository {
  ApplicationRepository(this._db, this._notifications);
  final FirebaseFirestore _db;
  final NotificationRepository _notifications;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FsPaths.applications);

  /// Whether this student already applied to this opportunity (prevents dupes).
  Future<bool> hasApplied({
    required String opportunityId,
    required String studentId,
  }) async {
    final q = await _col
        .where('opportunityId', isEqualTo: opportunityId)
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();
    return q.docs.isNotEmpty;
  }

  Future<void> submit({
    required Application application,
    required String founderId,
  }) async {
    final batch = _db.batch();
    final appRef = _col.doc();
    batch.set(appRef, application.toMap());

    final oppRef =
        _db.collection(FsPaths.opportunities).doc(application.opportunityId);
    batch.update(oppRef, {'applicantCount': FieldValue.increment(1)});
    await batch.commit();

    // Notify the founder out-of-band; failure here must not surface as an
    // application-submission error, since the application above already
    // committed successfully.
    try {
      await _notifications.push(
        uid: founderId,
        title: 'New application',
        body: '${application.studentName} applied to '
            '"${application.opportunityTitle}"',
        route: '/founder/applicants/${application.opportunityId}',
      );
    } catch (_) {
      // Best-effort notification; the application itself already succeeded.
    }
  }

  /// Founder moves an application along the pipeline; the student is notified.
  Future<void> updateStatus({
    required Application application,
    required ApplicationStatus status,
  }) async {
    await _col.doc(application.id).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _notifications.push(
      uid: application.studentId,
      title: 'Application update',
      body: '"${application.opportunityTitle}" is now ${status.label}.',
      route: '/applications',
    );
  }

  /// A student's applications across all startups (their tracker).
  Stream<List<Application>> watchByStudent(String studentId) {
    return _col.where('studentId', isEqualTo: studentId).snapshots().map(
      (q) => q.docs.map((d) => Application.fromMap(d.id, d.data())).toList()
        ..sort(
          (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
            a.createdAt ?? DateTime.now(),
          ),
        ),
    );
  }

  /// Applications for a single opportunity (founder review board).
  /// [founderId] must be passed so the query includes it as a constraint —
  /// Firestore's static rule analysis requires the query to constrain every
  /// field checked by the read rule; without it the whole query is denied.
  Stream<List<Application>> watchByOpportunity(
    String opportunityId, {
    required String founderId,
  }) {
    return _col
        .where('opportunityId', isEqualTo: opportunityId)
        .where('founderId', isEqualTo: founderId)
        .snapshots()
        .map(
          (q) => q.docs
              .map((d) => Application.fromMap(d.id, d.data()))
              .toList()
            ..sort((a, b) => b.matchScore.compareTo(a.matchScore)),
        );
  }

  /// All applications to a startup (dashboard analytics).
  /// [founderId] is required for the same query-rules reason as above.
  Stream<List<Application>> watchByStartup(
    String startupId, {
    required String founderId,
  }) {
    return _col
        .where('startupId', isEqualTo: startupId)
        .where('founderId', isEqualTo: founderId)
        .snapshots()
        .map(
          (q) => q.docs.map((d) => Application.fromMap(d.id, d.data())).toList(),
        );
  }
}

final applicationRepositoryProvider = Provider<ApplicationRepository>((ref) {
  return ApplicationRepository(
    ref.watch(firestoreProvider),
    ref.watch(notificationRepositoryProvider),
  );
});

final studentApplicationsProvider =
    StreamProvider.family<List<Application>, String>((ref, studentId) {
  return ref.watch(applicationRepositoryProvider).watchByStudent(studentId);
});

// Parameters are (opportunityId, founderId).
final opportunityApplicationsProvider =
    StreamProvider.family<List<Application>, (String, String)>((ref, args) {
  return ref
      .watch(applicationRepositoryProvider)
      .watchByOpportunity(args.$1, founderId: args.$2);
});

// Parameters are (startupId, founderId).
final startupApplicationsProvider =
    StreamProvider.family<List<Application>, (String, String)>((ref, args) {
  return ref
      .watch(applicationRepositoryProvider)
      .watchByStartup(args.$1, founderId: args.$2);
});
