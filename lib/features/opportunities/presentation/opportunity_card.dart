import 'package:flutter/material.dart';

import '../../../core/utils/time_ago.dart';
import '../data/opportunity.dart';

/// Compact opportunity card used in the discovery feed, bookmarks, and lists.
class OpportunityCard extends StatelessWidget {
  const OpportunityCard({
    super.key,
    required this.opportunity,
    this.matchScore,
    this.bookmarked = false,
    this.onTap,
    this.onBookmark,
    this.trailing,
  });

  final Opportunity opportunity;
  final int? matchScore;
  final bool bookmarked;
  final VoidCallback? onTap;
  final VoidCallback? onBookmark;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final o = opportunity;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Logo(url: o.startupLogoUrl, name: o.startupName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.title,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                o.startupName,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (o.startupVerified) ...[
                              const SizedBox(width: 4),
                              Icon(Icons.verified,
                                  size: 14, color: scheme.primary),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onBookmark != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: onBookmark,
                      icon: Icon(
                        bookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_outline,
                        color: bookmarked ? scheme.primary : null,
                      ),
                    ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Pill(icon: Icons.category_outlined, label: o.category.label),
                  _Pill(
                      icon: Icons.schedule_outlined,
                      label: o.commitment.label),
                  _Pill(
                      icon: Icons.place_outlined, label: o.location),
                  if (matchScore != null && matchScore! > 0)
                    _MatchBadge(score: matchScore!),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                timeAgo(o.createdAt),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({this.url, required this.name});
  final String? url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: 22,
      backgroundColor: scheme.primaryContainer,
      foregroundImage: (url != null && url!.isNotEmpty)
          ? NetworkImage(url!)
          : null,
      child: Text(initial,
          style: TextStyle(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.bold)),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  const _MatchBadge({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 14, color: scheme.onPrimary),
          const SizedBox(width: 4),
          Text('$score% match',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: scheme.onPrimary)),
        ],
      ),
    );
  }
}
