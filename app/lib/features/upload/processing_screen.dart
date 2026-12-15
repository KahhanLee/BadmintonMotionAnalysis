import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/features/upload/sample_clips.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

enum _StageState { done, running, queued }

/// Stitch `match_processing_progress` (plan F9). S1 shows a fixed snapshot
/// of the pipeline; S6 polls the real `jobs` row from the Python worker.
class ProcessingScreen extends ConsumerWidget {
  const ProcessingScreen({required this.jobId, super.key});

  final String jobId;

  static const _stages = [
    ('Upload to cloud storage', 100, _StageState.done),
    ('MediaPipe pose extraction', 100, _StageState.done),
    ('Swing speed and stroke detection', 64, _StageState.running),
    ('Generate report', 0, _StageState.queued),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sessionId = sessionIdForJob(jobId);
    final session = sessionId == null
        ? null
        : ref.watch(sessionByIdProvider(sessionId)).value;
    final subtitle = session == null
        ? 'Clip'
        : '${session.name} · ${formatClock(session.duration)}';
    return PageScaffold(
      header: ScreenHeader(
        title: 'Analyzing Clip',
        subtitle: subtitle,
        showBack: true,
      ),
      children: [
        SectionCard(
          color: scheme.primaryContainer,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '64%',
                style: context.monoStyles.large.copyWith(
                  fontSize: 40,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              Text(
                'Python worker · Est. 20s left',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: 0.64,
                  minHeight: 8,
                  color: scheme.inversePrimary,
                  backgroundColor: scheme.onPrimaryContainer.withValues(
                    alpha: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CardTitle('Pipeline Stages'),
              const SizedBox(height: AppSpacing.gutterSm),
              for (final (label, pct, state) in _stages)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        switch (state) {
                          _StageState.done => Symbols.check_circle,
                          _StageState.running => Symbols.pending,
                          _StageState.queued => Symbols.radio_button_unchecked,
                        },
                        size: 20,
                        fill: state == _StageState.done ? 1 : 0,
                        color: state == _StageState.queued
                            ? scheme.outline
                            : scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.gutterSm),
                      Expanded(
                        child: Text(label, style: theme.textTheme.bodyMedium),
                      ),
                      Text(
                        state == _StageState.queued ? 'Queued' : '$pct%',
                        style: context.monoStyles.small,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Text(
          'You can leave this screen; the clip keeps processing. '
          'Live progress from the worker arrives in phase S6.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (sessionId != null)
          FilledButton.icon(
            onPressed: () => context.go(AppRoutes.sessionReport(sessionId)),
            icon: const Icon(Symbols.analytics),
            label: const Text('Preview Partial Report'),
          ),
      ],
    );
  }
}
