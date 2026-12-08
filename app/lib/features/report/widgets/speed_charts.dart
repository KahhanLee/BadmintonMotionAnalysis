import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/widgets/cards.dart';

/// Speed Charts tab: stroke distribution and average swing per stroke type.
class SpeedCharts extends ConsumerWidget {
  const SpeedCharts({required this.session, super.key});

  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(speedUnitProvider);
    final scheme = Theme.of(context).colorScheme;
    final counts = session.strokeCounts;
    final maxCount = counts.isEmpty ? 1 : counts.first.value;
    final averages = averageSwingByType(session);
    final maxAvg = averages.isEmpty
        ? 1.0
        : averages.values.reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CardTitle('Stroke Distribution'),
              const SizedBox(height: AppSpacing.gutterSm),
              for (final (i, e) in counts.indexed)
                _BarRow(
                  label: e.key.label,
                  value: '${e.value}',
                  fraction: e.value / maxCount,
                  color: _barColors(scheme)[i % 4],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gutterMd),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardTitle(
                'Average swing',
                subtitle: '2D wrist speed, ${unit.label}',
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              for (final e in averages.entries)
                _BarRow(
                  label: e.key.label,
                  value: unit.format(e.value),
                  fraction: e.value / maxAvg,
                  color: e.key == StrokeType.smash
                      ? scheme.secondary
                      : scheme.primary,
                ),
            ],
          ),
        ),
      ],
    );
  }

  static List<Color> _barColors(ColorScheme scheme) => [
    scheme.secondary,
    scheme.primary,
    scheme.primaryContainer,
    scheme.outline,
  ];
}

/// Average swing speed (km/h) per stroke type, fastest first.
Map<StrokeType, double> averageSwingByType(Session session) {
  final sums = <StrokeType, (double, int)>{};
  for (final s in session.strokes) {
    final (sum, n) = sums[s.type] ?? (0.0, 0);
    sums[s.type] = (sum + s.swingKmh, n + 1);
  }
  final entries = [
    for (final e in sums.entries) MapEntry(e.key, e.value.$1 / e.value.$2),
  ]..sort((a, b) => b.value.compareTo(a.value));
  return Map.fromEntries(entries);
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Stack(
                children: [
                  Container(height: 10, color: scheme.surfaceContainer),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0, 1),
                    child: Container(height: 10, color: color),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: context.monoStyles.small,
            ),
          ),
        ],
      ),
    );
  }
}
