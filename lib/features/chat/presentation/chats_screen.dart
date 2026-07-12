import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/time_ago.dart';
import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../data/chat_repository.dart';

class ChatsScreen extends ConsumerWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid;
    if (uid == null) return const LoadingView();
    return ref.watch(chatsProvider(uid)).when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: '$e'),
          data: (chats) {
            if (chats.isEmpty) {
              return const EmptyView(
                title: 'No messages yet',
                subtitle:
                    'Start a conversation from an opportunity or an applicant.',
                icon: Icons.chat_bubble_outline,
              );
            }
            return ListView.separated(
              itemCount: chats.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = chats[i];
                final otherId = c.participantIds
                    .firstWhere((p) => p != uid, orElse: () => '');
                final otherName = c.participantNames[otherId] ?? 'Conversation';
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(otherName.isNotEmpty
                        ? otherName[0].toUpperCase()
                        : '?'),
                  ),
                  title: Text(otherName),
                  subtitle: Text(
                    c.opportunityTitle.isNotEmpty
                        ? '${c.opportunityTitle}: ${c.lastMessage}'
                        : c.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(timeAgo(c.updatedAt),
                      style: Theme.of(context).textTheme.labelSmall),
                  onTap: () => context.push('/chat/${c.id}', extra: otherName),
                );
              },
            );
          },
        );
  }
}
