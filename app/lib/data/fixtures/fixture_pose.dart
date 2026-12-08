import 'package:shuttlesense/domain/pose.dart';

/// A right-handed overhead smash pose, taken from the skeleton drawn in the
/// Stitch `live_camera_analysis` mock-up (SVG viewBox 300 × 400).
/// Used on platforms without a live camera yet (web until S2) and in tests.
PoseFrame fixtureSmashPose({Duration timestamp = Duration.zero}) {
  const w = 300.0;
  const h = 400.0;
  final points = <int, (double, double)>{
    PoseIndex.nose: (156, 100),
    PoseIndex.leftShoulder: (138, 126),
    PoseIndex.rightShoulder: (174, 128),
    PoseIndex.leftElbow: (112, 148),
    PoseIndex.rightElbow: (188, 88),
    PoseIndex.leftWrist: (96, 172),
    PoseIndex.rightWrist: (196, 54),
    PoseIndex.leftHip: (144, 195),
    PoseIndex.rightHip: (168, 195),
    PoseIndex.leftKnee: (128, 256),
    PoseIndex.rightKnee: (184, 254),
    PoseIndex.leftAnkle: (122, 314),
    PoseIndex.rightAnkle: (194, 310),
    PoseIndex.leftHeel: (118, 320),
    PoseIndex.rightHeel: (198, 316),
  };
  return PoseFrame(
    timestamp: timestamp,
    landmarks: [
      for (var i = 0; i < PoseIndex.count; i++)
        switch (points[i]) {
          (final x, final y) => PoseLandmark(x / w, y / h, visibility: 0.95),
          null => PoseLandmark.missing,
        },
    ],
  );
}
