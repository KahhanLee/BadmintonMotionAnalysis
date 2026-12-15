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

/// Keeps following the same player across frames (plan §0.2).
///
/// Picking the largest person every frame jumps between people of similar
/// size (a lunge against a standing opponent). This sticks with the person
/// nearest the last pick, and only switches when someone else is clearly
/// larger or the tracked player is gone.
class PoseTracker {
  PoseTracker({this.switchRatio = 1.5, this.maxJump = 0.25});

  /// Another person must be this many times larger to take over.
  final double switchRatio;

  /// A centre further than this (fraction of the frame height) from the last
  /// pick counts as a different person.
  final double maxJump;

  ({double x, double y})? _last;
  bool _switched = false;

  /// True when the last [select] picked a different person than the one
  /// followed before (not true for the first pick after a reset or loss).
  bool get lastSelectionSwitched => _switched;

  /// Index of the pose to follow, or null when nobody is visible.
  int? select(List<List<PoseLandmark>> poses, {double aspectRatio = 1}) {
    _switched = false;
    final largest = PoseSelection.largest(poses, aspectRatio: aspectRatio);
    if (largest == null) {
      _last = null;
      return null;
    }
    var chosen = largest;
    final last = _last;
    var followed = last == null;
    if (last != null) {
      int? nearest;
      var nearestDistance = double.infinity;
      for (var i = 0; i < poses.length; i++) {
        final c = _centre(poses[i], aspectRatio);
        if (c == null) continue;
        final dx = c.x - last.x, dy = c.y - last.y;
        final distance = dx * dx + dy * dy;
        if (distance < nearestDistance) {
          nearest = i;
          nearestDistance = distance;
        }
      }
      if (nearest != null && nearestDistance <= maxJump * maxJump) {
        final nearestArea =
            PoseSelection.visibleArea(
              poses[nearest],
              aspectRatio: aspectRatio,
            ) ??
            0;
        final largestArea =
            PoseSelection.visibleArea(
              poses[largest],
              aspectRatio: aspectRatio,
            ) ??
            0;
        if (largestArea <= nearestArea * switchRatio) {
          chosen = nearest;
          followed = true;
        }
      }
    }
    _switched = !followed;
    _last = _centre(poses[chosen], aspectRatio);
    return chosen;
  }

  /// Forget the tracked player (e.g. a new video starts).
  void reset() {
    _last = null;
    _switched = false;
  }

  static ({double x, double y})? _centre(
    List<PoseLandmark> pose,
    double aspectRatio,
  ) {
    final visible = pose.where((l) => l.isVisible).toList();
    if (visible.isEmpty) return null;
    var x = 0.0, y = 0.0;
    for (final l in visible) {
      x += l.x;
      y += l.y;
    }
    return (x: x / visible.length * aspectRatio, y: y / visible.length);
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
/// the body 25–90% of the frame height. From behind the face is hidden, so
/// the head counts if the nose or either ear is visible. The near player is
/// smaller at the net than at the baseline, hence the wide range.
abstract final class FramingCheck {
  static const minBodyHeight = 0.25;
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
