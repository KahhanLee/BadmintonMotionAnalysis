import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/widgets/dev_role_switcher.dart';

/// Temporary screen for a tab until phase S1 builds the real one.
class TabPlaceholderScreen extends StatelessWidget {
  const TabPlaceholderScreen({required this.tab, super.key});

  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tab.label,
              key: const ValueKey('tab-title'),
              style: theme.textTheme.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.gutterXs),
            Text(
              'Coming in S1 · mock-up: ${tab.stitchScreen}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            Text(
              'LIVE · 28 FPS',
              style: context.monoStyles.small.copyWith(color: scheme.primary),
            ),
            const Spacer(),
            if (kDebugMode) const DevRoleSwitcher(),
          ],
        ),
      ),
    );
  }
}
