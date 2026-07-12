import 'package:alu_connect/core/constants.dart';
import 'package:alu_connect/features/applications/data/application.dart';
import 'package:alu_connect/features/opportunities/data/opportunity.dart';
import 'package:alu_connect/features/startups/data/startup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Opportunity mapping', () {
    test('round-trips through toMap/fromMap', () {
      const opp = Opportunity(
        id: 'o1',
        startupId: 's1',
        startupName: 'Acme',
        title: 'Flutter Intern',
        category: OpportunityCategory.softwareDevelopment,
        description: 'Build things',
        skills: ['Flutter', 'Dart'],
        commitment: Commitment.partTime,
        location: 'Kigali',
        startupVerified: true,
        applicantCount: 3,
      );
      final restored = Opportunity.fromMap('o1', opp.toMap());
      expect(restored.title, 'Flutter Intern');
      expect(restored.category, OpportunityCategory.softwareDevelopment);
      expect(restored.commitment, Commitment.partTime);
      expect(restored.skills, ['Flutter', 'Dart']);
      expect(restored.startupVerified, isTrue);
      expect(restored.applicantCount, 3);
    });
  });

  group('Startup verification enum', () {
    test('defaults unknown status to pending', () {
      expect(VerificationStatus.fromName('bogus'), VerificationStatus.pending);
      expect(
        VerificationStatus.fromName('verified'),
        VerificationStatus.verified,
      );
    });
  });

  group('ApplicationStatus', () {
    test('accepted and rejected are terminal', () {
      expect(ApplicationStatus.accepted.isTerminal, isTrue);
      expect(ApplicationStatus.rejected.isTerminal, isTrue);
      expect(ApplicationStatus.reviewing.isTerminal, isFalse);
    });
  });
}
