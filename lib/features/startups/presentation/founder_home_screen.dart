import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../opportunities/data/opportunity.dart';
import '../../opportunities/data/opportunity_repository.dart';
import '../data/startup.dart';
import '../data/startup_repository.dart';
import 'verification_badge.dart';

/// Founder home: lists the startups they own, each with verification state and
/// controls to post/manage opportunities (gated on being verified).
class FounderHomeScreen extends ConsumerWidget {
  const FounderHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid;
    if (uid == null) return const LoadingView();

    return Scaffold(
      body: ref.watch(founderStartupsProvider(uid)).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(message: '$e'),
            data: (startups) {
              if (startups.isEmpty) {
                return EmptyView(
                  title: 'Register your startup',
                  subtitle:
                      'List your student-led venture. An ALU admin verifies it '
                      'before your opportunities go live.',
                  icon: Icons.rocket_launch_outlined,
                  action: FilledButton.icon(
                    onPressed: () => context.push('/founder/startup/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Register startup'),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final s in startups) _StartupCard(startup: s),
                ],
              );
            },
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/founder/startup/new'),
        icon: const Icon(Icons.add),
        label: const Text('New startup'),
      ),
    );
  }
}

class _StartupCard extends ConsumerWidget {
  const _StartupCard({required this.startup});
  final Startup startup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = startup;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(s.name,
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      context.push('/founder/startup/${s.id}/edit'),
                ),
              ],
            ),
            if (s.tagline.isNotEmpty)
              Text(s.tagline,
                  style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            VerificationBadge(status: s.status),
            if (s.status == VerificationStatus.rejected &&
                (s.rejectionReason?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 8),
              Text('Reason: ${s.rejectionReason}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      )),
            ],
            const SizedBox(height: 12),
            if (s.isVerified) ...[
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => context.push(
                        '/founder/startup/${s.id}/opportunity/new',
                        extra: s,
                      ),
                      icon: const Icon(Icons.post_add),
                      label: const Text('Post role'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push('/founder/dashboard/${s.id}'),
                    icon: const Icon(Icons.insights),
                    label: const Text('Analytics'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _OpportunityList(startupId: s.id),
            ] else
              Text(
                s.status == VerificationStatus.pending
                    ? 'You can post roles once an admin verifies this startup.'
                    : 'Update details and it will be re-reviewed.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

class _OpportunityList extends ConsumerWidget {
  const _OpportunityList({required this.startupId});
  final String startupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(startupOpportunitiesProvider(startupId)).when(
          loading: () => const Padding(
            padding: EdgeInsets.all(8),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text('$e'),
          data: (opps) {
            if (opps.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No roles posted yet.'),
              );
            }
            return Column(
              children: opps.map((o) => _OppTile(opp: o)).toList(),
            );
          },
        );
  }
}

class _OppTile extends ConsumerWidget {
  const _OppTile({required this.opp});
  final Opportunity opp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(opp.title),
      subtitle: Text(
          '${opp.applicantCount} applicants - ${opp.isOpen ? 'Open' : 'Closed'}'),
      trailing: PopupMenuButton<String>(
        onSelected: (v) {
          switch (v) {
            case 'applicants':
              context.push('/founder/applicants/${opp.id}');
            case 'edit':
              context.push('/founder/opportunity/${opp.id}/edit',
                  extra: opp.startupId);
            case 'toggle':
              ref
                  .read(opportunityRepositoryProvider)
                  .setOpen(opp.id, !opp.isOpen);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
              value: 'applicants', child: Text('View applicants')),
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(
              value: 'toggle',
              child: Text(opp.isOpen ? 'Close role' : 'Reopen role')),
        ],
      ),
      onTap: () => context.push('/founder/applicants/${opp.id}'),
    );
  }
}
