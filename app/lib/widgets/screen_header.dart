import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';

/// Stitch top app bar: big title, small subtitle, actions on the right.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Shows a back arrow (for pushed screens such as Settings).
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.gutterMd,
        AppSpacing.pageMargin,
        AppSpacing.gutterSm,
      ),
      child: Row(
        children: [
          if (showBack) ...[
            IconButton(
              tooltip: 'Back',
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.signIn),
              icon: const Icon(Icons.arrow_back),
            ),
            const SizedBox(width: AppSpacing.gutterXs),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.headlineLarge,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Round avatar with the player's initials; opens Settings (plan §2.1).
class SettingsAvatarButton extends ConsumerWidget {
  const SettingsAvatarButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(
      authControllerProvider.select((p) => p?.displayName),
    );
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Settings',
      child: InkResponse(
        onTap: () => context.push(AppRoutes.settings),
        radius: 24,
        // 48 × 48 tap target around the 36 px avatar (accessibility minimum).
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: CircleAvatar(
              radius: 18,
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Text(
                initialsOf(name ?? ''),
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: scheme.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Marcus Tan" → "MT", "Coach Kenji" → "CK", "" → "?".
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}
