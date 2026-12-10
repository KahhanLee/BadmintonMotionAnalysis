/// Platform-neutral pose data. ML Kit (Android) and MediaPipe JS (web) both
/// produce the same 33 BlazePose landmarks, so everything downstream
/// (skeleton, speed, strokes) works on [PoseFrame] only (plan §0.3).
library;

/// BlazePose landmark indices. Use these names, never raw numbers
/// (CLAUDE.md rule).
abstract final class PoseIndex {
  static const nose = 0;
  static const leftEye = 2;
  static const rightEye = 5;
  static const leftEar = 7;
  static const rightEar = 8;
  static const leftShoulder = 11;
  static const rightShoulder = 12;
  static const leftElbow = 13;
  static const rightElbow = 14;
  static const leftWrist = 15;
  static const rightWrist = 16;
  static const leftHip = 23;
  static const rightHip = 24;
  static const leftKnee = 25;
  static const rightKnee = 26;
  static const leftAnkle = 27;
  static const rightAnkle = 28;
  static const leftHeel = 29;
  static const rightHeel = 30;

  static const count = 33;

  /// Lines drawn by the skeleton overlay (plan §11.3).
  static const bones = <(int, int)>[
    (leftShoulder, rightShoulder),
    (leftShoulder, leftElbow),
    (leftElbow, leftWrist),
    (rightShoulder, rightElbow),
    (rightElbow, rightWrist),
    (leftShoulder, leftHip),
    (rightShoulder, rightHip),
    (leftHip, rightHip),
    (leftHip, leftKnee),
    (leftKnee, leftAnkle),
    (rightHip, rightKnee),
    (rightKnee, rightAnkle),
  ];

  /// Joints drawn as dots.
  static const joints = <int>[
    leftShoulder,
    rightShoulder,
    leftElbow,
    rightElbow,
    leftWrist,
    rightWrist,
    leftHip,
    rightHip,
    leftKnee,
    rightKnee,
    leftAnkle,
    rightAnkle,
  ];

  /// The 17 joints shared with the COCO keypoint format, in COCO order.
  /// Public stroke datasets (TemPose) use COCO, so stroke features use only
  /// these (plan §0.4).
  static const coco17 = <int>[
    nose,
    leftEye,
    rightEye,
    leftEar,
    rightEar,
    leftShoulder,
    rightShoulder,
    leftElbow,
    rightElbow,
    leftWrist,
    rightWrist,
    leftHip,
    rightHip,
    leftKnee,
    rightKnee,
    leftAnkle,
    rightAnkle,
  ];

  /// The racket-hand wrist for a player.
  static int racketWrist({required bool rightHanded}) =>
      rightHanded ? rightWrist : leftWrist;
}

/// One landmark, normalised to the upright image as the user sees it
/// (front-camera frames are mirrored to match the preview):
/// x and y in 0..1 from the top-left; visibility in 0..1.
class PoseLandmark {
  const PoseLandmark(this.x, this.y, {this.z = 0, this.visibility = 1});

  /// A landmark the detector didn't return.
  static const missing = PoseLandmark(0, 0, visibility: 0);

  final double x;
  final double y;
  final double z;
  final double visibility;

  bool get isVisible => visibility > PoseFrame.visibilityThreshold;
}

/// One detected pose at a point in time.
class PoseFrame {
  PoseFrame({
    required this.timestamp,
    required List<PoseLandmark> landmarks,
    List<PoseLandmark>? world,
  }) : assert(landmarks.length == PoseIndex.count, 'expected 33 landmarks'),
       assert(
         world == null || world.length == PoseIndex.count,
         'expected 33 world landmarks',
       ),
       landmarks = List.unmodifiable(landmarks),
       world = world == null ? null : List.unmodifiable(world);

  /// A frame with nobody in it.
  factory PoseFrame.empty(Duration timestamp) => PoseFrame(
    timestamp: timestamp,
    landmarks: List.filled(PoseIndex.count, PoseLandmark.missing),
  );

  /// Landmarks below this are treated as not visible (plan §3.5).
  static const visibilityThreshold = 0.5;

  final Duration timestamp;
  final List<PoseLandmark> landmarks;

  /// 3D landmarks in metres, centred between the hips (plan §0.5), or null
  /// when the detector doesn't provide them. Used for swing speed (S3).
  final List<PoseLandmark>? world;

  /// True when the landmark is visible and inside the picture.
  bool isInFrame(int index) {
    final l = landmarks[index];
    return l.isVisible && l.x >= 0 && l.x <= 1 && l.y >= 0 && l.y <= 1;
  }

  /// True when at least one landmark is visible.
  bool get hasPerson => landmarks.any((l) => l.isVisible);

  PoseLandmark operator [](int index) => landmarks[index];
}
