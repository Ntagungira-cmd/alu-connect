import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/utils/skill_match.dart';
import '../../auth/data/auth_repository.dart';
import '../../opportunities/data/opportunity.dart';
import '../../opportunities/data/opportunity_repository.dart';

/// Immutable filter/search state for the discovery feed.
class DiscoveryFilters {
  const DiscoveryFilters({
    this.query = '',
    this.category,
    this.commitment,
    this.sortByMatch = false,
  });

  final String query;
  final OpportunityCategory? category;
  final Commitment? commitment;

  /// When true (and the user is a student with skills), results are ranked by
  /// skill-match instead of recency.
  final bool sortByMatch;

  bool get isActive =>
      query.isNotEmpty ||
      category != null ||
      commitment != null ||
      sortByMatch;

  DiscoveryFilters copyWith({
    String? query,
    OpportunityCategory? category,
    bool clearCategory = false,
    Commitment? commitment,
    bool clearCommitment = false,
    bool? sortByMatch,
  }) {
    return DiscoveryFilters(
      query: query ?? this.query,
      category: clearCategory ? null : (category ?? this.category),
      commitment: clearCommitment ? null : (commitment ?? this.commitment),
      sortByMatch: sortByMatch ?? this.sortByMatch,
    );
  }
}

class DiscoveryFiltersNotifier extends Notifier<DiscoveryFilters> {
  @override
  DiscoveryFilters build() => const DiscoveryFilters();

  void setQuery(String q) => state = state.copyWith(query: q);

  void toggleCategory(OpportunityCategory c) {
    state = state.category == c
        ? state.copyWith(clearCategory: true)
        : state.copyWith(category: c);
  }

  void toggleCommitment(Commitment c) {
    state = state.commitment == c
        ? state.copyWith(clearCommitment: true)
        : state.copyWith(commitment: c);
  }

  void setSortByMatch(bool v) => state = state.copyWith(sortByMatch: v);

  void reset() => state = const DiscoveryFilters();
}

final discoveryFiltersProvider =
    NotifierProvider<DiscoveryFiltersNotifier, DiscoveryFilters>(
  DiscoveryFiltersNotifier.new,
);

/// An opportunity paired with the current student's match score, so the UI can
/// show a fit badge and optionally rank by it.
class ScoredOpportunity {
  const ScoredOpportunity(this.opportunity, this.matchScore);
  final Opportunity opportunity;
  final int matchScore;
}

/// The filtered + scored + sorted discovery feed. Combines the live Firestore
/// stream with the local filter state and the student's skills. Because it's
/// derived from a StreamProvider, it stays real-time: a new posting appears the
/// moment it's written.
final filteredOpportunitiesProvider =
    Provider<AsyncValue<List<ScoredOpportunity>>>((ref) {
  final asyncOpps = ref.watch(discoverableOpportunitiesProvider);
  final filters = ref.watch(discoveryFiltersProvider);
  final skills =
      ref.watch(currentUserProvider).value?.skills ?? const [];

  return asyncOpps.whenData((opps) {
    final q = filters.query.trim().toLowerCase();
    final result = opps
        .where((o) {
          if (filters.category != null && o.category != filters.category) {
            return false;
          }
          if (filters.commitment != null &&
              o.commitment != filters.commitment) {
            return false;
          }
          if (q.isEmpty) return true;
          return o.title.toLowerCase().contains(q) ||
              o.startupName.toLowerCase().contains(q) ||
              o.description.toLowerCase().contains(q) ||
              o.skills.any((s) => s.toLowerCase().contains(q));
        })
        .map(
          (o) => ScoredOpportunity(
            o,
            SkillMatch.score(
              studentSkills: skills,
              requiredSkills: o.skills,
            ),
          ),
        )
        .toList();

    if (filters.sortByMatch) {
      result.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    }
    return result;
  });
});
