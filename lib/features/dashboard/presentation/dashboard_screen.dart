import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../applications/data/application.dart';
import '../../applications/data/application_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../opportunities/data/opportunity_repository.dart';

/// Founder analytics for one startup: top-line counts plus a status funnel that
/// makes the health of the hiring pipeline visible at a glance.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.startupId});
  final String startupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid ?? '';
    final oppsAsync = ref.watch(startupOpportunitiesProvider(startupId));
    final appsAsync = ref.watch(startupApplicationsProvider((startupId, uid)));

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: (oppsAsync.isLoading || appsAsync.isLoading)
          ? const LoadingView()
          : oppsAsync.hasError
              ? ErrorView(message: '${oppsAsync.error}')
              : _content(
                  context,
                  ref,
                  opps: oppsAsync.value ?? const [],
                  apps: appsAsync.value ?? const [],
                ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref, {
    required List opps,
    required List<Application> apps,
  }) {
    final openCount = opps.where((o) => o.isOpen == true).length;
    final byStatus = <ApplicationStatus, int>{
      for (final s in ApplicationStatus.values)
        s: apps.where((a) => a.status == s).length,
    };
    final avgMatch = apps.isEmpty
        ? 0
        : (apps.map((a) => a.matchScore).reduce((a, b) => a + b) / apps.length)
            .round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _StatCard(
                label: 'Roles',
                value: '${opps.length}',
                icon: Icons.work_outline),
            const SizedBox(width: 12),
            _StatCard(
                label: 'Open',
                value: '$openCount',
                icon: Icons.lock_open_outlined),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatCard(
                label: 'Applicants',
                value: '${apps.length}',
                icon: Icons.people_outline),
            const SizedBox(width: 12),
            _StatCard(
                label: 'Avg. match',
                value: '$avgMatch%',
                icon: Icons.auto_awesome),
          ],
        ),
        const SizedBox(height: 24),
        Text('Application funnel',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        _Funnel(byStatus: byStatus, total: apps.length),
        const SizedBox(height: 24),
        Text('Applicants per role',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (opps.isEmpty)
          const Text('No roles posted yet.')
        else
          for (final o in opps)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(o.title),
              trailing: Text('${o.applicantCount}',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(height: 12),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    )),
          ],
        ),
      ),
    );
  }
}

class _Funnel extends StatelessWidget {
  const _Funnel({required this.byStatus, required this.total});
  final Map<ApplicationStatus, int> byStatus;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final entry in byStatus.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 90,
                  child: Text(entry.key.label,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : entry.value / total,
                      minHeight: 12,
                      backgroundColor:
                          scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 24,
                  child: Text('${entry.value}',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
