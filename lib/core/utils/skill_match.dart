/// Pure skill-matching logic, kept out of the UI so it is unit-testable and
/// reusable by both the discovery ranker and the application match score.
///
/// The score is the share of an opportunity's required skills that the student
/// possesses (case-insensitive, whitespace-normalised). We deliberately use
/// "coverage of required skills" rather than Jaccard similarity: a student with
/// many unrelated skills shouldn't be penalised, what matters is how much of
/// what the role needs they can cover.
class SkillMatch {
  SkillMatch._();

  static String _norm(String s) => s.trim().toLowerCase();

  /// Returns a 0-100 integer match score.
  static int score({
    required List<String> studentSkills,
    required List<String> requiredSkills,
  }) {
    if (requiredSkills.isEmpty) return 0;
    final have = studentSkills.map(_norm).toSet();
    final need = requiredSkills.map(_norm).where((s) => s.isNotEmpty).toSet();
    if (need.isEmpty) return 0;
    final covered = need.where(have.contains).length;
    return ((covered / need.length) * 100).round();
  }

  /// The subset of required skills the student is missing (original casing from
  /// [requiredSkills] preserved for display).
  static List<String> missingSkills({
    required List<String> studentSkills,
    required List<String> requiredSkills,
  }) {
    final have = studentSkills.map(_norm).toSet();
    return requiredSkills.where((s) => !have.contains(_norm(s))).toList();
  }
}
