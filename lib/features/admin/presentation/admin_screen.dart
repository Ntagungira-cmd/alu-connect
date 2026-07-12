import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../opportunities/data/opportunity_repository.dart';
import '../../startups/data/startup.dart';
import '../../startups/data/startup_repository.dart';

/// Admin console: a live queue of startups awaiting verification. Approving a
/// startup also propagates the verified flag to its opportunities so they
/// immediately become discoverable.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final body = ref.watch(pendingStartupsProvider).when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: '$e'),
          data: (startups) {
            if (startups.isEmpty) {
              return const EmptyView(
                title: 'All caught up',
                subtitle: 'No startups awaiting review.',
                icon: Icons.verified_outlined,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: startups.length,
              itemBuilder: (_, i) => _ReviewCard(startup: startups[i]),
            );
          },
        );

    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Startup Verification')),
      body: body,
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.startup});
  final Startup startup;

  Future<void> _review(
    WidgetRef ref,
    BuildContext context,
    VerificationStatus status, {
    String? reason,
  }) async {
    final admin = ref.read(currentUserProvider).value;
    if (admin == null) return;
    await ref.read(startupRepositoryProvider).setVerification(
          startupId: startup.id,
          status: status,
          reviewerUid: admin.uid,
          rejectionReason: reason,
        );
    // Propagate verified status to the startup's opportunities.
    await ref.read(opportunityRepositoryProvider).syncStartupFields(
          startupId: startup.id,
          startupName: startup.name,
          verified: status == VerificationStatus.verified,
          logoUrl: startup.logoUrl,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${startup.name} ${status.label}.')),
      );
    }
  }

  Future<void> _reject(WidgetRef ref, BuildContext context) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject startup'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Reason (shared with the founder)',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    await _review(ref, context, VerificationStatus.rejected, reason: reason);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = startup;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.name, style: Theme.of(context).textTheme.titleLarge),
            if (s.sector.isNotEmpty)
              Text(s.sector, style: Theme.of(context).textTheme.bodySmall),
            if (s.tagline.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(s.tagline,
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
            const SizedBox(height: 8),
            Text(s.description),
            if (s.website.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.link, size: 16),
                  const SizedBox(width: 6),
                  Expanded(child: Text(s.website)),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _review(
                        ref, context, VerificationStatus.verified),
                    icon: const Icon(Icons.check),
                    label: const Text('Verify'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => _reject(ref, context),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
