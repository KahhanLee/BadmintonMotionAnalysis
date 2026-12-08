import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';

/// Weekly line chart (Stitch history trend): green line, white dots, the
/// latest week highlighted in the accent colour, W1..Wn labels.
class TrendChart extends StatelessWidget {
  const TrendChart({required this.values, super.key});

  /// One value per week, oldest first.
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = context.extraColors.accent;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final pad = math.max(4.0, (high - low) * 0.25);
    return LineChart(
      LineChartData(
        minY: low - pad,
        maxY: high + pad,
        lineTouchData: const LineTouchData(enabled: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: math.max(1, (high - low + 2 * pad) / 3),
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
            strokeWidth: 1,
            dashArray: const [3, 3],
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                final isLast = i == values.length - 1;
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    'W${i + 1}',
                    style: context.monoStyles.small.copyWith(
                      color: isLast ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (final (i, v) in values.indexed) FlSpot(i.toDouble(), v),
            ],
            color: scheme.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              getDotPainter: (spot, _, _, index) {
                final isLast = index == values.length - 1;
                return FlDotCirclePainter(
                  radius: isLast ? 5 : 4,
                  color: isLast ? accent : scheme.surfaceContainerLowest,
                  strokeWidth: isLast ? 2 : 2.5,
                  strokeColor: isLast
                      ? scheme.surfaceContainerLowest
                      : scheme.primary,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
