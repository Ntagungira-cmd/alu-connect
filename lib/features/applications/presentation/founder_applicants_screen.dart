import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../data/application.dart';
import '../data/application_repository.dart';
import 'status_chip.dart';

/// Founder review board for a single opportunity. Applicants are sorted by
/// skill-match; the founder advances each along the pipeline and can open a
/// chat with any candidate.
class FounderApplicantsScreen extends ConsumerWidget {
  const FounderApplicantsScreen({super.key, required this.opportunityId});
  final String opportunityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Applicants')),
      body: ref.watch(opportunityApplicationsProvider((opportunityId, uid))).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(message: '$e'),
            data: (apps) {
              if (apps.isEmpty) {
                return const EmptyView(
                  title: 'No applicants yet',
                  subtitle: 'Applications will appear here in real time.',
                  icon: Icons.people_outline,
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: apps.length,
                itemBuilder: (_, i) => _ApplicantCard(application: apps[i]),
              );
            },
          ),
    );
  }
}

class _ApplicantCard extends ConsumerWidget {
  const _ApplicantCard({required this.application});
  final Application application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = application;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Text(a.studentName.isNotEmpty
                      ? a.studentName[0].toUpperCase()
                      : '?'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.studentName,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (a.studentHeadline.isNotEmpty)
                        Text(a.studentHeadline,
                            style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                if (a.matchScore > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${a.matchScore}%',
                        style: TextStyle(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            if (a.studentSkills.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: a.studentSkills
                    .take(8)
                    .map((s) => Chip(
                          label: Text(s),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],
            if (a.coverNote.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(a.coverNote),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                StatusChip(status: a.status),
                const Spacer(),
                IconButton(
                  tooltip: 'Message',
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => _message(context, ref),
                ),
                _StatusMenu(application: a),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _message(BuildContext context, WidgetRef ref) async {
    final me = ref.read(currentUserProvider).value;
    if (me == null) return;
    final chatId = await ref.read(chatRepositoryProvider).openChat(
          currentUid: me.uid,
          currentName: me.name,
          otherUid: application.studentId,
          otherName: application.studentName,
          context: application.opportunityId,
          opportunityTitle: application.opportunityTitle,
        );
    if (context.mounted) {
      context.push('/chat/$chatId', extra: application.studentName);
    }
  }
}

class _StatusMenu extends ConsumerWidget {
  const _StatusMenu({required this.application});
  final Application application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<ApplicationStatus>(
      icon: const Icon(Icons.more_vert),
      onSelected: (status) => ref
          .read(applicationRepositoryProvider)
          .updateStatus(application: application, status: status),
      itemBuilder: (_) => [
        for (final s in ApplicationStatus.values)
          PopupMenuItem(
            value: s,
            child: Row(
              children: [
                if (application.status == s)
                  const Icon(Icons.check, size: 16)
                else
                  const SizedBox(width: 16),
                const SizedBox(width: 8),
                Text('Mark ${s.label}'),
              ],
            ),
          ),
      ],
    );
  }
}
