import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/feature_flags.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/history/session_format.dart';
import 'package:shuttlesense/features/history/trend_chart.dart';
import 'package:shuttlesense/widgets/async_view.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `history_progress` (plan F11).
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  HistoryFilter _filter = HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(
      authControllerProvider.select((p) => p?.displayName),
    );
    final sessions = ref.watch(sessionsProvider);
    return PageScaffold(
      header: ScreenHeader(
        title: 'Progress',
        subtitle: name,
        actions: const [SettingsAvatarButton()],
      ),
      children: [
        const _TrendCard(),
        PillChoice<HistoryFilter>(
          options: HistoryFilter.visible(),
          selected: _filter,
          labelOf: (f) => f.label,
          onChanged: (f) => setState(() => _filter = f),
        ),
        AsyncView<List<Session>>(
          value: sessions,
          data: (all) =>
              _SessionList(sessions: all.where(_filter.matches).toList()),
        ),
      ],
    );
  }
}

class _TrendCard extends ConsumerWidget {
  const _TrendCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(speedUnitProvider);
    final theme = Theme.of(context);
    final (weeks, title) = FeatureFlags.showShuttleSpeed
        ? (FixtureSessions.weeklyPeakSmash, 'Peak smash trend · 6 weeks')
        : (FixtureSessions.weeklyPeakSwing, 'Est. peak swing · 6 weeks');
    final gain = weeks.last - weeks.first;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          unit.format(weeks.last),
                          style: context.monoStyles.large.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.gutterXs),
                        Text(unit.label, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              TagPill('+${unit.format(gain)} ${unit.label}'),
            ],
          ),
          const SizedBox(height: AppSpacing.gutterMd),
          SizedBox(
            height: 120,
            child: TrendChart(values: weeks.map(unit.fromKmh).toList()),
          ),
        ],
      ),
    );
  }
}

class _SessionList extends ConsumerWidget {
  const _SessionList({required this.sessions});

  final List<Session> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final unit = ref.watch(speedUnitProvider);
    final now = FixtureSessions.today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Recent Sessions', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.gutterSm),
        if (sessions.isEmpty)
          Text(
            'No sessions match this filter yet.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        for (final s in sessions) ...[
          SectionCard(
            onTap: () => context.go(AppRoutes.sessionReport(s.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(s.name, style: theme.textTheme.titleMedium),
                    ),
                    Text(
                      headlineSpeedText(s, unit),
                      style: context.monoStyles.medium.copyWith(
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.gutterXs),
                Text(
                  sessionSubtitle(s, now),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
        ],
      ],
    );
  }
}
