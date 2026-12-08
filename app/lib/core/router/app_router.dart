import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/features/profile/current_role_provider.dart';
import 'package:shuttlesense/widgets/app_shell.dart';
import 'package:shuttlesense/widgets/tab_placeholder_screen.dart';

/// The app router. It is rebuilt when the role changes, because each role
/// has a different set of tab branches (plan §2.1).
///
/// S5 note: when the role comes from auth/profile state, watch only the role
/// (e.g. `profileProvider.select((p) => p?.role)`), never the whole user
/// object, or every token refresh would rebuild the router and reset tabs.
final routerProvider = Provider<GoRouter>((ref) {
  final role = ref.watch(currentRoleProvider);
  final tabs = tabsForRole(role);
  final startPath = startTabFor(role).path;

  final router = GoRouter(
    initialLocation: startPath,
    redirect: (context, state) => redirectFor(state.uri.path, role),
    // A path that passes the redirect but matches no route (e.g. a sub-route
    // that doesn't exist yet) goes to the start tab, not go_router's
    // "Page Not Found" screen.
    onException: (context, state, router) => router.go(startPath),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell, tabs: tabs),
        branches: [
          for (final tab in tabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => _screenFor(tab),
                ),
              ],
            ),
        ],
      ),
    ],
  );

  // The old router is still attached to MaterialApp until the next frame,
  // so dispose it after that frame instead of immediately.
  ref.onDispose(() {
    WidgetsBinding.instance.addPostFrameCallback((_) => router.dispose());
  });
  return router;
});

/// Phase S1 replaces these placeholders with the real screens.
Widget _screenFor(AppTab tab) => TabPlaceholderScreen(tab: tab);
