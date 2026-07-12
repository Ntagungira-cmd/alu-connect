import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (uid != null)
            TextButton(
              onPressed: () =>
                  ref.read(notificationRepositoryProvider).markAllRead(uid),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: uid == null
          ? const LoadingView()
          : ref.watch(notificationsProvider(uid)).when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(message: '$e'),
                data: (items) {
                  if (items.isEmpty) {
                    return const EmptyView(
                      title: 'No notifications',
                      subtitle: 'Updates about your activity appear here.',
                      icon: Icons.notifications_none,
                    );
                  }
                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final n = items[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: n.read
                              ? Theme.of(context).colorScheme.surfaceContainerHighest
                              : Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            n.read
                                ? Icons.notifications_none
                                : Icons.notifications_active,
                            size: 20,
                          ),
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight: n.read
                                    ? FontWeight.normal
                                    : FontWeight.w600)),
                        subtitle: Text(n.body),
                        trailing: Text(timeAgo(n.createdAt),
                            style: Theme.of(context).textTheme.labelSmall),
                        onTap: () {
                          ref
                              .read(notificationRepositoryProvider)
                              .markRead(uid, n.id);
                          if (n.route != null) context.push(n.route!);
                        },
                      );
                    },
                  );
                },
              ),
    );
  }
}
