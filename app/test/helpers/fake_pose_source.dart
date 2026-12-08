import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shuttlesense/data/fixtures/fixture_pose.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// A pose source that behaves like a working camera, for tests of the
/// non-demo Live path. Records every start/stop and how many starts ran at
/// the same time.
class FakePoseSource implements LivePoseSource {
  FakePoseSource({this.startDelay = Duration.zero, this.failWith});

  final Duration startDelay;

  /// When set, [start] throws this message as a [PoseSourceException].
  String? failWith;

  final _frames = StreamController<PoseFrame>.broadcast();
  int starts = 0;
  int stops = 0;
  int maxConcurrentStarts = 0;
  int _inFlight = 0;
  bool running = false;
  bool? lastFront;
  bool disposed = false;

  @override
  bool get isSupported => true;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start({bool useFrontCamera = false}) async {
    _inFlight++;
    if (_inFlight > maxConcurrentStarts) maxConcurrentStarts = _inFlight;
    try {
      await Future<void>.delayed(startDelay);
      starts++;
      final failure = failWith;
      if (failure != null) throw PoseSourceException(failure);
      running = true;
      lastFront = useFrontCamera;
    } finally {
      _inFlight--;
    }
  }

  @override
  Future<void> stop() async {
    if (running) stops++;
    running = false;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await stop();
    await _frames.close();
  }

  @override
  Widget buildPreview() => const SizedBox.expand();

  /// Emits the mock-up smash pose.
  void emitPose(Duration at) => _frames.add(fixtureSmashPose(timestamp: at));

  /// Emits a frame with no visible person.
  void emitEmpty(Duration at) => _frames.add(
    PoseFrame(
      timestamp: at,
      landmarks: List.filled(PoseIndex.count, PoseLandmark.missing),
    ),
  );
}
