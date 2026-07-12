import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/firebase_providers.dart';
import '../../opportunities/data/opportunity.dart';

/// Bookmarks stored at `users/{uid}/bookmarks/{opportunityId}`. We store a
/// snapshot of the opportunity so the saved list renders instantly and still
/// shows something sensible even if the original posting is later closed.
class BookmarkRepository {
  BookmarkRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection(FsPaths.users).doc(uid).collection(FsPaths.bookmarks);

  Future<void> toggle(String uid, Opportunity opp) async {
    final ref = _col(uid).doc(opp.id);
    final existing = await ref.get();
    if (existing.exists) {
      await ref.delete();
    } else {
      await ref.set({
        ...opp.toMap(),
        'bookmarkedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<Set<String>> watchIds(String uid) {
    return _col(uid).snapshots().map((q) => q.docs.map((d) => d.id).toSet());
  }

  Stream<List<Opportunity>> watchAll(String uid) {
    return _col(uid).snapshots().map(
      (q) => q.docs.map((d) => Opportunity.fromMap(d.id, d.data())).toList(),
    );
  }
}

final bookmarkRepositoryProvider = Provider<BookmarkRepository>((ref) {
  return BookmarkRepository(ref.watch(firestoreProvider));
});

/// Set of bookmarked opportunity ids for quick "is saved?" lookups in lists.
final bookmarkIdsProvider = StreamProvider.family<Set<String>, String>((
  ref,
  uid,
) {
  return ref.watch(bookmarkRepositoryProvider).watchIds(uid);
});

final bookmarksProvider =
    StreamProvider.family<List<Opportunity>, String>((ref, uid) {
  return ref.watch(bookmarkRepositoryProvider).watchAll(uid);
});
