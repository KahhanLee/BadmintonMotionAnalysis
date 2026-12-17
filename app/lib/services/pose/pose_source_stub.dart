import 'package:flutter/widgets.dart';
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// Used where no pose implementation exists (desktop, `flutter test`).
LivePoseSource createPlatformPoseSource() => const UnsupportedPoseSource();

class UnsupportedPoseSource implements LivePoseSource {
  const UnsupportedPoseSource();

  @override
  bool get isSupported => false;

  @override
  bool get supportsVideoFile => false;

  @override
  Stream<PoseFrame> get frames => const Stream.empty();

  @override
  double? get previewAspectRatio => null;

  @override
  Future<void> start(PoseInput input) async => throw const PoseSourceException(
    'Live pose is not available on this platform.',
  );

  @override
  bool get canChoosePlayer => false;

  @override
  void choosePlayer(double x, double y) {}

  @override
  FollowState get followState => FollowState.searching;

  @override
  void setPaused(bool paused) {}

  @override
  Future<PickedVideo?> pickVideoFile() async => null;

  @override
  void releaseVideoFile(PickedVideo video) {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  Widget buildPreview() => const SizedBox.expand();
}
