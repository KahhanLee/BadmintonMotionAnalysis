import 'dart:math' as math;

import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/pose.dart';

/// A square part of the picture. The unit is the picture's height, on both
/// axes, so distances are true whatever the aspect ratio.
class PictureArea {
  const PictureArea({required this.x, required this.y, required this.size});

  /// The centre.
  final double x;
  final double y;

  /// The length of a side.
  final double size;

  @override
  String toString() => 'PictureArea($x, $y, size: $size)';
}

/// Where a person is (the middle of the hips), how big, and their colours.
class TrackedBody {
  const TrackedBody(this.x, this.y, this.size, {this.look});

  /// Null when the hips or most of the body can't be seen.
  static TrackedBody? of(
    List<PoseLandmark> pose,
    double aspectRatio, {
    PlayerLook? look,
  }) {
    final left = pose[PoseIndex.leftHip], right = pose[PoseIndex.rightHip];
    if (!left.isVisible || !right.isVisible) return null;
    final visible = [
      for (final i in PoseIndex.coco17)
        if (pose[i].isVisible) pose[i],
    ];
    if (visible.length < _minJoints) return null;
    final xs = visible.map((p) => p.x * aspectRatio);
    final ys = visible.map((p) => p.y);
    final width = xs.reduce(math.max) - xs.reduce(math.min);
    final height = ys.reduce(math.max) - ys.reduce(math.min);
    return TrackedBody(
      (left.x + right.x) / 2 * aspectRatio,
      (left.y + right.y) / 2,
      math.sqrt(width * width + height * height),
      look: look,
    );
  }

  static const _minJoints = 8;

  final double x;
  final double y;

  /// Diagonal of the box around the body, in picture heights.
  final double size;

  /// Only known on frames where the colours were read.
  final PlayerLook? look;

  double distanceTo(double x, double y) =>
      math.sqrt(math.pow(this.x - x, 2) + math.pow(this.y - y, 2));

  TrackedBody moved(double dx, double dy) => TrackedBody(x + dx, y + dy, size);
}
