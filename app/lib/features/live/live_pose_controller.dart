import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// Owns the camera lifecycle for the Live screen.
///
/// The camera runs only while [setActive] is true (Live tab visible, app in
/// the foreground, not covered by another route). Start/stop requests are
/// queued and each step re-reads the latest wanted state, so rapid toggles
/// or flips never run two starts at once and always settle correctly.
class LivePoseController extends ChangeNotifier {
  LivePoseController(
    this._source, {
    this.staleAfter = const Duration(milliseconds: 500),
  }) {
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
  bool _runningFront = false;
  bool _disposed = false;

  PoseFrame? _frame;
  String? _error;
  bool _front = false;

  bool get isSupported => _source.isSupported;
  bool get isRunning => _running;

  /// The latest pose, or null when no player is in view.
  PoseFrame? get frame => _frame;

  /// A user-facing camera error, e.g. permission denied.
  String? get error => _error;

  bool get useFrontCamera => _front;
  double get fps => _fps.fps;

  /// Whether the camera should be running now.
  void setActive(bool active) {
    if (active == _wantRunning) return;
    _wantRunning = active;
    unawaited(_schedule());
  }

  /// Switches between front and back camera (restarts if running).
  Future<void> flip() {
    _front = !_front;
    notifyListeners();
    return _schedule();
  }

  Future<void> _schedule() => _queue = _queue.then((_) => _apply());

  Future<void> _apply() async {
    if (_disposed) return;
    final want = _wantRunning && isSupported;
    final needsRestart = _running && _runningFront != _front;
    if (_running && (!want || needsRestart)) {
      await _safeStop();
      _running = false;
      _clearFrame();
      _notify();
    }
    if (want && !_running && !_disposed) {
      try {
        await _source.start(useFrontCamera: _front);
        _running = true;
        _runningFront = _front;
        _error = null;
      } on PoseSourceException catch (e) {
        _error = e.message;
      }
      _notify();
    }
  }

  void _onFrame(PoseFrame frame) {
    if (_disposed || !_running) return;
    _fps.add(frame.timestamp);
    // An empty frame means "no person"; drop the skeleton instead of
    // freezing the last one.
    _frame = frame.landmarks.any((l) => l.isVisible) ? frame : null;
    _staleTimer?.cancel();
    _staleTimer = Timer(staleAfter, () {
      _frame = null;
      _fps.reset();
      _notify();
    });
    _notify();
  }

  void _clearFrame() {
    _staleTimer?.cancel();
    _frame = null;
    _fps.reset();
  }

  Future<void> _safeStop() async {
    try {
      await _source.stop();
    } on Exception catch (e) {
      debugPrint('Stopping the camera failed: $e');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _staleTimer?.cancel();
    unawaited(_sub.cancel());
    unawaited(_queue.then((_) => _safeStop()));
    super.dispose();
  }
}
