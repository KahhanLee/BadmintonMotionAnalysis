import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:shuttlesense/domain/detection_budget.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';
import 'package:shuttlesense/services/pose/mediapipe_decoding.dart';

/// Web: MediaPipe JS through `window.shuttlePose` (web/pose_bridge.js).
LivePoseSource createPlatformPoseSource() => WebPoseSource();

@JS('shuttlePose')
external _PoseBridge? get _bridge;

/// `window.shuttlePose`. Async calls resolve to null or an error code and
/// never reject (see the contract at the top of pose_bridge.js).
extension type _PoseBridge._(JSObject _) implements JSObject {
  external JSObject createVideo();
  external JSPromise<JSString?> startCamera(JSObject video, bool mirror);
  external JSPromise<_PickedFile?> pickVideoFile();
  external JSPromise<JSString?> startFile(JSObject video, String url);
  external void startLoop(JSObject video, JSFunction onResult);
  external void setNumPoses(JSObject video, int count);
  external void stop(JSObject video);
  external void revoke(String url);
  external double aspectRatio(JSObject video);
}

extension type _PickedFile._(JSObject _) implements JSObject {
  external String get url;
  external String get name;
}

/// Live poses in Chrome from the webcam or a local video file. Detection
/// runs in the browser (WebAssembly); no video is uploaded.
///
/// The JS and DOM side can't run in `flutter test` (VM); the decoding it
/// relies on is unit-tested in [MediaPipeDecoding].
class WebPoseSource implements LivePoseSource {
  /// Creates the <video> element up front, so the Live screen can keep its
  /// preview mounted the whole time. Removing a playing <video> from the
  /// page makes the browser abort play() (found in S2 QA).
  WebPoseSource() {
    final bridge = _bridge;
    if (bridge != null) _videoFor(bridge);
  }

  static int _nextViewId = 0;

  final String _viewType = 'shuttlesense-pose-video-${_nextViewId++}';
  final _frames = StreamController<PoseFrame>.broadcast();
  JSObject? _video;

  /// Bumped on every start/stop so callbacks from an old run are ignored.
  int _run = 0;
  double? _aspectRatio;
  final _tracker = PoseTracker();
  final _clock = VideoClock();
  final _budget = DetectionBudget();
  int _requestedPoses = DetectionBudget.defaultSearchPoses;

  @override
  bool get isSupported => true;

  @override
  bool get supportsVideoFile => true;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  double? get previewAspectRatio => _aspectRatio;

  _PoseBridge _requireBridge() =>
      _bridge ??
      (throw PoseSourceException(
        MediaPipeDecoding.errorMessage('unavailable'),
      ));

  /// Creates the <video> element once and registers it as a platform view.
  JSObject _videoFor(_PoseBridge bridge) {
    final existing = _video;
    if (existing != null) return existing;
    final video = bridge.createVideo();
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => video,
    );
    return _video = video;
  }

  @override
  Future<void> start(PoseInput input) async {
    final bridge = _requireBridge();
    final video = _videoFor(bridge);
    await stop();
    final run = _run;
    final error = switch (input) {
      CameraInput(:final front) =>
        await bridge.startCamera(video, front).toDart,
      VideoFileInput(video: final file) =>
        await bridge.startFile(video, file.url).toDart,
    };
    if (error != null) {
      throw PoseSourceException(MediaPipeDecoding.errorMessage(error.toDart));
    }
    if (run != _run) {
      // stop() ran while the camera was opening.
      bridge.stop(video);
      return;
    }
    _tracker.reset();
    _clock.reset();
    _budget.reset();
    _requestedPoses = _budget.numPoses;
    _updateAspectRatio(bridge, video);
    final mirror = input is CameraInput && input.front;
    try {
      bridge.startLoop(
        video,
        ((JSFloat32Array data, double clockMs, double mediaTimeSec) {
          if (run != _run || _frames.isClosed) return;
          _onResult(bridge, video, data, clockMs, mediaTimeSec, mirror);
        }).toJS,
      );
    } on Object catch (e) {
      // A JS throw isn't a Dart Exception; map it like the other failures.
      debugPrint('Pose loop failed to start: $e');
      bridge.stop(video);
      throw PoseSourceException(MediaPipeDecoding.errorMessage('error'));
    }
  }

  void _onResult(
    _PoseBridge bridge,
    JSObject video,
    JSFloat32Array data,
    double clockMs,
    double mediaTimeSec,
    bool mirror,
  ) {
    // The webcam may deliver another size than requested, or change it.
    _updateAspectRatio(bridge, video);
    final frame = MediaPipeDecoding.decode(
      data.toDart,
      timestamp: _clock.timestampFor(
        clock: _microseconds(clockMs / 1000),
        mediaTime: mediaTimeSec < 0 ? null : _microseconds(mediaTimeSec),
      ),
      mirror: mirror,
      aspectRatio: _aspectRatio ?? 1,
      tracker: _tracker,
    );
    _frames.add(frame);
    _updateBudget(bridge, video, frame);
  }

  /// Looks for one person instead of three once the player is locked, so
  /// MediaPipe skips its person detector (S3 web FPS fix).
  void _updateBudget(_PoseBridge bridge, JSObject video, PoseFrame frame) {
    final wanted = _budget.update(
      tracked: frame.hasPerson,
      switched: _tracker.lastSelectionSwitched,
      timestamp: frame.timestamp,
    );
    if (wanted == _requestedPoses) return;
    _requestedPoses = wanted;
    bridge.setNumPoses(video, wanted);
  }

  static Duration _microseconds(double seconds) => Duration(
    microseconds: (seconds * Duration.microsecondsPerSecond).round(),
  );

  void _updateAspectRatio(_PoseBridge bridge, JSObject video) {
    final ratio = bridge.aspectRatio(video);
    if (ratio > 0) _aspectRatio = ratio;
  }

  @override
  Future<PickedVideo?> pickVideoFile() async {
    // Called synchronously from the tap, so the browser allows the dialog.
    final picked = await _requireBridge().pickVideoFile().toDart;
    if (picked == null) return null;
    return PickedVideo(url: picked.url, name: picked.name);
  }

  @override
  void releaseVideoFile(PickedVideo video) => _bridge?.revoke(video.url);

  @override
  Future<void> stop() async {
    _run++;
    _aspectRatio = null;
    final video = _video;
    if (video != null) _bridge?.stop(video);
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _frames.close();
  }

  @override
  Widget buildPreview() => _video == null
      ? const SizedBox.expand()
      : HtmlElementView(viewType: _viewType);
}
