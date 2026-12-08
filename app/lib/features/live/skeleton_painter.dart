import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/domain/pose.dart';

/// Draws the pose skeleton over the camera (plan §11.3, Stitch colours:
/// mint bones, white joints, orange racket wrist).
class SkeletonPainter extends CustomPainter {
  SkeletonPainter({
    required this.frame,
    required this.boneColor,
    required this.jointColor,
    required this.jointOutline,
    required this.highlightColor,
    required this.highlightIndex,
  });

  final PoseFrame? frame;
  final Color boneColor;
  final Color jointColor;
  final Color jointOutline;
  final Color highlightColor;

  /// Landmark drawn larger in [highlightColor] (the racket wrist).
  final int highlightIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame;
    if (f == null) return;
    Offset px(int i) => Offset(f[i].x * size.width, f[i].y * size.height);
    final scale = size.shortestSide / 300;

    final bone = Paint()
      ..color = boneColor
      ..strokeWidth = 3 * scale
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in PoseIndex.bones) {
      if (f[a].isVisible && f[b].isVisible) canvas.drawLine(px(a), px(b), bone);
    }

    final fill = Paint()..color = jointColor;
    final outline = Paint()
      ..color = jointOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale;
    for (final i in PoseIndex.joints) {
      if (!f[i].isVisible || i == highlightIndex) continue;
      canvas
        ..drawCircle(px(i), 4 * scale, fill)
        ..drawCircle(px(i), 4 * scale, outline);
    }

    if (f[highlightIndex].isVisible) {
      canvas
        ..drawCircle(
          px(highlightIndex),
          7 * scale,
          Paint()..color = highlightColor,
        )
        ..drawCircle(
          px(highlightIndex),
          7 * scale,
          Paint()
            ..color = jointColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * scale,
        );
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter old) =>
      old.frame != frame ||
      old.highlightIndex != highlightIndex ||
      old.boneColor != boneColor;
}
