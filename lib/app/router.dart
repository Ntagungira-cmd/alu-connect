import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/data/app_user.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/signup_screen.dart';
import '../features/auth/presentation/onboarding_screen.dart';
import '../features/admin/presentation/admin_screen.dart';
import '../features/applications/presentation/founder_applicants_screen.dart';
import '../features/applications/presentation/student_applications_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/opportunities/presentation/opportunity_detail_screen.dart';
import '../features/opportunities/presentation/opportunity_form_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/shell/splash_screen.dart';
import '../features/startups/data/startup.dart';
import '../features/startups/presentation/startup_form_screen.dart';

/// Central navigation. Redirect logic enforces the app's access rules purely
/// from reactive auth + profile state:
///  1. While auth is resolving -> splash.
///  2. Signed out -> only /login and /signup are reachable.
///  3. Signed in but not onboarded -> forced to /onboarding.
///  4. Onboarded -> app routes; auth/onboarding routes bounce home.
final routerProvider = Provider<GoRouter>((ref) {
  // Re-evaluate redirects on BOTH auth changes (sign in/out) and profile
  // changes (onboarding completing flips `onboarded`, which must bounce the
  // user from /onboarding to /home).
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(currentUserProvider, (_, _) => refresh.value++);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final loc = state.matchedLocation;

      // Auth still initialising.
      if (authState.isLoading) {
        return loc == '/splash' ? null : '/splash';
      }

      final loggedIn = authState.value != null;
      final atAuth = loc == '/login' || loc == '/signup';

      if (!loggedIn) {
        return atAuth ? null : '/login';
      }

      // Logged in: check onboarding via profile.
      final profile = ref.read(currentUserProvider).value;
      // Profile doc not loaded yet -> wait on splash.
      if (ref.read(currentUserProvider).isLoading) {
        return loc == '/splash' ? null : '/splash';
      }

      final onboarded = profile?.onboarded ?? false;
      if (!onboarded) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      // Fully onboarded; keep them out of the auth/splash/onboarding routes.
      if (atAuth || loc == '/splash' || loc == '/onboarding') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, _) => const SignupScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(path: '/home', builder: (_, _) => const HomeShell()),

      // Shared / deep-linkable routes.
      GoRoute(
        path: '/opportunity/:id',
        builder: (_, s) =>
            OpportunityDetailScreen(opportunityId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/applications',
        builder: (_, _) => const StudentApplicationsScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, s) => ChatScreen(
          chatId: s.pathParameters['id']!,
          title: (s.extra as String?) ?? 'Chat',
        ),
      ),

      // Founder routes.
      GoRoute(
        path: '/founder/startup/new',
        builder: (_, _) => const StartupFormScreen(),
      ),
      GoRoute(
        path: '/founder/startup/:id/edit',
        builder: (_, s) =>
            StartupFormScreen(startupId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/founder/startup/:id/opportunity/new',
        builder: (_, s) => OpportunityFormScreen(
          startupId: s.pathParameters['id']!,
          startup: s.extra as Startup?,
        ),
      ),
      GoRoute(
        path: '/founder/opportunity/:id/edit',
        builder: (_, s) => OpportunityFormScreen(
          startupId: (s.extra as String?) ?? '',
          opportunityId: s.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/founder/applicants/:opportunityId',
        builder: (_, s) => FounderApplicantsScreen(
          opportunityId: s.pathParameters['opportunityId']!,
        ),
      ),
      GoRoute(
        path: '/founder/dashboard/:startupId',
        builder: (_, s) =>
            DashboardScreen(startupId: s.pathParameters['startupId']!),
      ),

      // Admin.
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
    ],
  );
});

/// Convenience: the current user's role for widgets that need to branch.
UserRole roleOf(WidgetRef ref) =>
    ref.watch(currentUserProvider).value?.role ?? UserRole.student;
