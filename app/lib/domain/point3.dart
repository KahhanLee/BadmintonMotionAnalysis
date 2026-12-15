import 'dart:math' as math;

import 'package:shuttlesense/domain/pose.dart';

/// A 3D point, in the units of the landmark set it came from.
typedef Point3 = ({double x, double y, double z});

extension Point3Math on Point3 {
  double distanceTo(Point3 other) {
    final dx = x - other.x, dy = y - other.y, dz = z - other.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  Point3 midpointTo(Point3 other) =>
      (x: (x + other.x) / 2, y: (y + other.y) / 2, z: (z + other.z) / 2);
}

/// The 3D body points used for speed and body scale (plan §0.5).
abstract final class PosePoints {
  /// World landmarks when the detector gives them (web: roughly metres,
  /// centred between the hips). Otherwise image landmarks, with x and z
  /// multiplied by [aspectRatio] (width ÷ height) so all three axes are in
  /// units of the image height. ML Kit's z uses the same scale as x
  /// (Android).
  ///
  /// The units don't matter downstream: `BodyScale` measures the body in
  /// the same units and converts them to metres with the player's height.
  static List<Point3> of(PoseFrame frame, {double aspectRatio = 1}) {
    final world = frame.world;
    if (world != null) {
      return [for (final l in world) (x: l.x, y: l.y, z: l.z)];
    }
    return [
      for (final l in frame.landmarks)
        (x: l.x * aspectRatio, y: l.y, z: l.z * aspectRatio),
    ];
  }

  /// True when the detector returned real 3D world landmarks.
  static bool hasWorld(PoseFrame frame) => frame.world != null;
}
