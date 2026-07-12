import 'package:alu_connect/core/utils/skill_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SkillMatch.score', () {
    test('is 100 when the student covers every required skill', () {
      expect(
        SkillMatch.score(
          studentSkills: ['Flutter', 'Dart', 'Firebase'],
          requiredSkills: ['Flutter', 'Firebase'],
        ),
        100,
      );
    });

    test('is the coverage percentage of required skills', () {
      expect(
        SkillMatch.score(
          studentSkills: ['Flutter'],
          requiredSkills: ['Flutter', 'React', 'Node.js', 'Python'],
        ),
        25,
      );
    });

    test('is case- and whitespace-insensitive', () {
      expect(
        SkillMatch.score(
          studentSkills: ['  flutter '],
          requiredSkills: ['FLUTTER'],
        ),
        100,
      );
    });

    test('is 0 when there are no required skills', () {
      expect(
        SkillMatch.score(studentSkills: ['Flutter'], requiredSkills: []),
        0,
      );
    });

    test('extra unrelated student skills do not reduce the score', () {
      expect(
        SkillMatch.score(
          studentSkills: ['Flutter', 'Cooking', 'Guitar'],
          requiredSkills: ['Flutter'],
        ),
        100,
      );
    });
  });

  group('SkillMatch.missingSkills', () {
    test('returns required skills the student lacks, preserving casing', () {
      expect(
        SkillMatch.missingSkills(
          studentSkills: ['Flutter'],
          requiredSkills: ['Flutter', 'React', 'SEO'],
        ),
        ['React', 'SEO'],
      );
    });
  });
}
