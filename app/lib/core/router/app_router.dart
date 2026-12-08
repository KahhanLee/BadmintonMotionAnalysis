import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/reset_password_screen.dart';
import 'package:shuttlesense/features/auth/sign_in_screen.dart';
import 'package:shuttlesense/features/coach/coach_roster_screen.dart';
import 'package:shuttlesense/features/history/history_screen.dart';
import 'package:shuttlesense/features/improve/improve_screen.dart';
import 'package:shuttlesense/features/learn/learn_screen.dart';
import 'package:shuttlesense/features/live/live_screen.dart';
import 'package:shuttlesense/features/profile/current_role_provider.dart';
import 'package:shuttlesense/features/report/report_screen.dart';
import 'package:shuttlesense/features/settings/settings_screen.dart';
import 'package:shuttlesense/features/upload/processing_screen.dart';
import 'package:shuttlesense/features/upload/upload_screen.dart';
import 'package:shuttlesense/widgets/app_shell.dart';

/// The app router. It is rebuilt when the role changes (sign-in, sign-out or
/// a role switch), because each role has different tab branches (plan
/// §2.1). It watches only the role, never the whole profile, so editing
/// e.g. the speed unit doesn't reset navigation.
final routerProvider = Provider<GoRouter>((ref) {
  final role = ref.watch(currentRoleProvider);
  final fallback = role == null ? AppRoutes.signIn : startTabFor(role).path;

  final router = GoRouter(
    initialLocation: fallback,
    redirect: (context, state) => redirectFor(state.uri.path, role),
    // A path that passes the redirect but matches no route goes to the
    // start tab, not go_router's "Page Not Found" screen.
    onException: (context, state, router) => router.go(fallback),
    routes: [
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
        routes: [
          GoRoute(
            path: 'reset',
            builder: (context, state) => const ResetPasswordScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      if (role != null) _shell(role),
    ],
  );

  // The old router is still attached to MaterialApp until the next frame,
  // so dispose it after that frame instead of immediately.
  ref.onDispose(() {
    WidgetsBinding.instance.addPostFrameCallback((_) => router.dispose());
  });
  return router;
});

StatefulShellRoute _shell(UserRole role) {
  final tabs = tabsForRole(role);
  return StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) =>
        AppShell(navigationShell: navigationShell, tabs: tabs),
    branches: [
      for (final tab in tabs) StatefulShellBranch(routes: [_tabRoute(tab)]),
    ],
  );
}

GoRoute _tabRoute(AppTab tab) => switch (tab) {
  AppTab.live => GoRoute(
    path: tab.path,
    builder: (context, state) => const LiveScreen(),
  ),
  AppTab.upload => GoRoute(
    path: tab.path,
    builder: (context, state) => const UploadScreen(),
    routes: [
      GoRoute(
        path: 'processing/:jobId',
        builder: (context, state) =>
            ProcessingScreen(jobId: state.pathParameters['jobId'] ?? ''),
      ),
    ],
  ),
  AppTab.report => GoRoute(
    path: tab.path,
    builder: (context, state) => const ReportScreen(),
  ),
  AppTab.learn => GoRoute(
    path: tab.path,
    builder: (context, state) => const LearnScreen(),
  ),
  AppTab.improve => GoRoute(
    path: tab.path,
    builder: (context, state) => const ImproveScreen(),
  ),
  AppTab.history => GoRoute(
    path: tab.path,
    builder: (context, state) => const HistoryScreen(),
    routes: [
      GoRoute(
        path: ':sessionId',
        builder: (context, state) =>
            ReportScreen(sessionId: state.pathParameters['sessionId']),
      ),
    ],
  ),
  AppTab.roster => GoRoute(
    path: tab.path,
    builder: (context, state) => const CoachRosterScreen(),
  ),
};
