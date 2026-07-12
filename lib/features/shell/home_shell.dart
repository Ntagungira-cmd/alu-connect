import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/data/app_user.dart';
import '../auth/data/auth_repository.dart';
import '../applications/presentation/student_applications_screen.dart';
import '../bookmarks/presentation/bookmarks_screen.dart';
import '../chat/presentation/chats_screen.dart';
import '../discovery/presentation/discovery_screen.dart';
import '../notifications/data/notification_repository.dart';
import '../profile/presentation/profile_screen.dart';
import '../startups/presentation/founder_home_screen.dart';
import '../admin/presentation/admin_screen.dart';

/// Role-aware tabbed home. Each role gets a tailored set of destinations, so
/// the same entry point ('/home') adapts rather than forking navigation.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final tabs = _tabsFor(user.role);
    // Guard against a stale index if the role/tab count changed.
    final index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(tabs[index].label),
        actions: [
          _NotificationBell(uid: user.uid),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: index,
        children: tabs.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }

  List<_Tab> _tabsFor(UserRole role) {
    switch (role) {
      case UserRole.student:
        return const [
          _Tab('Discover', Icons.explore_outlined, Icons.explore,
              DiscoveryScreen()),
          _Tab('Applications', Icons.assignment_outlined, Icons.assignment,
              StudentApplicationsScreen(embedded: true)),
          _Tab('Saved', Icons.bookmark_outline, Icons.bookmark,
              BookmarksScreen()),
          _Tab('Messages', Icons.chat_bubble_outline, Icons.chat_bubble,
              ChatsScreen()),
          _Tab('Profile', Icons.person_outline, Icons.person, ProfileScreen()),
        ];
      case UserRole.founder:
        return const [
          _Tab('My Startups', Icons.rocket_launch_outlined,
              Icons.rocket_launch, FounderHomeScreen()),
          _Tab('Messages', Icons.chat_bubble_outline, Icons.chat_bubble,
              ChatsScreen()),
          _Tab('Profile', Icons.person_outline, Icons.person, ProfileScreen()),
        ];
      case UserRole.admin:
        return const [
          _Tab('Verification', Icons.verified_outlined, Icons.verified,
              AdminScreen(embedded: true)),
          _Tab('Profile', Icons.person_outline, Icons.person, ProfileScreen()),
        ];
    }
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.screen);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
}

class _NotificationBell extends ConsumerWidget {
  const _NotificationBell({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider(uid)).value ?? 0;
    return IconButton(
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
