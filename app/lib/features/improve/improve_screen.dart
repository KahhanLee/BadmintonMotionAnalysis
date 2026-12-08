import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_training.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/training.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `strength_skill_training` (Improve tab for club players).
/// MVP: sample plan + drill library; rule-based tips are an S8 stretch.
class ImproveScreen extends ConsumerStatefulWidget {
  const ImproveScreen({super.key});

  @override
  ConsumerState<ImproveScreen> createState() => _ImproveScreenState();
}

class _ImproveScreenState extends ConsumerState<ImproveScreen> {
  DrillCategory _category = DrillCategory.skill;
  DrillFocus? _focus;

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(
      authControllerProvider.select((p) => p?.displayName),
    );
    final drills = FixtureTraining.drills
        .where((d) => d.category == _category)
        .toList();
    final foci = drills.map((d) => d.focus).toSet().toList();
    final shown = drills
        .where((d) => _focus == null || d.focus == _focus)
        .toList();
    return PageScaffold(
      header: ScreenHeader(
        title: 'Improve',
        subtitle: '${name ?? 'Player'} · Personalized plan',
        actions: const [SettingsAvatarButton()],
      ),
      children: [
        const _PlanCard(),
        const _ScheduleCard(),
        SegmentedTabs(
          labels: const ['Skill Drills', 'Strength'],
          selectedIndex: _category.index,
          onChanged: (i) => setState(() {
            _category = DrillCategory.values[i];
            _focus = null;
          }),
        ),
        PillChoice<DrillFocus?>(
          scrollable: true,
          options: [null, ...foci],
          selected: _focus,
          labelOf: (f) => f?.label ?? 'All (${drills.length})',
          onChanged: (f) => setState(() => _focus = f),
        ),
        for (final drill in shown) _DrillCard(drill: drill),
      ],
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final latest = ref.watch(latestSessionProvider).value;
    final onCard = scheme.onPrimaryContainer;
    return SectionCard(
      color: scheme.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Symbols.bolt, color: onCard, fill: 1),
              const SizedBox(width: AppSpacing.gutterXs),
              Expanded(
                child: Text(
                  'AI Improve Plan',
                  style: theme.textTheme.titleMedium?.copyWith(color: onCard),
                ),
              ),
              if (latest != null)
                Text(
                  '${latest.totalStrokes} strokes analyzed',
                  style: context.monoStyles.small.copyWith(color: onCard),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(
            'From ${latest?.name ?? 'your latest session'}: '
            '${FixtureTraining.planSummary}',
            style: theme.textTheme.bodyMedium?.copyWith(color: onCard),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          EqualHeightRow(
            children: [
              for (final w in FixtureTraining.weakPoints)
                MetricTile(
                  compact: true,
                  label: w.label,
                  value: w.value,
                  caption: w.target == null ? null : 'Target ${w.target}',
                  valueColor: scheme.secondary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.gutterXs),
          Text(
            'Sample plan. Plans built from your own sessions arrive later.',
            style: theme.textTheme.bodySmall?.copyWith(color: onCard),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardTitle(
            '2-Week Focus Schedule',
            trailing: TagPill('Target ${FixtureTraining.planTarget}'),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          for (final line in FixtureTraining.schedule)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(line, style: theme.textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}

class _DrillCard extends StatelessWidget {
  const _DrillCard({required this.drill});

  final Drill drill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = [
      if (drill.durationMin case final m?) '$m min',
      drill.prescription,
    ].join(' · ');
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            drill.name,
            subtitle: meta,
            trailing: TagPill(drill.focus.label),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(
            drill.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (drill.liveTrackable) ...[
            const SizedBox(height: AppSpacing.gutterSm),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () => context.go(AppTab.live.path),
                icon: const Icon(Symbols.videocam, size: 18),
                label: const Text('Track with Live Cam'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
