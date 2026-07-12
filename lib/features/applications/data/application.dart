import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/firestore_utils.dart';

/// The review pipeline a student's application moves through. Founders advance
/// applications along this funnel; students see live status updates.
enum ApplicationStatus {
  submitted,
  reviewing,
  shortlisted,
  accepted,
  rejected;

  static ApplicationStatus fromName(String? name) =>
      ApplicationStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => ApplicationStatus.submitted,
      );

  String get label => switch (this) {
    ApplicationStatus.submitted => 'Submitted',
    ApplicationStatus.reviewing => 'Reviewing',
    ApplicationStatus.shortlisted => 'Shortlisted',
    ApplicationStatus.accepted => 'Accepted',
    ApplicationStatus.rejected => 'Not selected',
  };

  bool get isTerminal =>
      this == ApplicationStatus.accepted || this == ApplicationStatus.rejected;
}

/// A student's application at `applications/{id}`. Denormalises opportunity and
/// student fields so both the student tracker and the founder review board can
/// render from a single query without extra lookups.
class Application {
  const Application({
    required this.id,
    required this.opportunityId,
    required this.opportunityTitle,
    required this.startupId,
    required this.studentId,
    required this.studentName,
    required this.founderId,
    this.studentHeadline = '',
    this.studentSkills = const [],
    this.coverNote = '',
    this.status = ApplicationStatus.submitted,
    this.matchScore = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String opportunityId;
  final String opportunityTitle;
  final String startupId;
  final String studentId;
  final String studentName;
  final String founderId;
  final String studentHeadline;
  final List<String> studentSkills;
  final String coverNote;
  final ApplicationStatus status;

  /// Cached skill-match percentage (0-100) at time of applying, so founders can
  /// sort by fit without recomputing.
  final int matchScore;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Application.fromMap(String id, Map<String, dynamic> map) {
    return Application(
      id: id,
      opportunityId: (map['opportunityId'] ?? '') as String,
      opportunityTitle: (map['opportunityTitle'] ?? '') as String,
      startupId: (map['startupId'] ?? '') as String,
      studentId: (map['studentId'] ?? '') as String,
      studentName: (map['studentName'] ?? '') as String,
      founderId: (map['founderId'] ?? '') as String,
      studentHeadline: (map['studentHeadline'] ?? '') as String,
      studentSkills: (map['studentSkills'] as List?)?.cast<String>() ?? const [],
      coverNote: (map['coverNote'] ?? '') as String,
      status: ApplicationStatus.fromName(map['status'] as String?),
      matchScore: (map['matchScore'] ?? 0) as int,
      createdAt: tsToDate(map['createdAt']),
      updatedAt: tsToDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'opportunityId': opportunityId,
    'opportunityTitle': opportunityTitle,
    'startupId': startupId,
    'studentId': studentId,
    'studentName': studentName,
    'founderId': founderId,
    'studentHeadline': studentHeadline,
    'studentSkills': studentSkills,
    'coverNote': coverNote,
    'status': status.name,
    'matchScore': matchScore,
    'createdAt': createdAt != null
        ? Timestamp.fromDate(createdAt!)
        : FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
