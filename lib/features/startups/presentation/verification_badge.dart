import 'package:flutter/material.dart';

import '../data/startup.dart';

/// Visualises a startup's verification status.
class VerificationBadge extends StatelessWidget {
  const VerificationBadge({super.key, required this.status});
  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (IconData icon, Color bg, Color fg) = switch (status) {
      VerificationStatus.pending => (
          Icons.hourglass_top,
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer
        ),
      VerificationStatus.verified => (
          Icons.verified,
          scheme.primaryContainer,
          scheme.onPrimaryContainer
        ),
      VerificationStatus.rejected => (
          Icons.cancel_outlined,
          scheme.errorContainer,
          scheme.onErrorContainer
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(status.label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
