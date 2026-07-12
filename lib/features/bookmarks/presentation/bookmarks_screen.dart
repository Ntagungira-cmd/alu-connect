import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/async_value_widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../../opportunities/presentation/opportunity_card.dart';
import '../data/bookmark_repository.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider).value?.uid;
    if (uid == null) return const LoadingView();
    return ref.watch(bookmarksProvider(uid)).when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: '$e'),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyView(
                title: 'No saved opportunities',
                subtitle:
                    'Tap the bookmark icon on any opportunity to save it here.',
                icon: Icons.bookmark_outline,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, i) => OpportunityCard(
                opportunity: items[i],
                bookmarked: true,
                onBookmark: () => ref
                    .read(bookmarkRepositoryProvider)
                    .toggle(uid, items[i]),
                onTap: () => context.push('/opportunity/${items[i].id}'),
              ),
            );
          },
        );
  }
}
