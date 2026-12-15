import 'package:shuttlesense/domain/body_scale.dart';
import 'package:shuttlesense/domain/impact_detector.dart';
import 'package:shuttlesense/domain/point3.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/swing_speed.dart';

/// What the Live screen shows about swings.
class SwingState {
  const SwingState({
    this.currentKmh,
    this.lastSwing,
    this.maxKmh,
    this.swingCount = 0,
    this.needsHeight = false,
    this.calibrating = false,
  });

  /// Wrist speed of the latest frame, or null when not measurable.
  final double? currentKmh;

  /// The most recent swing.
  final SwingEvent? lastSwing;

  /// Fastest swing since the source started.
  final double? maxKmh;
  final int swingCount;

  /// The player's height isn't set, so speed can't be scaled.
  final bool needsHeight;

  /// Height is set but the body hasn't been measured yet.
  final bool calibrating;

  static const initial = SwingState();
}

/// Turns live poses into swing speeds and swings (plan §0.6 S3):
/// [BodyScale] for metres, [SwingSpeedEstimator] for wrist speed and
/// [ImpactDetector] for swings.
class SwingTracker {
  SwingTracker({required bool rightHanded, required this.heightCm})
    : _speed = SwingSpeedEstimator(rightHanded: rightHanded) {
    _state = SwingState(needsHeight: !_hasHeight, calibrating: _hasHeight);
  }

  /// The player's height, or null when not set.
  final double? heightCm;

  final SwingSpeedEstimator _speed;
  final BodyScale _scale = BodyScale();
  final ImpactDetector _impacts = ImpactDetector();
  late SwingState _state;

  bool get _hasHeight => (heightCm ?? 0) > 0;

  SwingState get state => _state;

  /// Adds a frame: [frame] is the tracked player, or null when nobody is in
  /// view. [aspectRatio] is the preview's width ÷ height.
  SwingState update(PoseFrame? frame, {double aspectRatio = 1}) {
    final height = heightCm;
    if (frame == null || height == null || height <= 0) {
      _speed.reset();
      return _apply(null, _impacts.flush());
    }
    final points = PosePoints.of(frame, aspectRatio: aspectRatio);
    _scale.add(frame, points);
    final metresPerUnit = _scale.metresPerUnit(height);
    if (metresPerUnit == null) return _apply(null, null);
    final kmh = _speed.update(frame, points, metresPerUnit: metresPerUnit);
    return _apply(kmh, _impacts.add(frame.timestamp, kmh));
  }

  /// Ends a swing in progress, e.g. when frames stop arriving.
  SwingState interrupt() {
    _speed.reset();
    return _apply(null, _impacts.flush());
  }

  SwingState _apply(double? kmh, SwingEvent? swing) {
    final previousMax = _state.maxKmh;
    _state = SwingState(
      currentKmh: kmh,
      lastSwing: swing ?? _state.lastSwing,
      maxKmh: swing == null
          ? previousMax
          : (previousMax == null || swing.peakKmh > previousMax
                ? swing.peakKmh
                : previousMax),
      swingCount: _state.swingCount + (swing == null ? 0 : 1),
      needsHeight: !_hasHeight,
      calibrating: _hasHeight && _scale.heightUnits == null,
    );
    return _state;
  }
}
