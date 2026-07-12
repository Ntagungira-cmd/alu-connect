import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import 'opportunity.dart';

/// Queries and writes for opportunities. The public discovery feed only ever
/// surfaces opportunities that are open AND belong to a verified startup; that
/// invariant is enforced here in the query and again in security rules.
class OpportunityRepository {
  OpportunityRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FsPaths.opportunities);

  Future<String> create(Opportunity opp) async {
    final ref = await _col.add(opp.toMap());
    return ref.id;
  }

  Future<void> update(Opportunity opp) async {
    await _col.doc(opp.id).set(opp.toMap(), SetOptions(merge: true));
  }

  Future<void> setOpen(String id, bool isOpen) async {
    await _col.doc(id).update({'isOpen': isOpen});
  }

  Stream<Opportunity?> watch(String id) {
    return _col.doc(id).snapshots().map(
      (s) => s.exists ? Opportunity.fromMap(s.id, s.data()!) : null,
    );
  }

  /// Public discovery feed: open + verified, newest first. Filtering by
  /// category/skill/text is applied client-side on this live stream so the
  /// results stay real-time as founders post (see discovery controller).
  Stream<List<Opportunity>> watchDiscoverable() {
    return _col
        .where('isOpen', isEqualTo: true)
        .where('startupVerified', isEqualTo: true)
        .snapshots()
        .map(
          (q) => q.docs.map((d) => Opportunity.fromMap(d.id, d.data())).toList()
            ..sort(
              (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
                a.createdAt ?? DateTime.now(),
              ),
            ),
        );
  }

  /// All opportunities for a startup (founder management view).
  Stream<List<Opportunity>> watchByStartup(String startupId) {
    return _col.where('startupId', isEqualTo: startupId).snapshots().map(
      (q) => q.docs.map((d) => Opportunity.fromMap(d.id, d.data())).toList()
        ..sort(
          (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
            a.createdAt ?? DateTime.now(),
          ),
        ),
    );
  }

  /// When a startup is verified/edited, keep denormalised fields fresh on all
  /// its opportunities in one batch.
  Future<void> syncStartupFields({
    required String startupId,
    required String startupName,
    required bool verified,
    String? logoUrl,
  }) async {
    final q = await _col.where('startupId', isEqualTo: startupId).get();
    final batch = _db.batch();
    for (final d in q.docs) {
      batch.update(d.reference, {
        'startupName': startupName,
        'startupVerified': verified,
        'startupLogoUrl': logoUrl,
      });
    }
    await batch.commit();
  }
}

final opportunityRepositoryProvider = Provider<OpportunityRepository>((ref) {
  return OpportunityRepository(ref.watch(firestoreProvider));
});

final opportunityProvider =
    StreamProvider.family<Opportunity?, String>((ref, id) {
  return ref.watch(opportunityRepositoryProvider).watch(id);
});

/// Raw discoverable feed before any client-side filtering.
final discoverableOpportunitiesProvider =
    StreamProvider<List<Opportunity>>((ref) {
  return ref.watch(opportunityRepositoryProvider).watchDiscoverable();
});

final startupOpportunitiesProvider =
    StreamProvider.family<List<Opportunity>, String>((ref, startupId) {
  return ref.watch(opportunityRepositoryProvider).watchByStartup(startupId);
});
