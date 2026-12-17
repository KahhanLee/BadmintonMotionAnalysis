import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/domain/pose.dart';

/// Draws the pose skeleton over the camera (plan §11.3, Stitch colours:
/// mint bones, white joints, orange racket wrist), and a ring at the feet of
/// the player who is followed.
class SkeletonPainter extends CustomPainter {
  SkeletonPainter({
    required this.frame,
    required this.boneColor,
    required this.jointColor,
    required this.jointOutline,
    required this.highlightColor,
    required this.highlightIndex,
    this.showRing = false,
  });

  final PoseFrame? frame;
  final Color boneColor;
  final Color jointColor;
  final Color jointOutline;
  final Color highlightColor;

  /// Landmark drawn larger in [highlightColor] (the racket wrist).
  final int highlightIndex;

  /// Draws the ring, for videos with several people.
  final bool showRing;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame;
    if (f == null) return;
    Offset px(int i) => Offset(f[i].x * size.width, f[i].y * size.height);
    final scale = _scaleFor(f, size);

    if (showRing) _drawRing(canvas, f, size, scale);

    // A dark edge first: mint alone disappears on a green court.
    for (final (color, width) in [(jointOutline, 5.0), (boneColor, 3.0)]) {
      final bone = Paint()
        ..color = color
        ..strokeWidth = width * scale
        ..strokeCap = StrokeCap.round;
      for (final (a, b) in PoseIndex.bones) {
        if (f[a].isVisible && f[b].isVisible) {
          canvas.drawLine(px(a), px(b), bone);
        }
      }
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

  /// An ellipse on the floor under the hips, like in sports broadcasts.
  void _drawRing(Canvas canvas, PoseFrame f, Size size, double scale) {
    const hips = [PoseIndex.leftHip, PoseIndex.rightHip];
    const ankles = [PoseIndex.leftAnkle, PoseIndex.rightAnkle];
    if (![...hips, ...ankles].every((i) => f[i].isVisible)) return;
    final hipX = hips.map((i) => f[i].x).reduce((a, b) => (a + b) / 2);
    final hipY = hips.map((i) => f[i].y).reduce(math.min);
    final floor = ankles.map((i) => f[i].y).reduce(math.max);
    final legs = (floor - hipY).abs() * size.height;
    final ring = Rect.fromCenter(
      center: Offset(hipX * size.width, floor * size.height),
      width: legs * 1.3,
      height: legs * 0.4,
    );
    for (final (color, width) in [(jointOutline, 5.0), (highlightColor, 3.0)]) {
      canvas.drawOval(
        ring,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * scale,
      );
    }
  }

  /// Thinner lines for a small player, or the joints would cover them.
  static double _scaleFor(PoseFrame frame, Size size) {
    final full = size.shortestSide / 300;
    final ys = [
      for (final i in PoseIndex.joints)
        if (frame[i].isVisible) frame[i].y,
    ];
    if (ys.isEmpty) return full;
    final height = (ys.reduce(math.max) - ys.reduce(math.min)) * size.height;
    return (height / 200).clamp(full * 0.6, full);
  }

  @override
  bool shouldRepaint(SkeletonPainter old) =>
      old.frame != frame ||
      old.showRing != showRing ||
      old.highlightIndex != highlightIndex ||
      old.boneColor != boneColor;
}
