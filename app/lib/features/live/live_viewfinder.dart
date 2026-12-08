import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/features/live/skeleton_painter.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// 3:4 camera frame with the skeleton, HUD pills and the stroke banner
/// (Stitch `live_camera_analysis`).
class LiveViewfinder extends StatelessWidget {
  const LiveViewfinder({
    required this.preview,
    required this.frame,
    required this.rightHanded,
    required this.calibrated,
    required this.banner,
    this.message,
    super.key,
  });

  /// Camera preview, or null in demo mode.
  final Widget? preview;
  final PoseFrame? frame;
  final bool rightHanded;
  final bool calibrated;

  /// Bottom banner (stroke label, timer, stroke count).
  final Widget banner;

  /// Shown in the middle, e.g. a camera error.
  final String? message;

  @override
  Widget build(BuildContext context) =>
      VideoOverlayTheme(child: Builder(builder: _content));

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final framing = FramingCheck.evaluate(frame);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: scheme.inverseSurface,
              child:
                  preview ??
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          scheme.primaryContainer,
                          scheme.inverseSurface,
                        ],
                      ),
                    ),
                  ),
            ),
            CustomPaint(
              painter: SkeletonPainter(
                frame: frame,
                boneColor: scheme.inversePrimary,
                jointColor: Colors.white,
                jointOutline: scheme.primary,
                highlightColor: scheme.secondaryContainer,
                highlightIndex: PoseIndex.racketWrist(rightHanded: rightHanded),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              // Both pills may shrink (with ellipsis) so long labels like
              // "No player in view" never overflow on narrow phones.
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: HudPill(
                      label: framing.label,
                      dotColor: framing.isOptimal
                          ? scheme.inversePrimary
                          : context.extraColors.warning,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gutterSm),
                  Flexible(
                    child: HudPill(
                      label: calibrated ? 'Calibrated' : 'Not calibrated',
                      icon: Symbols.straighten,
                      dotColor: calibrated
                          ? scheme.inversePrimary
                          : context.extraColors.warning,
                    ),
                  ),
                ],
              ),
            ),
            if (message case final message?)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.gutterLg),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onInverseSurface),
                  ),
                ),
              ),
            Positioned(left: 12, right: 12, bottom: 12, child: banner),
          ],
        ),
      ),
    );
  }
}

/// Bottom banner: stroke label + confidence, timer · stroke count.
class StrokeBanner extends StatelessWidget {
  const StrokeBanner({
    required this.label,
    required this.detail,
    required this.trailing,
    super.key,
  });

  /// e.g. "SMASH"; null shows "Detecting…".
  final String? label;

  /// e.g. "94% conf".
  final String? detail;

  /// e.g. "00:42 · 18 strokes".
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = context.monoStyles.small;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.inverseSurface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: ShapeDecoration(
              color: label == null ? scheme.outline : scheme.secondary,
              shape: const StadiumBorder(),
            ),
            child: Text(
              label ?? 'Detecting…',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSecondary,
              ),
            ),
          ),
          if (detail case final detail?) ...[
            const SizedBox(width: AppSpacing.gutterSm),
            Text(detail, style: mono.copyWith(color: scheme.onInverseSurface)),
          ],
          const Spacer(),
          Text(trailing, style: mono.copyWith(color: scheme.inversePrimary)),
        ],
      ),
    );
  }
}
