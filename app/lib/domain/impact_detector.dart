/// One detected swing: the wrist-speed peak (plan §0.6 S3: impact = wrist
/// speed peak).
class SwingEvent {
  const SwingEvent({required this.at, required this.peakKmh});

  /// Time of the fastest frame, taken as the moment of impact.
  final Duration at;

  /// Estimated peak wrist speed.
  final double peakKmh;

  @override
  bool operator ==(Object other) =>
      other is SwingEvent && other.at == at && other.peakKmh == peakKmh;

  @override
  int get hashCode => Object.hash(at, peakKmh);

  @override
  String toString() => 'SwingEvent(at: $at, peakKmh: $peakKmh)';
}

/// Finds swings in a stream of wrist speeds.
///
/// A swing starts when the speed rises above [thresholdKmh] and ends when
/// it falls below [releaseRatio] × [thresholdKmh] (hysteresis, so noise
/// around the threshold isn't counted twice). The swing is reported when it
/// ends, at its fastest frame. A swing whose peak comes within [refractory]
/// of the previous one is the same stroke (e.g. the follow-through) and
/// isn't reported again.
class ImpactDetector {
  ImpactDetector({
    this.thresholdKmh = defaultThresholdKmh,
    this.releaseRatio = defaultReleaseRatio,
    this.refractory = defaultRefractory,
  }) : assert(thresholdKmh > 0, 'thresholdKmh must be positive'),
       assert(
         releaseRatio > 0 && releaseRatio <= 1,
         'releaseRatio must be in (0, 1]',
       );

  /// Faster than walking arm swing or racket preparation, slower than
  /// any real stroke's wrist peak.
  static const defaultThresholdKmh = 15.0;
  static const defaultReleaseRatio = 0.6;

  /// About the shortest time between two real strokes in a rally.
  static const defaultRefractory = Duration(milliseconds: 400);

  final double thresholdKmh;
  final double releaseRatio;
  final Duration refractory;

  SwingEvent? _candidate;
  Duration? _lastEventAt;

  /// Adds the speed at [timestamp] (null when it couldn't be measured,
  /// which ends a swing in progress). Returns a swing when one has just
  /// ended.
  SwingEvent? add(Duration timestamp, double? kmh) {
    final candidate = _candidate;
    if (kmh == null) return _finish();
    if (candidate == null) {
      if (kmh >= thresholdKmh) {
        _candidate = SwingEvent(at: timestamp, peakKmh: kmh);
      }
      return null;
    }
    if (kmh > candidate.peakKmh) {
      _candidate = SwingEvent(at: timestamp, peakKmh: kmh);
      return null;
    }
    if (kmh < thresholdKmh * releaseRatio) return _finish();
    return null;
  }

  /// Reports a swing in progress (e.g. when the video stops).
  SwingEvent? flush() => _finish();

  void reset() {
    _candidate = null;
    _lastEventAt = null;
  }

  SwingEvent? _finish() {
    final candidate = _candidate;
    _candidate = null;
    if (candidate == null) return null;
    final last = _lastEventAt;
    if (last != null && candidate.at - last < refractory) return null;
    _lastEventAt = candidate.at;
    return candidate;
  }
}
