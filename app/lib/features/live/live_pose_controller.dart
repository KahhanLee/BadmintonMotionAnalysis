import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/domain/swing_tracker.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// Owns the camera/video lifecycle for the Live screen.
///
/// The source runs only while [setActive] is true (Live tab visible, app in
/// the foreground, not covered by another route). Start/stop requests are
/// queued and each step re-reads the latest wanted state, so rapid toggles,
/// flips or input changes never run two starts at once and always settle
/// correctly.
class LivePoseController extends ChangeNotifier {
  LivePoseController(
    this._source, {
    PoseInput initialInput = const CameraInput(),
    this.staleAfter = const Duration(milliseconds: 500),
  }) : _input = initialInput,
       _cameraFront = initialInput is CameraInput && initialInput.front {
    _sub = _source.frames.listen(_onFrame);
  }

  final LivePoseSource _source;

  /// How long the last pose stays on screen without a new frame.
  final Duration staleAfter;

  final FpsMeter _fps = FpsMeter();
  late final StreamSubscription<PoseFrame> _sub;
  Future<void> _queue = Future.value();
  Timer? _staleTimer;
  bool _wantRunning = false;
  bool _running = false;
  bool _starting = false;
  PoseInput? _runningInput;
  bool _disposed = false;

  PoseInput _input;

  /// Camera side to return to when leaving video-file mode.
  bool _cameraFront;

  /// Picked videos replaced by a newer one, freed once they've stopped.
  final List<PickedVideo> _retired = [];

  PoseFrame? _frame;
  String? _error;

  bool _rightHanded = true;
  double? _heightCm;
  late SwingTracker _swing = _newSwingTracker();

  bool get isSupported => _source.isSupported;
  bool get supportsVideoFile => _source.supportsVideoFile;
  bool get isRunning => _running;

  /// True while the camera or video (and the pose model) is opening.
  bool get isStarting => _starting;

  PoseInput get input => _input;
  bool get isVideoFile => _input is VideoFileInput;

  /// The picked video, or null in camera mode.
  PickedVideo? get videoFile => switch (_input) {
    VideoFileInput(:final video) => video,
    CameraInput() => null,
  };

  bool get useFrontCamera => switch (_input) {
    CameraInput(:final front) => front,
    VideoFileInput() => false,
  };

  /// The latest pose, or null when no player is in view.
  PoseFrame? get frame => _frame;

  /// A user-facing error, e.g. camera permission denied.
  String? get error => _error;

  double get fps => _fps.fps;

  /// Estimated swing speed and swings since the source started (S3).
  SwingState get swing => _swing.state;

  /// Sets the player details swing speed depends on. A change starts the
  /// swing stats over, since the scale or the racket hand changed.
  void configureSwing({required bool rightHanded, required double? heightCm}) {
    if (rightHanded == _rightHanded && heightCm == _heightCm) return;
    _rightHanded = rightHanded;
    _heightCm = heightCm;
    _swing = _newSwingTracker();
    _notify();
  }

  SwingTracker _newSwingTracker() =>
      SwingTracker(rightHanded: _rightHanded, heightCm: _heightCm);

  /// Shown when a source fails in an unexpected way.
  static const unexpectedError =
      "Couldn't start pose detection. Try again or reload the page.";

  /// Whether the source should be running now.
  void setActive(bool active) {
    if (active == _wantRunning) return;
    _wantRunning = active;
    unawaited(_schedule());
  }

  /// Tries to start again after an error (e.g. once camera permission is
  /// allowed).
  Future<void> retry() {
    if (_disposed || _running) return _queue;
    return _schedule();
  }

  /// Switches between front and back camera (restarts if running). Does
  /// nothing in video-file mode.
  Future<void> flip() {
    if (_disposed || _input is! CameraInput) return _queue;
    _cameraFront = !_cameraFront;
    return _setInput(CameraInput(front: _cameraFront));
  }

  /// Back to the camera from video-file mode.
  Future<void> useCamera() {
    if (_disposed || _input is CameraInput) return _queue;
    _retireCurrentVideo();
    return _setInput(CameraInput(front: _cameraFront));
  }

  /// Opens the file dialog (call straight from a tap) and plays the picked
  /// video. Returns false if the user cancelled.
  Future<bool> chooseVideoFile() async {
    final PickedVideo? picked;
    try {
      picked = await _source.pickVideoFile();
    } on PoseSourceException catch (e) {
      _error = e.message;
      _notify();
      return false;
    }
    if (picked == null || _disposed) {
      if (picked != null) _source.releaseVideoFile(picked);
      return false;
    }
    _retireCurrentVideo();
    await _setInput(VideoFileInput(picked));
    return true;
  }

  void _retireCurrentVideo() {
    if (videoFile case final video?) _retired.add(video);
  }

  Future<void> _setInput(PoseInput input) {
    _input = input;
    _notify();
    return _schedule();
  }

  Future<void> _schedule() => _queue = _queue.then((_) => _applySafely());

  /// Never lets an error escape: one failed step must not break the queue,
  /// or every later start, stop and dispose would be skipped (S2 review).
  Future<void> _applySafely() async {
    try {
      await _apply();
    } on Object catch (e, stack) {
      // Sources can throw non-PoseSourceException types (JS errors on web,
      // platform exceptions on Android).
      debugPrint('Pose source step failed: $e');
      debugPrintStack(stackTrace: stack);
      _starting = false;
      _running = false;
      _runningInput = null;
      _error = unexpectedError;
      _notify();
    }
  }

  Future<void> _apply() async {
    if (_disposed) return;
    final want = _wantRunning && isSupported;
    final needsRestart = _running && _runningInput != _input;
    if (_running && (!want || needsRestart)) {
      await _safeStop();
      _running = false;
      _runningInput = null;
      _clearFrame();
      _notify();
    }
    // Nothing plays a retired video any more.
    _releaseRetired();
    if (want && !_running && !_disposed) {
      final input = _input;
      _starting = true;
      _error = null;
      _notify();
      try {
        await _source.start(input);
        _running = true;
        _runningInput = input;
        // A new camera run or video starts the swing stats over.
        _swing = _newSwingTracker();
      } on PoseSourceException catch (e) {
        _error = e.message;
      } finally {
        _starting = false;
      }
      _notify();
    }
  }

  void _releaseRetired() {
    for (final video in _retired) {
      _source.releaseVideoFile(video);
    }
    _retired.clear();
  }

  void _onFrame(PoseFrame frame) {
    if (_disposed || !_running) return;
    _fps.add(frame.timestamp);
    // An empty frame means "no person"; drop the skeleton instead of
    // freezing the last one.
    _frame = frame.hasPerson ? frame : null;
    _swing.update(_frame, aspectRatio: _source.previewAspectRatio ?? 1);
    _staleTimer?.cancel();
    _staleTimer = Timer(staleAfter, () {
      _frame = null;
      _fps.reset();
      _swing.interrupt();
      _notify();
    });
    _notify();
  }

  void _clearFrame() {
    _staleTimer?.cancel();
    _frame = null;
    _fps.reset();
    _swing.interrupt();
  }

  Future<void> _safeStop() async {
    try {
      await _source.stop();
    } on Exception catch (e) {
      debugPrint('Stopping the pose source failed: $e');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _staleTimer?.cancel();
    _retireCurrentVideo();
    unawaited(_sub.cancel());
    unawaited(
      _queue.then((_) async {
        await _safeStop();
        _releaseRetired();
      }),
    );
    super.dispose();
  }
}
