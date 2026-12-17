import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';

/// Picks one of the detected poses, or null when none is the player. The
/// looks belong to the poses, in the same order.
typedef PoseChooser = int? Function(
  List<List<PoseLandmark>> poses,
  List<PlayerLook> looks,
);

/// Turns the web bridge's output (web/pose_bridge.js) into a [PoseFrame].
///
/// Plain Dart with no `dart:js_interop`, so it runs in unit tests on the VM.
abstract final class MediaPipeDecoding {
  /// Per pose: 33 × (x, y, z, visibility) image landmarks, then
  /// 33 × (x, y, z) world landmarks, then the body-part colours. Must match
  /// `FLOATS_PER_POSE` in the JS.
  static const floatsPerPose = _lookStart + PlayerLook.partCount * 3;
  static const _lookStart = PoseIndex.count * 4 + PoseIndex.count * 3;

  /// Decodes `[poseCount, ...poses]` and keeps one person: the one
  /// [choose] picks, or the largest without it. Malformed data or
  /// no person gives an empty frame, so the UI drops the skeleton instead of
  /// freezing it.
  ///
  /// [mirror] flips image x to match a mirrored (selfie) preview. World
  /// landmarks are never mirrored: they describe the real body, and
  /// mirroring them would swap its left and right sides.
  static PoseFrame decode(
    List<double> data, {
    required Duration timestamp,
    required bool mirror,
    double aspectRatio = 1,
    PoseChooser? choose,
  }) {
    final poses = _allPoses(data, mirror: mirror);
    final best = choose != null
        ? choose(poses, [
            for (var p = 0; p < poses.length; p++)
              PlayerLook.fromList(data, 1 + p * floatsPerPose + _lookStart),
          ])
        : PoseSelection.largest(poses, aspectRatio: aspectRatio);
    if (best == null) return PoseFrame.empty(timestamp);
    return PoseFrame(
      timestamp: timestamp,
      landmarks: poses[best],
      world: _worldLandmarks(
        data,
        1 + best * floatsPerPose + PoseIndex.count * 4,
      ),
    );
  }

  static List<List<PoseLandmark>> _allPoses(
    List<double> data, {
    required bool mirror,
  }) {
    if (data.isEmpty) return const [];
    final count = data.first.round();
    if (count <= 0 || data.length != 1 + count * floatsPerPose) {
      return const [];
    }
    return [
      for (var p = 0; p < count; p++)
        _imageLandmarks(data, 1 + p * floatsPerPose, mirror: mirror),
    ];
  }

  static List<PoseLandmark> _imageLandmarks(
    List<double> data,
    int start, {
    required bool mirror,
  }) {
    final raw = [
      for (var k = 0; k < PoseIndex.count; k++)
        (
          x: data[start + k * 4],
          y: data[start + k * 4 + 1],
          z: data[start + k * 4 + 2],
          visibility: data[start + k * 4 + 3],
        ),
    ];
    // Some MediaPipe JS builds report visibility 0 for every landmark. Then
    // fall back to "inside the image" so the pose isn't thrown away.
    final noVisibility = raw.every((l) => l.visibility == 0);
    return [
      for (final l in raw)
        PoseLandmark(
          mirror ? 1 - l.x : l.x,
          l.y,
          z: l.z,
          visibility: noVisibility
              ? (_inImage(l.x, l.y) ? 1 : 0)
              : l.visibility,
        ),
    ];
  }

  static List<PoseLandmark> _worldLandmarks(List<double> data, int start) => [
    for (var k = 0; k < PoseIndex.count; k++)
      PoseLandmark(
        data[start + k * 3],
        data[start + k * 3 + 1],
        z: data[start + k * 3 + 2],
      ),
  ];

  static bool _inImage(double x, double y) =>
      x >= 0 && x <= 1 && y >= 0 && y <= 1;

  /// User-facing text for a bridge error code.
  static String errorMessage(String code) => switch (code) {
    'denied' =>
      'Camera permission is off. Allow camera access in the browser '
          '(the camera icon in the address bar).',
    'notfound' => 'No camera found. Plug in a webcam or use a video file.',
    'busy' => 'The camera is in use by another app. Close it and try again.',
    'model' =>
      "Couldn't load the pose model. Check your internet connection and "
          'try again.',
    'file' => "This video can't be played. Try an MP4 (H.264) file.",
    'unavailable' => "The pose engine didn't load. Reload the page.",
    // Details of unexpected errors go to the browser console, not the UI.
    _ => "Couldn't start pose detection. Reload the page and try again.",
  };
}

/// Frame times for pose data (plan §0.5: speed needs real video time).
///
/// A video file uses its own media time, so skipped frames don't distort
/// speeds. Looping restarts media time at 0, so each loop is moved after the
/// previous one to keep time moving forward. The camera uses the clock.
class VideoClock {
  VideoClock({this.loopGap = const Duration(milliseconds: 33)});

  /// Gap inserted where a loop restarts.
  final Duration loopGap;

  Duration? _lastMedia;
  Duration _offset = Duration.zero;

  /// The timestamp for a frame. [mediaTime] is the video's own position,
  /// or null for a camera, which uses [clock] as is.
  Duration timestampFor({required Duration clock, Duration? mediaTime}) {
    if (mediaTime == null) return clock;
    final last = _lastMedia;
    if (last != null && mediaTime < last) _offset += last + loopGap;
    _lastMedia = mediaTime;
    return mediaTime + _offset;
  }

  void reset() {
    _lastMedia = null;
    _offset = Duration.zero;
  }
}
