import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/app_user.dart';
import '../../auth/data/auth_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const LoadingView();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: scheme.primaryContainer,
                foregroundImage:
                    (user.photoUrl != null && user.photoUrl!.isNotEmpty)
                        ? NetworkImage(user.photoUrl!)
                        : null,
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                  style: TextStyle(
                      fontSize: 32, color: scheme.onPrimaryContainer),
                ),
              ),
              const SizedBox(height: 12),
              Text(user.name.isEmpty ? 'Unnamed' : user.name,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 2),
              _RoleBadge(role: user.role),
              if (user.headline.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(user.headline,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        )),
              ],
              Text(user.email,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      )),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.tonalIcon(
          onPressed: () => context.push('/profile/edit'),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit profile'),
        ),
        const SizedBox(height: 24),
        if (user.bio.isNotEmpty) ...[
          _Section(title: 'About', child: Text(user.bio)),
          const SizedBox(height: 16),
        ],
        if (user.role == UserRole.student && user.skills.isNotEmpty) ...[
          _Section(
            title: 'Skills',
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children:
                  user.skills.map((s) => Chip(label: Text(s))).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (user.portfolioLinks.isNotEmpty) ...[
          _Section(
            title: 'Links',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: user.portfolioLinks
                  .map((l) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.link, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(l,
                                    style: TextStyle(color: scheme.primary))),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Sign out'),
          onTap: () => ref.read(authRepositoryProvider).signOut(),
        ),
      ],
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final label = switch (role) {
      UserRole.student => 'Student',
      UserRole.founder => 'Startup Founder',
      UserRole.admin => 'Administrator',
    };
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSecondaryContainer,
              )),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
