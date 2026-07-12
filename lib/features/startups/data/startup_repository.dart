import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import 'startup.dart';

/// CRUD + queries for startups and their verification lifecycle.
class StartupRepository {
  StartupRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FsPaths.startups);

  Future<String> create(Startup startup) async {
    final ref = await _col.add(startup.toMap());
    return ref.id;
  }

  Future<void> update(Startup startup) async {
    await _col.doc(startup.id).set(startup.toMap(), SetOptions(merge: true));
  }

  Stream<Startup?> watch(String id) {
    return _col.doc(id).snapshots().map(
      (s) => s.exists ? Startup.fromMap(s.id, s.data()!) : null,
    );
  }

  /// One-shot fetch. Use this (not `startupProvider(id).future`) for
  /// fire-and-forget reads inside callbacks: reading a stream provider's
  /// `.future` without an active listener never resolves under Riverpod 3's
  /// pause-when-unlistened behaviour.
  Future<Startup?> fetch(String id) async {
    final s = await _col.doc(id).get();
    return s.exists ? Startup.fromMap(s.id, s.data()!) : null;
  }

  /// A founder's startups (they may run more than one).
  Stream<List<Startup>> watchByFounder(String founderId) {
    return _col.where('founderId', isEqualTo: founderId).snapshots().map(
      (q) => q.docs.map((d) => Startup.fromMap(d.id, d.data())).toList(),
    );
  }

  /// Admin queue: startups awaiting review, oldest first.
  Stream<List<Startup>> watchPending() {
    return _col
        .where('status', isEqualTo: VerificationStatus.pending.name)
        .snapshots()
        .map(
          (q) => q.docs.map((d) => Startup.fromMap(d.id, d.data())).toList()
            ..sort(
              (a, b) => (a.createdAt ?? DateTime.now()).compareTo(
                b.createdAt ?? DateTime.now(),
              ),
            ),
        );
  }

  /// Admin action: approve or reject a startup, recording the reviewer.
  Future<void> setVerification({
    required String startupId,
    required VerificationStatus status,
    required String reviewerUid,
    String? rejectionReason,
  }) async {
    await _col.doc(startupId).update({
      'status': status.name,
      'reviewedBy': reviewerUid,
      'rejectionReason': rejectionReason,
    });
  }
}

final startupRepositoryProvider = Provider<StartupRepository>((ref) {
  return StartupRepository(ref.watch(firestoreProvider));
});

/// Live single startup by id.
final startupProvider = StreamProvider.family<Startup?, String>((ref, id) {
  return ref.watch(startupRepositoryProvider).watch(id);
});

/// Startups owned by a founder.
final founderStartupsProvider =
    StreamProvider.family<List<Startup>, String>((ref, founderId) {
  return ref.watch(startupRepositoryProvider).watchByFounder(founderId);
});

/// Admin verification queue.
final pendingStartupsProvider = StreamProvider<List<Startup>>((ref) {
  return ref.watch(startupRepositoryProvider).watchPending();
});
