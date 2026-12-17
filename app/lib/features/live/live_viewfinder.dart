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
    this.previewAspectRatio,
    this.message,
    this.onRetry,
    this.isVideoFile = false,
    this.isPlayerLost = false,
    this.isChoosingPlayer = false,
    this.onChoosePlayer,
    super.key,
  });

  /// The viewfinder's own shape (Stitch mock-up).
  static const frameAspectRatio = 3 / 4;

  /// Camera or video preview, or null in demo mode.
  final Widget? preview;

  /// Width ÷ height of [preview]. The picture and skeleton are fitted
  /// inside the 3:4 frame at this ratio so they line up; null fills it.
  final double? previewAspectRatio;
  final PoseFrame? frame;
  final bool rightHanded;
  final bool calibrated;

  /// Bottom banner (stroke label, timer, stroke count).
  final Widget banner;

  /// Shown in the middle, e.g. a camera error.
  final String? message;

  /// Shows a "Try again" button under [message] when set.
  final VoidCallback? onRetry;

  /// A recorded video: the framing pill uses neutral wording because the
  /// user can't move the camera.
  final bool isVideoFile;

  /// The followed player can't be found; the framing pill says so.
  final bool isPlayerLost;

  /// The video is paused for a tap on the player to follow.
  final bool isChoosingPlayer;

  /// Called with the tapped point of the picture (0 to 1 on both axes).
  final void Function(double x, double y)? onChoosePlayer;

  @override
  Widget build(BuildContext context) =>
      VideoOverlayTheme(child: Builder(builder: _content));

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final framing = FramingCheck.evaluate(frame);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: frameAspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: scheme.inverseSurface),
            _fitted(
              Stack(
                fit: StackFit.expand,
                children: [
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
                  _PlayerTapArea(
                    onTap: onChoosePlayer,
                    child: CustomPaint(
                      painter: SkeletonPainter(
                        frame: frame,
                        boneColor: scheme.inversePrimary,
                        jointColor: Colors.white,
                        jointOutline: scheme.primary,
                        highlightColor: scheme.secondaryContainer,
                        showRing: isVideoFile,
                        highlightIndex: PoseIndex.racketWrist(
                          rightHanded: rightHanded,
                        ),
                      ),
                    ),
                  ),
                ],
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
                      label: isChoosingPlayer
                          ? 'Tap your player'
                          : isPlayerLost
                          ? 'Finding your player…'
                          : isVideoFile
                          ? framing.videoLabel
                          : framing.label,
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onInverseSurface),
                      ),
                      if (onRetry != null) ...[
                        const SizedBox(height: AppSpacing.gutterSm),
                        FilledButton.tonal(
                          onPressed: onRetry,
                          child: const Text('Try again'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            Positioned(left: 12, right: 12, bottom: 12, child: banner),
          ],
        ),
      ),
    );
  }

  /// Fits the picture and skeleton to the video's ratio, and clips them:
  /// MediaPipe extrapolates joints outside the picture (e.g. shoulders below
  /// a close webcam), which must not be drawn over the letterbox.
  ///
  /// The widget structure never changes (only the ratio does): a different
  /// structure would rebuild the web <video> platform view, and removing a
  /// playing <video> from the page aborts its playback (found in S2 QA).
  Widget _fitted(Widget child) {
    final ratio = previewAspectRatio;
    return Center(
      child: AspectRatio(
        aspectRatio: ratio != null && ratio > 0 ? ratio : frameAspectRatio,
        child: ClipRect(child: child),
      ),
    );
  }
}

/// Turns a tap on the picture into a point from 0 to 1.
class _PlayerTapArea extends StatelessWidget {
  const _PlayerTapArea({required this.onTap, required this.child});

  final void Function(double x, double y)? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: onTap == null
          ? null
          : (details) => onTap!(
              details.localPosition.dx / box.maxWidth,
              details.localPosition.dy / box.maxHeight,
            ),
      child: child,
    ),
  );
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
