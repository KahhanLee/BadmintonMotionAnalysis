import 'dart:math' as math;
import 'dart:typed_data';

import 'package:shuttlesense/domain/pose.dart';

/// The joints of one frame as the stroke model sees them: a right-handed
/// player from behind, x and y in the same unit.
class StrokePose {
  const StrokePose(this.timestamp, this.xy);

  /// [aspectRatio] is the picture's width ÷ height. A webcam player faces the
  /// camera, but needs nothing special: the pose sources mirror that picture,
  /// and a mirrored body from the front looks like one from behind.
  factory StrokePose.of(
    PoseFrame frame, {
    required bool rightHanded,
    double aspectRatio = 1,
  }) {
    // Mirroring turns a left-hander into a right-hander. It also swaps the
    // sides, which `_leftHanded` undoes.
    final joints = rightHanded ? _rightHanded : _leftHanded;
    final xy = Float64List(joints.length * 2);
    for (final (i, joint) in joints.indexed) {
      final x = frame[joint].x * aspectRatio;
      xy[i * 2] = rightHanded ? x : -x;
      xy[i * 2 + 1] = frame[joint].y;
    }
    return StrokePose(frame.timestamp, xy);
  }

  final Duration timestamp;

  /// x and y of every joint, in the order of `COCO_JOINTS` in
  /// ml/src/strokes/features.py.
  final Float64List xy;

  static const _rightHanded = <int>[
    PoseIndex.nose,
    PoseIndex.leftShoulder,
    PoseIndex.rightShoulder,
    PoseIndex.leftElbow,
    PoseIndex.rightElbow,
    PoseIndex.leftWrist,
    PoseIndex.rightWrist,
    PoseIndex.leftHip,
    PoseIndex.rightHip,
    PoseIndex.leftKnee,
    PoseIndex.rightKnee,
    PoseIndex.leftAnkle,
    PoseIndex.rightAnkle,
  ];

  static const _leftHanded = <int>[
    PoseIndex.nose,
    PoseIndex.rightShoulder,
    PoseIndex.leftShoulder,
    PoseIndex.rightElbow,
    PoseIndex.leftElbow,
    PoseIndex.rightWrist,
    PoseIndex.leftWrist,
    PoseIndex.rightHip,
    PoseIndex.leftHip,
    PoseIndex.rightKnee,
    PoseIndex.leftKnee,
    PoseIndex.rightAnkle,
    PoseIndex.leftAnkle,
  ];

  static const _leftHipAt = 7, _rightHipAt = 8;

  /// The same pose centred between the hips and divided by the size of the
  /// skeleton, so distance to the camera doesn't matter.
  static Float64List normalise(Float64List xy) {
    double hip(int axis) =>
        (xy[_leftHipAt * 2 + axis] + xy[_rightHipAt * 2 + axis]) / 2;
    final centreX = hip(0), centreY = hip(1);
    var left = double.infinity, right = double.negativeInfinity;
    var top = double.infinity, bottom = double.negativeInfinity;
    for (var i = 0; i < xy.length; i += 2) {
      left = math.min(left, xy[i]);
      right = math.max(right, xy[i]);
      top = math.min(top, xy[i + 1]);
      bottom = math.max(bottom, xy[i + 1]);
    }
    final width = right - left, height = bottom - top;
    final size = math.max(math.sqrt(width * width + height * height), 1e-6);
    final out = Float64List(xy.length);
    for (var i = 0; i < xy.length; i += 2) {
      out[i] = (xy[i] - centreX) / size;
      out[i + 1] = (xy[i + 1] - centreY) / size;
    }
    return out;
  }
}

/// Builds the model's input: the body at fixed moments around a hit.
/// The same maths as `window` and `to_input` in ml/src/strokes/features.py.
abstract final class StrokeWindow {
  /// How long before and after the hit the model looks.
  static const reach = Duration(milliseconds: 400);
  static const step = Duration(milliseconds: 50);
  static const _steps = 17;

  /// Makes speeds about as large as positions.
  static const _speedScale = 5;

  /// A longer gap between two frames leaves too much to guess.
  static const maxGap = Duration(milliseconds: 250);

  /// Joint positions at every step around [hit], then how fast each one
  /// changes, as channels × time. Null when [poses] (oldest first) don't
  /// cover the window.
  static Float32List? around(Duration hit, List<StrokePose> poses) {
    if (poses.isEmpty) return null;
    final channels = poses.first.xy.length;
    final out = Float32List(channels * 2 * _steps);
    var after = 0;
    for (var t = 0; t < _steps; t++) {
      final at = hit - reach + step * t;
      while (after < poses.length && poses[after].timestamp < at) {
        after++;
      }
      final xy = _between(poses, after, at);
      if (xy == null) return null;
      final normalised = StrokePose.normalise(xy);
      for (var c = 0; c < channels; c++) {
        out[c * _steps + t] = normalised[c];
      }
    }
    _addSpeeds(out, channels);
    return out;
  }

  /// Fills the second half of [out] with the change per step of the first,
  /// like `np.gradient`: between both neighbours, or one at the ends.
  static void _addSpeeds(Float32List out, int channels) {
    for (var c = 0; c < channels; c++) {
      final row = c * _steps;
      for (var t = 0; t < _steps; t++) {
        final from = math.max(t - 1, 0), to = math.min(t + 1, _steps - 1);
        final change = (out[row + to] - out[row + from]) / (to - from);
        out[(channels + c) * _steps + t] = change * _speedScale;
      }
    }
  }

  /// The pose at time [at], between frame [after] - 1 and frame [after].
  static Float64List? _between(List<StrokePose> poses, int after, Duration at) {
    if (after < poses.length && poses[after].timestamp == at) {
      return poses[after].xy;
    }
    if (after == 0 || after == poses.length) return null;
    final a = poses[after - 1], b = poses[after];
    final gap = b.timestamp - a.timestamp;
    if (gap > maxGap) return null;
    final weight = (at - a.timestamp).inMicroseconds / gap.inMicroseconds;
    final xy = Float64List(a.xy.length);
    for (var i = 0; i < xy.length; i++) {
      xy[i] = a.xy[i] + (b.xy[i] - a.xy[i]) * weight;
    }
    return xy;
  }
}
