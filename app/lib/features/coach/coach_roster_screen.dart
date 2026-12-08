import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Coach tab. Coach tools (roster, review queue, annotation) are post-MVP
/// (plan §0.2), so this explains what's coming and what works today.
class CoachRosterScreen extends StatelessWidget {
  const CoachRosterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PageScaffold(
      header: const ScreenHeader(
        title: 'Coach Roster',
        subtitle: 'Coming after the MVP',
        actions: [SettingsAvatarButton()],
      ),
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.groups, size: 40, color: scheme.primary),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(
                'Coach tools are on the way',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.gutterXs),
              Text(
                'Athlete roster, a review queue, timestamped video notes and '
                'drill assignments come in v1.1. Until then you can record '
                'and upload your own sessions.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => context.go(AppTab.live.path),
          icon: const Icon(Symbols.videocam),
          label: const Text('Record a session'),
        ),
        OutlinedButton.icon(
          onPressed: () => context.go(AppTab.history.path),
          icon: const Icon(Symbols.history),
          label: const Text('View history'),
        ),
      ],
    );
  }
}
