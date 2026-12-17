import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shuttlesense/data/fixtures/fixture_pose.dart';
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// A pose source that behaves like a working camera (and, optionally, the
/// web video-file mode), for tests of the non-demo Live path. Records every
/// start/stop, how many starts ran at the same time, and released videos.
class FakePoseSource implements LivePoseSource {
  FakePoseSource({
    this.startDelay = Duration.zero,
    this.failWith,
    this.supportsVideoFile = false,
    this.aspectRatio,
  });

  final Duration startDelay;

  /// When set, [start] throws this message as a [PoseSourceException].
  String? failWith;

  /// When set, [start] throws this object as is (like a JS error or a
  /// platform exception, which aren't [PoseSourceException]s).
  Object? throwOnStart;

  /// When set, [pickVideoFile] throws this.
  PoseSourceException? pickError;

  @override
  final bool supportsVideoFile;

  /// Reported as [previewAspectRatio] while running.
  final double? aspectRatio;

  /// What the next [pickVideoFile] returns (null = user cancelled).
  PickedVideo? nextPick;

  final _frames = StreamController<PoseFrame>.broadcast();
  int starts = 0;
  int stops = 0;
  int picks = 0;
  int maxConcurrentStarts = 0;
  int _inFlight = 0;
  bool running = false;
  PoseInput? lastInput;
  final List<PickedVideo> released = [];
  bool disposed = false;

  bool? get lastFront => switch (lastInput) {
    CameraInput(:final front) => front,
    _ => null,
  };

  /// Points passed to [choosePlayer].
  final List<(double, double)> chosen = [];

  @override
  bool get canChoosePlayer => true;

  @override
  void choosePlayer(double x, double y) => chosen.add((x, y));

  bool paused = false;

  @override
  void setPaused(bool paused) => this.paused = paused;

  @override
  FollowState followState = FollowState.following;

  @override
  bool get isSupported => true;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  double? get previewAspectRatio => running ? aspectRatio : null;

  @override
  Future<void> start(PoseInput input) async {
    _inFlight++;
    if (_inFlight > maxConcurrentStarts) maxConcurrentStarts = _inFlight;
    try {
      await Future<void>.delayed(startDelay);
      starts++;
      final failure = failWith;
      if (failure != null) throw PoseSourceException(failure);
      final raw = throwOnStart;
      if (raw != null) throw raw;
      running = true;
      lastInput = input;
    } finally {
      _inFlight--;
    }
  }

  @override
  Future<PickedVideo?> pickVideoFile() async {
    picks++;
    final error = pickError;
    if (error != null) throw error;
    return nextPick;
  }

  @override
  void releaseVideoFile(PickedVideo video) => released.add(video);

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

  /// Emits [frame] as is.
  void emitFrame(PoseFrame frame) => _frames.add(frame);

  /// Emits a frame with no visible person.
  void emitEmpty(Duration at) => _frames.add(PoseFrame.empty(at));
}
