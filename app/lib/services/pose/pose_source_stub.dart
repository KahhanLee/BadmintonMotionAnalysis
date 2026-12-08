import 'package:flutter/widgets.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

/// Used on web until S2 adds the MediaPipe JS implementation.
LivePoseSource createPlatformPoseSource() => const UnsupportedPoseSource();

class UnsupportedPoseSource implements LivePoseSource {
  const UnsupportedPoseSource();

  @override
  bool get isSupported => false;

  @override
  Stream<PoseFrame> get frames => const Stream.empty();

  @override
  Future<void> start({bool useFrontCamera = false}) async =>
      throw const PoseSourceException(
        'Live pose on this platform arrives in phase S2.',
      );

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  Widget buildPreview() => const SizedBox.expand();
}
