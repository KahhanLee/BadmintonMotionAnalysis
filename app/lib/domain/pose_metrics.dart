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

/// Picks the player to track when several people are in frame (plan §0.2).
/// With the phone behind the baseline, the player is the largest person;
/// the opponent and people on other courts are smaller.
abstract final class PoseSelection {
  /// Index of the pose with the largest visible bounding box, or null when
  /// no pose has a visible landmark. [aspectRatio] is image width ÷ height,
  /// so areas compare in real proportions.
  static int? largest(
    List<List<PoseLandmark>> poses, {
    double aspectRatio = 1,
  }) {
    int? best;
    var bestArea = -1.0;
    for (var i = 0; i < poses.length; i++) {
      final area = visibleArea(poses[i], aspectRatio: aspectRatio);
      if (area != null && area > bestArea) {
        best = i;
        bestArea = area;
      }
    }
    return best;
  }

  /// Bounding-box area of the visible landmarks, or null if none are.
  static double? visibleArea(
    List<PoseLandmark> pose, {
    double aspectRatio = 1,
  }) {
    final visible = pose.where((l) => l.isVisible);
    if (visible.isEmpty) return null;
    var minX = double.infinity, maxX = double.negativeInfinity;
    var minY = double.infinity, maxY = double.negativeInfinity;
    for (final l in visible) {
      if (l.x < minX) minX = l.x;
      if (l.x > maxX) maxX = l.x;
      if (l.y < minY) minY = l.y;
      if (l.y > maxY) maxY = l.y;
    }
    return (maxX - minX) * aspectRatio * (maxY - minY);
  }
}

enum FramingStatus {
  noPerson('No player in view', 'No player found'),
  partial('Show head to feet', 'Player cut off'),
  tooFar('Move closer', 'Player small in frame'),
  tooClose('Move back', 'Player too close'),
  optimal('Framing Optimal', 'Framing Optimal');

  const FramingStatus(this.label, this.videoLabel);

  /// Instruction for a live camera.
  final String label;

  /// Neutral wording for a recorded video, which the user can't reframe.
  final String videoLabel;

  bool get isOptimal => this == FramingStatus.optimal;
}

/// "Framing Optimal" rule (plan §3.5, adapted in v1.4 for a tripod behind
/// the baseline): head, shoulders, hips and ankles inside the picture, and
/// the body 15–90% of the frame height (players that small are followed in a
/// close-up, see PlayerFollower). From behind the face is hidden, so
/// the head counts if the nose or either ear is visible. The near player is
/// smaller at the net than at the baseline, hence the wide range.
abstract final class FramingCheck {
  static const minBodyHeight = 0.15;
  static const maxBodyHeight = 0.9;

  static const _head = [PoseIndex.nose, PoseIndex.leftEar, PoseIndex.rightEar];

  static const _body = [
    PoseIndex.leftShoulder,
    PoseIndex.rightShoulder,
    PoseIndex.leftHip,
    PoseIndex.rightHip,
    PoseIndex.leftAnkle,
    PoseIndex.rightAnkle,
  ];

  static FramingStatus evaluate(PoseFrame? frame) {
    if (frame == null || !frame.hasPerson) return FramingStatus.noPerson;
    final head = _head.where(frame.isInFrame).toList();
    final bodyInFrame = _body.every(frame.isInFrame);
    if (head.isEmpty || !bodyInFrame) return FramingStatus.partial;

    final ys = [...head, ..._body].map((i) => frame[i].y);
    final top = ys.reduce((a, b) => a < b ? a : b);
    final bottom = ys.reduce((a, b) => a > b ? a : b);
    final height = bottom - top;
    if (height < minBodyHeight) return FramingStatus.tooFar;
    if (height > maxBodyHeight) return FramingStatus.tooClose;
    return FramingStatus.optimal;
  }
}
