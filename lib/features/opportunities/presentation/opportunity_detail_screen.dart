import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/skill_match.dart';
import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../applications/data/application.dart';
import '../../applications/data/application_repository.dart';
import '../../auth/data/app_user.dart';
import '../../auth/data/auth_repository.dart';
import '../../bookmarks/data/bookmark_repository.dart';
import '../../chat/data/chat_repository.dart';
import '../../startups/data/startup_repository.dart';
import '../data/opportunity.dart';
import '../data/opportunity_repository.dart';

class OpportunityDetailScreen extends ConsumerWidget {
  const OpportunityDetailScreen({super.key, required this.opportunityId});
  final String opportunityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oppAsync = ref.watch(opportunityProvider(opportunityId));
    return Scaffold(
      appBar: AppBar(title: const Text('Opportunity')),
      body: oppAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: '$e'),
        data: (opp) {
          if (opp == null) {
            return const EmptyView(
              title: 'Opportunity not found',
              subtitle: 'It may have been removed.',
            );
          }
          return _Detail(opportunity: opp);
        },
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.opportunity});
  final Opportunity opportunity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = opportunity;
    final user = ref.watch(currentUserProvider).value;
    final scheme = Theme.of(context).colorScheme;
    final isStudent = user?.role == UserRole.student;
    final matchScore = isStudent
        ? SkillMatch.score(
            studentSkills: user?.skills ?? const [],
            requiredSkills: o.skills,
          )
        : 0;
    final missing = isStudent
        ? SkillMatch.missingSkills(
            studentSkills: user?.skills ?? const [],
            requiredSkills: o.skills,
          )
        : const <String>[];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(o.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(o.startupName,
                style: Theme.of(context).textTheme.titleMedium),
            if (o.startupVerified) ...[
              const SizedBox(width: 6),
              Icon(Icons.verified, size: 18, color: scheme.primary),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text('Posted ${timeAgo(o.createdAt)} - ${o.applicantCount} applicants',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                )),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Info(icon: Icons.category_outlined, text: o.category.label),
          _Info(icon: Icons.schedule, text: o.commitment.label),
          _Info(icon: Icons.place_outlined, text: o.location),
          if (!o.isOpen) _Info(icon: Icons.lock_outline, text: 'Closed'),
        ]),
        if (isStudent && o.skills.isNotEmpty) ...[
          const SizedBox(height: 16),
          _MatchPanel(score: matchScore, missing: missing),
        ],
        const SizedBox(height: 20),
        Text('About the role',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(o.description,
            style: Theme.of(context).textTheme.bodyMedium),
        if (o.skills.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Skills', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children:
                o.skills.map((s) => Chip(label: Text(s))).toList(),
          ),
        ],
        const SizedBox(height: 24),
        if (isStudent) _StudentActions(opportunity: o, user: user!),
      ],
    );
  }
}

class _StudentActions extends ConsumerWidget {
  const _StudentActions({required this.opportunity, required this.user});
  final Opportunity opportunity;
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applied = ref.watch(studentApplicationsProvider(user.uid)).value
            ?.any((a) => a.opportunityId == opportunity.id) ??
        false;
    final bookmarked = ref
            .watch(bookmarkIdsProvider(user.uid))
            .value
            ?.contains(opportunity.id) ??
        false;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: (applied || !opportunity.isOpen)
                    ? null
                    : () => _openApplySheet(context, ref),
                icon: Icon(applied ? Icons.check : Icons.send),
                label: Text(
                  applied
                      ? 'Applied'
                      : opportunity.isOpen
                          ? 'Apply now'
                          : 'Closed',
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => ref
                  .read(bookmarkRepositoryProvider)
                  .toggle(user.uid, opportunity),
              child: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_outline),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _messageFounder(context, ref),
          icon: const Icon(Icons.chat_bubble_outline),
          label: const Text('Message the founder'),
        ),
      ],
    );
  }

  Future<void> _messageFounder(BuildContext context, WidgetRef ref) async {
    final startup =
        await ref.read(startupProvider(opportunity.startupId).future);
    if (startup == null || !context.mounted) return;
    final chatId = await ref.read(chatRepositoryProvider).openChat(
          currentUid: user.uid,
          currentName: user.name,
          otherUid: startup.founderId,
          otherName: startup.name,
          context: opportunity.id,
          opportunityTitle: opportunity.title,
        );
    if (context.mounted) context.push('/chat/$chatId', extra: startup.name);
  }

  Future<void> _openApplySheet(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final matchScore = SkillMatch.score(
      studentSkills: user.skills,
      requiredSkills: opportunity.skills,
    );
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: _ApplyForm(
          controller: controller,
          onSubmit: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (sent != true) return;

    final startup =
        await ref.read(startupProvider(opportunity.startupId).future);
    if (startup == null) return;

    await ref.read(applicationRepositoryProvider).submit(
          founderId: startup.founderId,
          application: Application(
            id: '',
            opportunityId: opportunity.id,
            opportunityTitle: opportunity.title,
            startupId: opportunity.startupId,
            studentId: user.uid,
            studentName: user.name,
            studentHeadline: user.headline,
            studentSkills: user.skills,
            coverNote: controller.text.trim(),
            matchScore: matchScore,
          ),
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application submitted!')),
      );
    }
  }
}

class _ApplyForm extends StatelessWidget {
  const _ApplyForm({required this.controller, required this.onSubmit});
  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Apply', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Add a short note on why you are a great fit. Your profile and skills '
          'are shared automatically.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Why are you interested? What can you contribute?',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onSubmit, child: const Text('Submit application')),
      ],
    );
  }
}

class _MatchPanel extends StatelessWidget {
  const _MatchPanel({required this.score, required this.missing});
  final int score;
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: scheme.primary),
              const SizedBox(width: 8),
              Text('$score% skill match',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 8,
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Skills to grow: ${missing.join(', ')}',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(text, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
