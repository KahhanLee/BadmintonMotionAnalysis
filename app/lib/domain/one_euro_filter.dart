import 'dart:math' as math;

import 'package:shuttlesense/domain/point3.dart';

/// The One-Euro filter: a low-pass filter whose cutoff rises with speed
/// (Casiez, Roussel & Vogel, "1€ Filter: A Simple Speed-based Low-pass
/// Filter for Noisy Input in Interactive Systems", CHI 2012).
///
/// Slow movement gets a low cutoff, which removes landmark jitter. Fast
/// movement (a swing) gets a high cutoff, so the filter adds little lag and
/// doesn't flatten the speed peak.
///
/// Driven by real timestamps, so uneven frame rates are handled.
class OneEuroFilter {
  OneEuroFilter({
    this.minCutoffHz = defaultMinCutoffHz,
    this.beta = defaultBeta,
    this.derivativeCutoffHz = defaultDerivativeCutoffHz,
  }) : assert(minCutoffHz > 0, 'minCutoffHz must be positive'),
       assert(beta >= 0, 'beta must not be negative'),
       assert(derivativeCutoffHz > 0, 'derivativeCutoffHz must be positive');

  /// Tuned for wrist positions in metres (S3) on a simulated smash (12 m/s
  /// peak, 5 mm jitter) at 12 and 30 FPS: the filtered peak stays within
  /// about 2% of the unfiltered one, and speed noise at rest drops 3–5×.
  static const defaultMinCutoffHz = 1.5;
  static const defaultBeta = 10.0;
  static const defaultDerivativeCutoffHz = 3.0;

  final double minCutoffHz;
  final double beta;
  final double derivativeCutoffHz;

  double? _value;
  double _derivative = 0;
  Duration? _time;

  /// Filters [value] measured at [timestamp]. The first value (or one at a
  /// timestamp that doesn't move forward) is returned unchanged.
  double filter(double value, Duration timestamp) {
    final previous = _value;
    final previousTime = _time;
    if (previous == null || previousTime == null) {
      _value = value;
      _time = timestamp;
      return value;
    }
    final dt =
        (timestamp - previousTime).inMicroseconds /
        Duration.microsecondsPerSecond;
    if (dt <= 0) return previous;
    final rawDerivative = (value - previous) / dt;
    _derivative = _lerp(
      _derivative,
      rawDerivative,
      _alpha(derivativeCutoffHz, dt),
    );
    final cutoff = minCutoffHz + beta * _derivative.abs();
    final filtered = _lerp(previous, value, _alpha(cutoff, dt));
    _value = filtered;
    _time = timestamp;
    return filtered;
  }

  void reset() {
    _value = null;
    _derivative = 0;
    _time = null;
  }

  static double _alpha(double cutoffHz, double dt) {
    final tau = 1 / (2 * math.pi * cutoffHz);
    return 1 / (1 + tau / dt);
  }

  static double _lerp(double from, double to, double alpha) =>
      from + alpha * (to - from);
}

/// One [OneEuroFilter] per axis of a [Point3].
class OneEuroFilter3 {
  OneEuroFilter3({
    double minCutoffHz = OneEuroFilter.defaultMinCutoffHz,
    double beta = OneEuroFilter.defaultBeta,
    double derivativeCutoffHz = OneEuroFilter.defaultDerivativeCutoffHz,
  }) : _x = OneEuroFilter(
         minCutoffHz: minCutoffHz,
         beta: beta,
         derivativeCutoffHz: derivativeCutoffHz,
       ),
       _y = OneEuroFilter(
         minCutoffHz: minCutoffHz,
         beta: beta,
         derivativeCutoffHz: derivativeCutoffHz,
       ),
       _z = OneEuroFilter(
         minCutoffHz: minCutoffHz,
         beta: beta,
         derivativeCutoffHz: derivativeCutoffHz,
       );

  final OneEuroFilter _x;
  final OneEuroFilter _y;
  final OneEuroFilter _z;

  Point3 filter(Point3 p, Duration timestamp) => (
    x: _x.filter(p.x, timestamp),
    y: _y.filter(p.y, timestamp),
    z: _z.filter(p.z, timestamp),
  );

  void reset() {
    _x.reset();
    _y.reset();
    _z.reset();
  }
}
