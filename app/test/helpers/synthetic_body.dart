import 'dart:math' as math;

import 'package:shuttlesense/domain/body_scale.dart';
import 'package:shuttlesense/domain/point3.dart';
import 'package:shuttlesense/domain/pose.dart';

/// Image height covered by the body, as a fraction.
const syntheticImageBodyHeight = 0.5;

/// A skeleton whose bone lengths add up to exactly [heightUnits] under
/// [BodyScale.segmentsToHeightRatio], so tests know the true scale.
///
/// World points (x right, y down, z towards the camera) are centred
/// between the hips like MediaPipe's. Image landmarks are the world points
/// scaled so the body covers [syntheticImageBodyHeight] of the picture,
/// shifted right by [imageShiftX].
PoseFrame syntheticBody({
  required Duration at,
  double heightUnits = 1.7,
  Point3? rightWrist,
  Point3? leftWrist,
  double kneeBendDegrees = 0,
  double imageShiftX = 0,
  bool withWorld = true,
  Set<int> hidden = const {},
}) {
  final h = heightUnits;
  // Leg 0.491 H + trunk 0.288 H = 0.779 H (BodyScale.segmentsToHeightRatio).
  const thigh = 0.245, shank = 0.246, trunk = 0.288;
  final bend = kneeBendDegrees * math.pi / 180;
  Point3 knee(double x) =>
      (x: x, y: thigh * h * math.cos(bend), z: thigh * h * math.sin(bend));
  Point3 ankle(double x) => (x: x, y: knee(x).y + shank * h, z: knee(x).z);
  final halfWidth = 0.1 * h;
  final points = List<Point3>.filled(PoseIndex.count, (x: 0, y: 0, z: 0));
  points[PoseIndex.nose] = (x: 0, y: -0.4 * h, z: 0);
  points[PoseIndex.leftShoulder] = (x: halfWidth, y: -trunk * h, z: 0);
  points[PoseIndex.rightShoulder] = (x: -halfWidth, y: -trunk * h, z: 0);
  points[PoseIndex.leftElbow] = (x: 0.2 * h, y: -0.15 * h, z: 0);
  points[PoseIndex.rightElbow] = (x: -0.2 * h, y: -0.15 * h, z: 0);
  points[PoseIndex.leftWrist] = leftWrist ?? (x: 0.25 * h, y: 0, z: 0);
  points[PoseIndex.rightWrist] = rightWrist ?? (x: -0.25 * h, y: 0, z: 0);
  points[PoseIndex.leftHip] = (x: halfWidth, y: 0, z: 0);
  points[PoseIndex.rightHip] = (x: -halfWidth, y: 0, z: 0);
  points[PoseIndex.leftKnee] = knee(halfWidth);
  points[PoseIndex.rightKnee] = knee(-halfWidth);
  points[PoseIndex.leftAnkle] = ankle(halfWidth);
  points[PoseIndex.rightAnkle] = ankle(-halfWidth);
  points[PoseIndex.leftHeel] = ankle(halfWidth);
  points[PoseIndex.rightHeel] = ankle(-halfWidth);

  final k = syntheticImageBodyHeight / h;
  return PoseFrame(
    timestamp: at,
    landmarks: [
      for (final (i, p) in points.indexed)
        PoseLandmark(
          0.5 + imageShiftX + p.x * k,
          0.5 + p.y * k,
          z: p.z * k,
          visibility: hidden.contains(i) ? 0 : 1,
        ),
    ],
    world: withWorld
        ? [for (final p in points) PoseLandmark(p.x, p.y, z: p.z)]
        : null,
  );
}

/// A timestamp [frame] frames in at [fps].
Duration frameTime(int frame, {double fps = 30}) => Duration(
  microseconds: (frame * Duration.microsecondsPerSecond / fps).round(),
);
