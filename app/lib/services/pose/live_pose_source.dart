import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/pose_source_stub.dart'
    if (dart.library.io) 'package:shuttlesense/services/pose/mlkit_pose_source.dart'
    as platform;

/// A live camera that emits poses (plan §0.3 `PoseDetector` interface).
///
/// - Android/iOS: camera + ML Kit ([platform] = mlkit_pose_source.dart).
/// - Web: not available until S2 adds MediaPipe JS (pose_source_stub.dart).
///
/// ML Kit imports `dart:io`, which can't compile for web, so it is only ever
/// reached through this conditional import (CLAUDE.md platform rule).
abstract interface class LivePoseSource {
  /// False where no live implementation exists yet; the UI then shows the
  /// demo pose instead.
  bool get isSupported;

  Stream<PoseFrame> get frames;

  /// Opens the camera and starts detecting. Throws [PoseSourceException]
  /// with a user-facing message (e.g. camera permission denied).
  Future<void> start({bool useFrontCamera = false});

  Future<void> stop();

  Future<void> dispose();

  /// The camera preview, or an empty box before [start] finishes.
  Widget buildPreview();
}

class PoseSourceException implements Exception {
  const PoseSourceException(this.message);

  final String message;

  @override
  String toString() => 'PoseSourceException: $message';
}

/// The platform's pose source. Tests override this with a fake.
final livePoseSourceProvider = Provider.autoDispose<LivePoseSource>((ref) {
  final source = platform.createPlatformPoseSource();
  ref.onDispose(source.dispose);
  return source;
});
