import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/application.dart';
import '../data/application_repository.dart';
import 'status_chip.dart';

/// A student's application tracker. Live-updates as founders change statuses.
/// [embedded] renders it inside the home shell (no Scaffold/AppBar).
class StudentApplicationsScreen extends ConsumerWidget {
  const StudentApplicationsScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid;
    final body = uid == null
        ? const LoadingView()
        : ref.watch(studentApplicationsProvider(uid)).when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(message: '$e'),
              data: (apps) => _list(context, apps),
            );

    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: body,
    );
  }

  Widget _list(BuildContext context, List<Application> apps) {
    if (apps.isEmpty) {
      return const EmptyView(
        title: 'No applications yet',
        subtitle: 'When you apply to opportunities, track them here.',
        icon: Icons.assignment_outlined,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: apps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final a = apps[i];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(a.opportunityTitle,
                style: Theme.of(context).textTheme.titleMedium),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(status: a.status),
                  const SizedBox(height: 4),
                  Text('Applied ${timeAgo(a.createdAt)}',
                      style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/opportunity/${a.opportunityId}'),
          ),
        );
      },
    );
  }
}
