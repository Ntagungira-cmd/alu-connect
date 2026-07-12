/// App-wide constants for ALU Connect.
class AppConstants {
  AppConstants._();

  static const String appName = 'ALU Connect';

  /// Only ALU student accounts may register. Verification is enforced both in
  /// the client (fast feedback) and in Firestore security rules (source of
  /// truth). Founders and students alike sign up with an ALU identity; startups
  /// then require an additional admin approval step before going public.
  static const String aluStudentDomain = 'alustudent.com';
  static const String aluStaffDomain = 'alueducation.com';

  static const List<String> allowedEmailDomains = [
    aluStudentDomain,
    aluStaffDomain,
  ];
}

/// Firestore collection names, centralised to avoid stringly-typed drift.
class FsPaths {
  FsPaths._();

  static const String users = 'users';
  static const String startups = 'startups';
  static const String opportunities = 'opportunities';
  static const String applications = 'applications';
  static const String bookmarks = 'bookmarks';
  static const String notifications = 'notifications';
  static const String chats = 'chats';
  static const String messages = 'messages';
}

/// The functional categories a startup opportunity can belong to. These map to
/// the real support needs ALU student founders described: dev, design,
/// marketing, ops, research, business analysis, content, and community.
enum OpportunityCategory {
  softwareDevelopment('Software Development'),
  design('Design'),
  marketing('Marketing'),
  operations('Operations'),
  research('Research'),
  businessAnalysis('Business Analysis'),
  contentCreation('Content Creation'),
  communityManagement('Community Management');

  const OpportunityCategory(this.label);
  final String label;

  static OpportunityCategory fromName(String? name) =>
      OpportunityCategory.values.firstWhere(
        (c) => c.name == name,
        orElse: () => OpportunityCategory.softwareDevelopment,
      );
}

/// Expected time commitment for an opportunity.
enum Commitment {
  partTime('Part-time'),
  fullTime('Full-time'),
  projectBased('Project-based'),
  flexible('Flexible');

  const Commitment(this.label);
  final String label;

  static Commitment fromName(String? name) => Commitment.values.firstWhere(
    (c) => c.name == name,
    orElse: () => Commitment.flexible,
  );
}

/// Common skills, surfaced as tap-to-add suggestions to keep skill strings
/// reasonably normalised across users (improves match quality).
const List<String> kSkillSuggestions = [
  'Flutter',
  'React',
  'Python',
  'Node.js',
  'UI/UX Design',
  'Figma',
  'Graphic Design',
  'Digital Marketing',
  'Social Media',
  'Copywriting',
  'Content Creation',
  'Data Analysis',
  'Market Research',
  'Business Analysis',
  'Project Management',
  'Community Management',
  'Video Editing',
  'SEO',
];
