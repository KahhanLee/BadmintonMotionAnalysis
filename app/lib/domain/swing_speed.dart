import 'dart:math' as math;

import 'package:shuttlesense/domain/one_euro_filter.dart';
import 'package:shuttlesense/domain/point3.dart';
import 'package:shuttlesense/domain/pose.dart';

/// Estimated racket-hand wrist speed, frame by frame (plan §0.5, S3).
///
/// The wrist position is converted to metres (scale from `BodyScale`) and
/// smoothed with a [OneEuroFilter3]. Speed is the distance between
/// consecutive smoothed positions over the real time between them.
///
/// On the web the points are world landmarks centred between the hips, so
/// this is the wrist's speed relative to the body: running across the court
/// doesn't count as swing speed.
///
/// Limit: each value is an average over one frame gap. At 12–15 FPS that
/// is 70–80 ms, longer than the fastest part of a smash, so peaks are
/// under-estimated: in a simulation, a 43 km/h wrist peak reads about
/// 25 km/h at 12 FPS and 39 km/h at 30 FPS. That's why the app labels it
/// "Est." (E4 studies it).
class SwingSpeedEstimator {
  SwingSpeedEstimator({
    required this.rightHanded,
    OneEuroFilter3? filter,
    this.maxGap = defaultMaxGap,
  }) : _filter = filter ?? OneEuroFilter3();

  /// A longer gap between frames restarts the estimate (dropped frames,
  /// a video loop, or the player leaving the picture).
  static const defaultMaxGap = Duration(milliseconds: 250);

  /// Faster than any human wrist (elite smashes are around 50 km/h at the
  /// wrist): such a value comes from a detection glitch and is dropped.
  static const maxPlausibleKmh = 90.0;

  /// A hip-centre jump larger than this (fraction of the image height) in
  /// one frame means the detector switched to another person.
  static const maxCentreJump = 0.25;

  static const _metresPerSecondToKmh = 3.6;

  final bool rightHanded;
  final Duration maxGap;
  final OneEuroFilter3 _filter;

  Point3? _lastWrist;
  Duration? _lastTime;
  ({double x, double y})? _lastCentre;

  int get _wrist => PoseIndex.racketWrist(rightHanded: rightHanded);

  /// Wrist speed in km/h for [frame], or null when it can't be measured
  /// yet (first frame, wrist hidden, after a gap, a person switch or a
  /// glitch). [points] are the frame's 3D points (see [PosePoints]).
  double? update(
    PoseFrame frame,
    List<Point3> points, {
    required double metresPerUnit,
  }) {
    if (!frame[_wrist].isVisible) {
      reset();
      return null;
    }
    final t = frame.timestamp;
    if (_switchedPerson(frame) || _isGap(t)) reset();
    _lastCentre = _hipCentre(frame);

    // Filtered in metres, so the filter's tuning holds on every platform
    // whatever the landmark units.
    final raw = points[_wrist];
    final wrist = _filter.filter((
      x: raw.x * metresPerUnit,
      y: raw.y * metresPerUnit,
      z: raw.z * metresPerUnit,
    ), t);
    final previous = _lastWrist;
    final previousTime = _lastTime;
    _lastWrist = wrist;
    _lastTime = t;
    if (previous == null || previousTime == null) return null;

    final dt =
        (t - previousTime).inMicroseconds / Duration.microsecondsPerSecond;
    final kmh = wrist.distanceTo(previous) / dt * _metresPerSecondToKmh;
    if (!kmh.isFinite || kmh > maxPlausibleKmh) {
      reset();
      return null;
    }
    return kmh;
  }

  /// Forgets the previous frame, e.g. when the video changes.
  void reset() {
    _filter.reset();
    _lastWrist = null;
    _lastTime = null;
    _lastCentre = null;
  }

  bool _isGap(Duration t) {
    final last = _lastTime;
    if (last == null) return false;
    final dt = t - last;
    return dt <= Duration.zero || dt > maxGap;
  }

  bool _switchedPerson(PoseFrame frame) {
    final last = _lastCentre;
    final now = _hipCentre(frame);
    if (last == null || now == null) return false;
    final dx = now.x - last.x, dy = now.y - last.y;
    return math.sqrt(dx * dx + dy * dy) > maxCentreJump;
  }

  static ({double x, double y})? _hipCentre(PoseFrame frame) {
    final left = frame[PoseIndex.leftHip];
    final right = frame[PoseIndex.rightHip];
    if (!left.isVisible || !right.isVisible) return null;
    return (x: (left.x + right.x) / 2, y: (left.y + right.y) / 2);
  }
}
