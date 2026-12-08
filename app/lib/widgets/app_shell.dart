import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shuttlesense/core/router/app_tab.dart';

/// Scaffold with the role-aware bottom navigation bar.
class AppShell extends StatelessWidget {
  const AppShell({
    required this.navigationShell,
    required this.tabs,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppTab> tabs;

  void _onSelect(int index) {
    // Tapping the current tab again returns to that tab's root.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onSelect,
          destinations: [
            for (final tab in tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.icon, fill: 1),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}
