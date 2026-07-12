import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

import '../../../core/constants.dart';

/// An internship/role posted by a startup at `opportunities/{id}`.
///
/// We denormalise a few startup fields (name, logo, verified flag) onto each
/// opportunity. This is a deliberate scalability trade-off: the discovery feed
/// is read far more often than startups change, so denormalising avoids an
/// N+1 read (one extra startup fetch per card) and lets the feed render from a
/// single query. Writes keep these fields in sync via the repository.
class Opportunity {
  const Opportunity({
    required this.id,
    required this.startupId,
    required this.startupName,
    required this.title,
    required this.category,
    required this.description,
    this.skills = const [],
    this.commitment = Commitment.flexible,
    this.location = 'Remote',
    this.isOpen = true,
    this.startupVerified = false,
    this.startupLogoUrl,
    this.applicantCount = 0,
    this.createdAt,
  });

  final String id;
  final String startupId;
  final String startupName;
  final String title;
  final OpportunityCategory category;
  final String description;
  final List<String> skills;
  final Commitment commitment;
  final String location;
  final bool isOpen;
  final bool startupVerified;
  final String? startupLogoUrl;
  final int applicantCount;
  final DateTime? createdAt;

  factory Opportunity.fromMap(String id, Map<String, dynamic> map) {
    return Opportunity(
      id: id,
      startupId: (map['startupId'] ?? '') as String,
      startupName: (map['startupName'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      category: OpportunityCategory.fromName(map['category'] as String?),
      description: (map['description'] ?? '') as String,
      skills: (map['skills'] as List?)?.cast<String>() ?? const [],
      commitment: Commitment.fromName(map['commitment'] as String?),
      location: (map['location'] ?? 'Remote') as String,
      isOpen: (map['isOpen'] ?? true) as bool,
      startupVerified: (map['startupVerified'] ?? false) as bool,
      startupLogoUrl: map['startupLogoUrl'] as String?,
      applicantCount: (map['applicantCount'] ?? 0) as int,
      createdAt: tsToDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'startupId': startupId,
    'startupName': startupName,
    'title': title,
    'category': category.name,
    'description': description,
    'skills': skills,
    'commitment': commitment.name,
    'location': location,
    'isOpen': isOpen,
    'startupVerified': startupVerified,
    'startupLogoUrl': startupLogoUrl,
    'applicantCount': applicantCount,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  Opportunity copyWith({
    String? title,
    OpportunityCategory? category,
    String? description,
    List<String>? skills,
    Commitment? commitment,
    String? location,
    bool? isOpen,
    bool? startupVerified,
    String? startupLogoUrl,
    int? applicantCount,
  }) {
    return Opportunity(
      id: id,
      startupId: startupId,
      startupName: startupName,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      skills: skills ?? this.skills,
      commitment: commitment ?? this.commitment,
      location: location ?? this.location,
      isOpen: isOpen ?? this.isOpen,
      startupVerified: startupVerified ?? this.startupVerified,
      startupLogoUrl: startupLogoUrl ?? this.startupLogoUrl,
      applicantCount: applicantCount ?? this.applicantCount,
      createdAt: createdAt,
    );
  }
}
