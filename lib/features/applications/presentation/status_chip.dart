import 'package:flutter/material.dart';

import '../data/application.dart';

/// Colored chip that visualises an application's pipeline status consistently
/// across the student tracker and the founder review board.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg) = switch (status) {
      ApplicationStatus.submitted => (
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant
        ),
      ApplicationStatus.reviewing => (
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer
        ),
      ApplicationStatus.shortlisted => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer
        ),
      ApplicationStatus.accepted => (
          Colors.green.withValues(alpha: 0.2),
          Colors.green.shade800
        ),
      ApplicationStatus.rejected => (
          scheme.errorContainer,
          scheme.onErrorContainer
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}
