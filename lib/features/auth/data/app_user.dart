import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

/// A user's role determines which workflows they can access. A single account
/// can act as a student (discover/apply) or a founder (post/manage), and a
/// small set of accounts are admins who verify startups.
enum UserRole {
  student,
  founder,
  admin;

  static UserRole fromName(String? name) => UserRole.values.firstWhere(
    (r) => r.name == name,
    orElse: () => UserRole.student,
  );
}

/// Application-level user profile stored at `users/{uid}`. Kept separate from
/// the FirebaseAuth user so we can attach ALU-specific data (skills, portfolio)
/// and drive role-based routing.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.headline = '',
    this.bio = '',
    this.skills = const [],
    this.portfolioLinks = const [],
    this.photoUrl,
    this.onboarded = false,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final String headline;
  final String bio;
  final List<String> skills;
  final List<String> portfolioLinks;
  final String? photoUrl;

  /// Whether the user has finished the onboarding flow (role + profile).
  final bool onboarded;
  final DateTime? createdAt;

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      email: (map['email'] ?? '') as String,
      name: (map['name'] ?? '') as String,
      role: UserRole.fromName(map['role'] as String?),
      headline: (map['headline'] ?? '') as String,
      bio: (map['bio'] ?? '') as String,
      skills: (map['skills'] as List?)?.cast<String>() ?? const [],
      portfolioLinks:
          (map['portfolioLinks'] as List?)?.cast<String>() ?? const [],
      photoUrl: map['photoUrl'] as String?,
      onboarded: (map['onboarded'] ?? false) as bool,
      createdAt: tsToDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'email': email,
    'name': name,
    'role': role.name,
    'headline': headline,
    'bio': bio,
    'skills': skills,
    'portfolioLinks': portfolioLinks,
    'photoUrl': photoUrl,
    'onboarded': onboarded,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  AppUser copyWith({
    String? name,
    UserRole? role,
    String? headline,
    String? bio,
    List<String>? skills,
    List<String>? portfolioLinks,
    String? photoUrl,
    bool? onboarded,
  }) {
    return AppUser(
      uid: uid,
      email: email,
      name: name ?? this.name,
      role: role ?? this.role,
      headline: headline ?? this.headline,
      bio: bio ?? this.bio,
      skills: skills ?? this.skills,
      portfolioLinks: portfolioLinks ?? this.portfolioLinks,
      photoUrl: photoUrl ?? this.photoUrl,
      onboarded: onboarded ?? this.onboarded,
      createdAt: createdAt,
    );
  }
}
