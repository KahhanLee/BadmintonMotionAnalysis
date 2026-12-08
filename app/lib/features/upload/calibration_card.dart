import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_colors.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Speed calibration: player-height scale (MVP default, plan §0.5) or the
/// 4-corner court homography (Stitch mock-up; interactive in S3).
class CalibrationCard extends ConsumerStatefulWidget {
  const CalibrationCard({required this.doubles, super.key});

  /// Doubles courts are wider (6.10 m vs 5.18 m).
  final bool doubles;

  @override
  ConsumerState<CalibrationCard> createState() => _CalibrationCardState();
}

class _CalibrationCardState extends ConsumerState<CalibrationCard> {
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final height = ref.watch(authControllerProvider.select((p) => p?.heightCm));
    final width = widget.doubles ? '6.10' : '5.18';
    return SectionCard(
      color: scheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle(
            'Speed Calibration',
            subtitle: 'Turns pixels into real km/h',
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          SegmentedTabs(
            labels: const ['Player height', 'Court corners'],
            selectedIndex: _mode,
            onChanged: (i) => setState(() => _mode = i),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          if (_mode == 0)
            height == null
                ? Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Add your height in Settings to calibrate speed.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push(AppRoutes.settings),
                        child: const Text('Settings'),
                      ),
                    ],
                  )
                : Text(
                    'Using your height (${height.round()} cm) as the scale. '
                    'Stand still for 2 seconds at the start of the clip.',
                    style: theme.textTheme.bodySmall,
                  )
          else ...[
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: CustomPaint(
                  painter: _CourtPainter(
                    background: AppColors.lightScheme.inverseSurface,
                    lines: AppColors.lightScheme.inversePrimary,
                    corner: context.extraColors.accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gutterSm),
            Text(
              'Tap the 4 boundary corners · 13.40 m × $width m '
              '(interactive in phase S3)',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// Court quadrilateral from the Stitch mock-up (viewBox 320 × 180).
class _CourtPainter extends CustomPainter {
  _CourtPainter({
    required this.background,
    required this.lines,
    required this.corner,
  });

  final Color background;
  final Color lines;
  final Color corner;

  static const _corners = [
    Offset(62, 54),
    Offset(258, 54),
    Offset(294, 158),
    Offset(26, 158),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final sx = size.width / 320;
    final sy = size.height / 180;
    final pts = [for (final c in _corners) Offset(c.dx * sx, c.dy * sy)];
    final path = Path()..addPolygon(pts, true);
    canvas
      ..drawPath(path, Paint()..color = lines.withValues(alpha: 0.16))
      ..drawPath(
        path,
        Paint()
          ..color = lines
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    for (final p in pts) {
      canvas
        ..drawCircle(p, 6, Paint()..color = corner)
        ..drawCircle(
          p,
          6,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
  }

  @override
  bool shouldRepaint(_CourtPainter old) =>
      old.background != background || old.lines != lines;
}
