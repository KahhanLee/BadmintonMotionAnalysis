import 'dart:collection';

import 'package:shuttlesense/domain/pose.dart';

/// Live FPS from the timestamps of processed frames (plan §3.5), averaged
/// over a sliding window so the badge doesn't flicker.
class FpsMeter {
  FpsMeter({this.window = const Duration(seconds: 1)});

  final Duration window;
  final Queue<Duration> _stamps = Queue();

  /// Records a processed frame.
  void add(Duration timestamp) {
    _stamps.addLast(timestamp);
    while (_stamps.length > 1 && timestamp - _stamps.first > window) {
      _stamps.removeFirst();
    }
  }

  /// Frames per second over the window, or 0 with fewer than 2 frames.
  double get fps {
    if (_stamps.length < 2) return 0;
    final span = _stamps.last - _stamps.first;
    if (span <= Duration.zero) return 0;
    return (_stamps.length - 1) *
        Duration.microsecondsPerSecond /
        span.inMicroseconds;
  }

  void reset() => _stamps.clear();
}

enum FramingStatus {
  noPerson('No player in view'),
  partial('Show head to feet'),
  tooFar('Move closer'),
  tooClose('Move back'),
  optimal('Framing Optimal');

  const FramingStatus(this.label);

  final String label;

  bool get isOptimal => this == FramingStatus.optimal;
}

/// "Framing Optimal" rule (plan §3.5): head to ankles visible, and the body
/// filling 40–80% of the frame height.
abstract final class FramingCheck {
  static const minBodyHeight = 0.4;
  static const maxBodyHeight = 0.8;

  static const _required = [
    PoseIndex.nose,
    PoseIndex.leftShoulder,
    PoseIndex.rightShoulder,
    PoseIndex.leftHip,
    PoseIndex.rightHip,
    PoseIndex.leftAnkle,
    PoseIndex.rightAnkle,
  ];

  static FramingStatus evaluate(PoseFrame? frame) {
    if (frame == null) return FramingStatus.noPerson;
    final visible = _required.where((i) => frame[i].isVisible).length;
    if (visible == 0) return FramingStatus.noPerson;
    if (visible < _required.length) return FramingStatus.partial;

    final ys = _required.map((i) => frame[i].y);
    final top = ys.reduce((a, b) => a < b ? a : b);
    final bottom = ys.reduce((a, b) => a > b ? a : b);
    final height = bottom - top;
    if (height < minBodyHeight) return FramingStatus.tooFar;
    if (height > maxBodyHeight) return FramingStatus.tooClose;
    return FramingStatus.optimal;
  }
}
