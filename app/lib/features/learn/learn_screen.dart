import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_training.dart';
import 'package:shuttlesense/domain/training.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `beginner_guided_home` (Learn tab for beginners, plan F13).
class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName =
        ref.watch(authControllerProvider.select((p) => p?.firstName)) ??
        'Player';
    const path = FixtureTraining.beginnerPath;
    return PageScaffold(
      header: ScreenHeader(
        title: 'Welcome, $firstName',
        subtitle: 'Beginner Path · Week ${path.week} of ${path.totalWeeks}',
        actions: const [SettingsAvatarButton()],
      ),
      children: [
        const _TodaysFocus(path: path),
        EqualHeightRow(
          children: [
            MetricTile(
              label: 'Form score',
              value: '${path.formScorePercent}%',
              caption: path.formScoreNote,
              valueColor: Theme.of(context).colorScheme.primary,
            ),
            MetricTile(
              label: 'Weekly goal',
              value: '${path.sessionsDone} / ${path.sessionsGoal}',
              caption: 'Sessions completed',
            ),
          ],
        ),
        _StrokesToUnlock(lessons: path.lessons),
      ],
    );
  }
}

class _TodaysFocus extends StatelessWidget {
  const _TodaysFocus({required this.path});

  final BeginnerPath path;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 120,
            color: scheme.primaryContainer,
            padding: const EdgeInsets.all(AppSpacing.gutterMd),
            alignment: Alignment.topLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.secondary,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    "Today's Focus",
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  Symbols.sports_tennis,
                  size: 56,
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(path.focusTitle, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.gutterXs),
                Text(
                  path.focusDescription,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.gutterMd),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${path.focusMinutes} min · Guided',
                        overflow: TextOverflow.ellipsis,
                        style: context.monoStyles.small.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.gutterSm),
                    FilledButton.icon(
                      onPressed: () => context.go(AppTab.live.path),
                      icon: const Icon(Symbols.videocam, size: 18),
                      label: const Text('Practice Now'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StrokesToUnlock extends StatelessWidget {
  const _StrokesToUnlock({required this.lessons});

  final List<StrokeLesson> lessons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardTitle('Core Strokes to Unlock'),
          const SizedBox(height: AppSpacing.gutterSm),
          for (final lesson in lessons)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    _iconFor(lesson.status),
                    size: 20,
                    fill: lesson.status == StrokeLessonStatus.learned ? 1 : 0,
                    color: lesson.status == StrokeLessonStatus.locked
                        ? scheme.outline
                        : scheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.gutterSm),
                  Expanded(
                    child: Text(lesson.name, style: theme.textTheme.bodyMedium),
                  ),
                  Text(
                    lesson.status.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: lesson.status == StrokeLessonStatus.inProgress
                          ? scheme.secondary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(StrokeLessonStatus status) => switch (status) {
    StrokeLessonStatus.learned => Symbols.check_circle,
    StrokeLessonStatus.inProgress => Symbols.radio_button_checked,
    StrokeLessonStatus.next => Symbols.radio_button_unchecked,
    StrokeLessonStatus.locked => Symbols.lock,
  };
}
