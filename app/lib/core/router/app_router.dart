import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/features/profile/current_role_provider.dart';
import 'package:shuttlesense/widgets/app_shell.dart';
import 'package:shuttlesense/widgets/tab_placeholder_screen.dart';

/// The app router. It is rebuilt when the role changes, because each role
/// has a different set of tab branches (plan §2.1).
final routerProvider = Provider<GoRouter>((ref) {
  final role = ref.watch(currentRoleProvider);
  final tabs = tabsForRole(role);

  final router = GoRouter(
    initialLocation: startTabFor(role).path,
    redirect: (context, state) => redirectFor(state.uri.path, role),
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
