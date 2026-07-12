import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/failure.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/validators.dart';
import 'app_user.dart';

/// Handles authentication and the `users/{uid}` profile document. The ALU
/// domain rule is enforced here for fast client feedback and again in Firestore
/// security rules as the authoritative check.
class AuthRepository {
  AuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection(FsPaths.users).doc(uid);

  /// Emits the current FirebaseAuth user (null when signed out).
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Live profile stream for the given uid. Null until the profile exists.
  Stream<AppUser?> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map(
      (snap) =>
          snap.exists ? AppUser.fromMap(snap.id, snap.data()!) : null,
    );
  }

  Future<void> signUp({required String email, required String password}) async {
    final normalized = email.trim().toLowerCase();
    if (!Validators.isAluEmail(normalized)) {
      throw const AppFailure(
        'Only ALU accounts (@alustudent.com) can register.',
      );
    }
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      // Minimal profile; onboarding fills in role + details.
      final uid = cred.user!.uid;
      await _userDoc(uid).set(
        AppUser(
          uid: uid,
          email: normalized,
          name: '',
          role: UserRole.student,
          onboarded: false,
        ).toMap(),
      );
    } on FirebaseAuthException catch (e) {
      throw AppFailure(authErrorMessage(e.code), code: e.code);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    final normalized = email.trim().toLowerCase();
    if (!Validators.isAluEmail(normalized)) {
      throw const AppFailure('Please sign in with your ALU email.');
    }
    try {
      await _auth.signInWithEmailAndPassword(
        email: normalized,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppFailure(authErrorMessage(e.code), code: e.code);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw AppFailure(authErrorMessage(e.code), code: e.code);
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Persists onboarding + profile edits. Uses merge so partial updates are
  /// safe and never clobber unrelated fields.
  Future<void> saveProfile(AppUser user) async {
    await _userDoc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});

/// Raw FirebaseAuth state. The router listens to this to gate navigation.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// The signed-in user's application profile, or null. Drives role-based routing
/// and onboarding gating.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchProfile(authUser.uid);
});
