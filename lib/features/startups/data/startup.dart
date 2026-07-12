import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

/// Startup verification lifecycle. This is the trust backbone of the platform:
/// a startup is created in [pending] and only its opportunities become
/// discoverable once an admin moves it to [verified]. Rejected startups get a
/// reason and can resubmit.
enum VerificationStatus {
  pending,
  verified,
  rejected;

  static VerificationStatus fromName(String? name) =>
      VerificationStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => VerificationStatus.pending,
      );

  String get label => switch (this) {
    VerificationStatus.pending => 'Pending review',
    VerificationStatus.verified => 'Verified',
    VerificationStatus.rejected => 'Rejected',
  };
}

/// A student-led startup at `startups/{id}`. Owned by [founderId]; other ALU
/// students can be listed as [memberIds].
class Startup {
  const Startup({
    required this.id,
    required this.name,
    required this.founderId,
    this.tagline = '',
    this.description = '',
    this.sector = '',
    this.website = '',
    this.logoUrl,
    this.memberIds = const [],
    this.status = VerificationStatus.pending,
    this.rejectionReason,
    this.reviewedBy,
    this.createdAt,
  });

  final String id;
  final String name;
  final String founderId;
  final String tagline;
  final String description;
  final String sector;
  final String website;
  final String? logoUrl;
  final List<String> memberIds;
  final VerificationStatus status;
  final String? rejectionReason;
  final String? reviewedBy;
  final DateTime? createdAt;

  bool get isVerified => status == VerificationStatus.verified;

  factory Startup.fromMap(String id, Map<String, dynamic> map) {
    return Startup(
      id: id,
      name: (map['name'] ?? '') as String,
      founderId: (map['founderId'] ?? '') as String,
      tagline: (map['tagline'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      sector: (map['sector'] ?? '') as String,
      website: (map['website'] ?? '') as String,
      logoUrl: map['logoUrl'] as String?,
      memberIds: (map['memberIds'] as List?)?.cast<String>() ?? const [],
      status: VerificationStatus.fromName(map['status'] as String?),
      rejectionReason: map['rejectionReason'] as String?,
      reviewedBy: map['reviewedBy'] as String?,
      createdAt: tsToDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'founderId': founderId,
    'tagline': tagline,
    'description': description,
    'sector': sector,
    'website': website,
    'logoUrl': logoUrl,
    'memberIds': memberIds,
    'status': status.name,
    'rejectionReason': rejectionReason,
    'reviewedBy': reviewedBy,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
  };

  Startup copyWith({
    String? name,
    String? tagline,
    String? description,
    String? sector,
    String? website,
    String? logoUrl,
    List<String>? memberIds,
    VerificationStatus? status,
    String? rejectionReason,
    String? reviewedBy,
  }) {
    return Startup(
      id: id,
      name: name ?? this.name,
      founderId: founderId,
      tagline: tagline ?? this.tagline,
      description: description ?? this.description,
      sector: sector ?? this.sector,
      website: website ?? this.website,
      logoUrl: logoUrl ?? this.logoUrl,
      memberIds: memberIds ?? this.memberIds,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      createdAt: createdAt,
    );
  }
}
