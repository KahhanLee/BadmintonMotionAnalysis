import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/feature_flags.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Tap-to-seek stroke list with stroke-type filter chips.
class StrokeTimeline extends ConsumerWidget {
  const StrokeTimeline({
    required this.session,
    required this.filter,
    required this.selected,
    required this.onFilter,
    required this.onSelect,
    super.key,
  });

  final Session session;

  /// Null means "All".
  final StrokeType? filter;
  final StrokeEvent? selected;
  final ValueChanged<StrokeType?> onFilter;
  final ValueChanged<StrokeEvent> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = session.strokeCounts;
    final strokes = session.strokes
        .where((s) => filter == null || s.type == filter)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillChoice<StrokeType?>(
          scrollable: true,
          options: [null, for (final e in counts) e.key],
          selected: filter,
          labelOf: (t) => t == null
              ? 'All (${session.totalStrokes})'
              : '${t.label} (${counts.firstWhere((e) => e.key == t).value})',
          onChanged: onFilter,
        ),
        const SizedBox(height: AppSpacing.gutterSm),
        for (final stroke in strokes) ...[
          _StrokeRow(
            stroke: stroke,
            selected: identical(stroke, selected),
            onTap: () => onSelect(stroke),
          ),
          const SizedBox(height: AppSpacing.gutterXs),
        ],
      ],
    );
  }
}

class _StrokeRow extends ConsumerWidget {
  const _StrokeRow({
    required this.stroke,
    required this.selected,
    required this.onTap,
  });

  final StrokeEvent stroke;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(speedUnitProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // While shuttle speed is hidden (plan v1.4) the right column shows the
    // estimated swing speed instead.
    final shuttle = FeatureFlags.showShuttleSpeed ? stroke.shuttleKmh : null;
    final showSwing = !FeatureFlags.showShuttleSpeed;
    final conf = '${(stroke.confidence * 100).round()}% conf';
    return SectionCard(
      padding: const EdgeInsets.all(12),
      color: selected ? scheme.surfaceContainerLow : null,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: context.extraColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              formatTimestamp(stroke.impactAt),
              style: context.monoStyles.small.copyWith(color: scheme.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stroke.variant, style: theme.textTheme.titleMedium),
                Text(
                  showSwing
                      ? conf
                      : 'Swing ${unit.formatWithUnit(stroke.swingKmh)} · $conf',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                showSwing
                    ? unit.formatWithUnit(stroke.swingKmh)
                    : (shuttle == null ? '—' : unit.formatWithUnit(shuttle)),
                style: context.monoStyles.medium.copyWith(
                  color: stroke.type == StrokeType.smash
                      ? scheme.secondary
                      : scheme.onSurface,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showSwing ||
                      (shuttle != null && stroke.shuttleIsEstimate)) ...[
                    const EstBadge(),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    showSwing
                        ? 'Swing'
                        : (shuttle == null ? 'No shuttle' : 'Shuttle'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
