import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/pose_source_stub.dart'
    if (dart.library.js_interop) 'package:shuttlesense/services/pose/web_pose_source.dart'
    if (dart.library.io) 'package:shuttlesense/services/pose/mlkit_pose_source.dart'
    as platform;

/// A live camera or video that emits poses (plan §0.3 `PoseDetector`).
///
/// - Web: webcam or a local video file + MediaPipe JS (web_pose_source.dart).
/// - Android/iOS: camera + ML Kit (mlkit_pose_source.dart).
/// - Elsewhere (desktop, `flutter test`): unsupported (pose_source_stub.dart).
///
/// ML Kit imports `dart:io` and the web source imports `dart:js_interop`,
/// so each is only ever reached through this conditional import (CLAUDE.md
/// platform rule).
abstract interface class LivePoseSource {
  /// False where no live implementation exists; the UI then shows the demo
  /// pose instead.
  bool get isSupported;

  /// True where [pickVideoFile] works (web).
  bool get supportsVideoFile;

  Stream<PoseFrame> get frames;

  /// Width ÷ height of the running preview, or null to fill the frame.
  /// Landmarks are normalised to this picture.
  double? get previewAspectRatio;

  /// Whether [choosePlayer] works (web). Elsewhere the model finds one
  /// person by itself.
  bool get canChoosePlayer;

  /// Follows whoever is at this point of the preview ([x] and [y] from 0 to
  /// 1) from now on.
  void choosePlayer(double x, double y);

  FollowState get followState;

  /// Pauses or continues a video file, so the user can tap a player who
  /// stands still. Does nothing for a camera.
  void setPaused(bool paused);

  /// Opens the camera or video and starts detecting. Throws
  /// [PoseSourceException] with a user-facing message (e.g. camera
  /// permission denied).
  Future<void> start(PoseInput input);

  /// Opens the system file dialog. Call it straight from a tap. Returns
  /// null if the user cancels.
  Future<PickedVideo?> pickVideoFile();

  /// Frees a picked video once it's no longer needed.
  void releaseVideoFile(PickedVideo video);

  Future<void> stop();

  Future<void> dispose();

  /// The preview, or an empty box before [start] finishes.
  Widget buildPreview();
}

/// What a [LivePoseSource] reads frames from.
sealed class PoseInput {
  const PoseInput();
}

final class CameraInput extends PoseInput {
  const CameraInput({this.front = false});

  /// Front (selfie) camera; its preview and landmarks are mirrored.
  final bool front;

  @override
  bool operator ==(Object other) =>
      other is CameraInput && other.front == front;

  @override
  int get hashCode => front.hashCode;
}

final class VideoFileInput extends PoseInput {
  const VideoFileInput(this.video);

  final PickedVideo video;

  @override
  bool operator ==(Object other) =>
      other is VideoFileInput && other.video == video;

  @override
  int get hashCode => video.hashCode;
}

/// A local video the user picked. [url] is a browser object URL; the video
/// never leaves the device.
@immutable
class PickedVideo {
  const PickedVideo({required this.url, required this.name});

  final String url;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is PickedVideo && other.url == url && other.name == name;

  @override
  int get hashCode => Object.hash(url, name);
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
