import 'package:shuttlesense/domain/point3.dart';
import 'package:shuttlesense/domain/pose.dart';

/// Converts landmark units to metres using the player's height (plan §0.5
/// "height calibration").
///
/// The detector's units are only roughly metric (web world landmarks) or
/// relative to the image (Android). The player's height in centimetres is
/// known from their profile. So we measure the body in landmark units and
/// scale the two to match.
///
/// Height can't be measured directly while the player lunges or jumps, but
/// bone lengths don't change with posture. So the estimate is
///   (hip→knee + knee→ankle, averaged over visible sides)
/// + (hip midpoint → shoulder midpoint)
/// divided by [segmentsToHeightRatio]. The head is left out: from the
/// recommended camera position behind the player the face is hidden.
///
/// Uses the median over recent frames, so a few bad frames don't move it.
class BodyScale {
  BodyScale({this.window = defaultWindow, this.minSamples = defaultMinSamples})
    : assert(minSamples >= 1 && minSamples <= window, 'bad sample counts');

  /// Leg (hip→knee→ankle) plus trunk (hip→shoulder) as a fraction of
  /// standing height: 0.818 − 0.039 = 0.779 for shoulder minus ankle height
  /// in Drillis & Contini's segment proportions (Winter, "Biomechanics and
  /// Motor Control of Human Movement", 4th ed., fig. 4.1).
  static const segmentsToHeightRatio = 0.779;

  static const defaultWindow = 60;
  static const defaultMinSamples = 8;

  /// Frames kept for the median.
  final int window;

  /// Frames needed before [heightUnits] gives a value.
  final int minSamples;

  final List<double> _samples = [];

  static const _legs = [
    (PoseIndex.leftHip, PoseIndex.leftKnee, PoseIndex.leftAnkle),
    (PoseIndex.rightHip, PoseIndex.rightKnee, PoseIndex.rightAnkle),
  ];

  static const _trunk = [
    PoseIndex.leftHip,
    PoseIndex.rightHip,
    PoseIndex.leftShoulder,
    PoseIndex.rightShoulder,
  ];

  /// Adds one frame. [points] are the frame's 3D points (see [PosePoints]);
  /// visibility comes from the image landmarks of [frame]. Frames without
  /// a visible trunk and at least one visible leg are skipped.
  void add(PoseFrame frame, List<Point3> points) {
    final sample = measure(frame, points);
    if (sample == null) return;
    _samples.add(sample);
    if (_samples.length > window) _samples.removeAt(0);
  }

  /// Estimated standing height in landmark units for one frame, or null
  /// when the needed joints aren't visible.
  static double? measure(PoseFrame frame, List<Point3> points) {
    if (!_trunk.every((i) => frame[i].isVisible)) return null;
    final legs = [
      for (final (hip, knee, ankle) in _legs)
        if (frame[hip].isVisible &&
            frame[knee].isVisible &&
            frame[ankle].isVisible)
          points[hip].distanceTo(points[knee]) +
              points[knee].distanceTo(points[ankle]),
    ];
    if (legs.isEmpty) return null;
    final leg = legs.reduce((a, b) => a + b) / legs.length;
    final hipMid = points[PoseIndex.leftHip].midpointTo(
      points[PoseIndex.rightHip],
    );
    final shoulderMid = points[PoseIndex.leftShoulder].midpointTo(
      points[PoseIndex.rightShoulder],
    );
    final total = leg + hipMid.distanceTo(shoulderMid);
    if (total <= 0) return null;
    return total / segmentsToHeightRatio;
  }

  /// Median standing height in landmark units, or null until [minSamples]
  /// good frames have been seen.
  double? get heightUnits {
    if (_samples.length < minSamples) return null;
    final sorted = [..._samples]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  /// Metres per landmark unit for a player [heightCm] tall, or null until
  /// calibrated.
  double? metresPerUnit(double heightCm) {
    final units = heightUnits;
    if (units == null || units <= 0 || heightCm <= 0) return null;
    return heightCm / 100 / units;
  }

  void reset() => _samples.clear();
}
