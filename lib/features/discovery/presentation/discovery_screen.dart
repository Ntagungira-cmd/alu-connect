import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../bookmarks/data/bookmark_repository.dart';
import '../../opportunities/data/opportunity_repository.dart';
import '../../opportunities/presentation/opportunity_card.dart';
import '../application/discovery_controller.dart';

/// The student-facing discovery feed: real-time list of open opportunities from
/// verified startups, with search, category/commitment filters, and optional
/// skill-match ranking.
class DiscoveryScreen extends ConsumerWidget {
  const DiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scored = ref.watch(filteredOpportunitiesProvider);
    final filters = ref.watch(discoveryFiltersProvider);
    final uid = ref.watch(currentUserProvider).value?.uid;
    final bookmarkIds = uid == null
        ? const <String>{}
        : ref.watch(bookmarkIdsProvider(uid)).value ?? const {};

    return Column(
      children: [
        _SearchAndFilters(filters: filters),
        Expanded(
          child: scored.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(
              message:
                  'Could not load opportunities.\nIs Firebase configured?\n\n$e',
              onRetry: () => ref.invalidate(discoverableOpportunitiesProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return EmptyView(
                  title: filters.isActive
                      ? 'No matches for your filters'
                      : 'No opportunities yet',
                  subtitle: filters.isActive
                      ? 'Try clearing some filters.'
                      : 'Verified startups will post roles here soon.',
                  icon: Icons.explore_outlined,
                  action: filters.isActive
                      ? OutlinedButton(
                          onPressed: () => ref
                              .read(discoveryFiltersProvider.notifier)
                              .reset(),
                          child: const Text('Clear filters'),
                        )
                      : null,
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final s = items[i];
                  return OpportunityCard(
                    opportunity: s.opportunity,
                    matchScore: s.matchScore,
                    bookmarked: bookmarkIds.contains(s.opportunity.id),
                    onTap: () =>
                        context.push('/opportunity/${s.opportunity.id}'),
                    onBookmark: uid == null
                        ? null
                        : () => ref
                            .read(bookmarkRepositoryProvider)
                            .toggle(uid, s.opportunity),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SearchAndFilters extends ConsumerWidget {
  const _SearchAndFilters({required this.filters});
  final DiscoveryFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(discoveryFiltersProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search roles, startups, skills...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: filters.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => notifier.setQuery(''),
                    ),
            ),
            onChanged: notifier.setQuery,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  avatar: const Icon(Icons.auto_awesome, size: 16),
                  label: const Text('Best match'),
                  selected: filters.sortByMatch,
                  onSelected: notifier.setSortByMatch,
                ),
                const SizedBox(width: 8),
                _CommitmentMenu(selected: filters.commitment),
                const SizedBox(width: 8),
                for (final c in OpportunityCategory.values) ...[
                  FilterChip(
                    label: Text(c.label),
                    selected: filters.category == c,
                    onSelected: (_) => notifier.toggleCategory(c),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommitmentMenu extends ConsumerWidget {
  const _CommitmentMenu({this.selected});
  final Commitment? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(discoveryFiltersProvider.notifier);
    return PopupMenuButton<Commitment>(
      onSelected: notifier.toggleCommitment,
      itemBuilder: (_) => [
        for (final c in Commitment.values)
          PopupMenuItem(
            value: c,
            child: Row(
              children: [
                if (selected == c)
                  const Icon(Icons.check, size: 16)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text(c.label),
              ],
            ),
          ),
      ],
      child: Chip(
        label: Text(selected?.label ?? 'Commitment'),
        avatar: const Icon(Icons.schedule, size: 16),
        deleteIcon: const Icon(Icons.arrow_drop_down),
        onDeleted: null,
      ),
    );
  }
}
