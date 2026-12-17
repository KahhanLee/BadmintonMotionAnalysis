import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart'
    as mlkit;
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/services/pose/landmark_mapping.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';
import 'package:shuttlesense/services/pose/pose_source_stub.dart';

/// Android/iOS get ML Kit; desktop VMs (and `flutter test`) get the stub.
LivePoseSource createPlatformPoseSource() =>
    (Platform.isAndroid || Platform.isIOS)
    ? MlKitPoseSource()
    : const UnsupportedPoseSource();

/// Live poses from the camera via Google ML Kit Pose Detection (stream
/// mode, 33 BlazePose landmarks). Untested on a device until a phone is
/// available (plan §0.3); the coordinate maths is unit-tested.
class MlKitPoseSource implements LivePoseSource {
  MlKitPoseSource()
    : _detector = mlkit.PoseDetector(
        options: mlkit.PoseDetectorOptions(
          mode: mlkit.PoseDetectionMode.stream,
          model: mlkit.PoseDetectionModel.base,
        ),
      );

  final mlkit.PoseDetector _detector;
  final _frames = StreamController<PoseFrame>.broadcast();
  final _clock = Stopwatch();
  CameraController? _controller;
  CameraDescription? _camera;
  bool _busy = false;

  @override
  bool get isSupported => true;

  @override
  bool get supportsVideoFile => false;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  /// The preview is upright (portrait), so it's the sensor ratio flipped.
  @override
  double? get previewAspectRatio {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return null;
    return 1 / controller.value.aspectRatio;
  }

  @override
  bool get canChoosePlayer => false;

  @override
  void choosePlayer(double x, double y) {}

  @override
  FollowState get followState => FollowState.following;

  @override
  void setPaused(bool paused) {}

  @override
  Future<PickedVideo?> pickVideoFile() async => null;

  @override
  void releaseVideoFile(PickedVideo video) {}

  @override
  Future<void> start(PoseInput input) async {
    final useFrontCamera = switch (input) {
      CameraInput(:final front) => front,
      VideoFileInput() => throw const PoseSourceException(
        'Video files are analysed through Upload on this device.',
      ),
    };
    await stop();
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const PoseSourceException('No camera found on this device.');
      }
      final wanted = useFrontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      // Track the controller before initialize() so a failure (permission
      // denied, camera busy) still releases it in stop() (review M1).
      _controller = controller;
      _camera = camera;
      await controller.initialize();
      _clock
        ..reset()
        ..start();
      await controller.startImageStream(_onImage);
    } on CameraException catch (e) {
      await stop();
      throw PoseSourceException(_cameraMessage(e));
    }
  }

  Future<void> _onImage(CameraImage image) async {
    // Drop frames while ML Kit is busy instead of queueing them (keeps
    // latency low, plan KPI < 100 ms).
    if (_busy || _frames.isClosed) return;
    final controller = _controller;
    final camera = _camera;
    if (controller == null || camera == null) return;
    _busy = true;
    try {
      final rotation = imageRotationDegrees(
        sensorOrientation: camera.sensorOrientation,
        deviceOrientation: controller.value.deviceOrientation,
        isFrontCamera: camera.lensDirection == CameraLensDirection.front,
        isAndroid: Platform.isAndroid,
      );
      final input = _toInputImage(image, rotation);
      if (input == null) return;
      final poses = await _detector.processImage(input);
      if (_frames.isClosed) return;
      // No person: emit an empty frame so the UI drops the skeleton and
      // the framing badge instead of freezing the last pose (review M3).
      _frames.add(
        poses.isEmpty
            ? PoseFrame.empty(_clock.elapsed)
            : _toPoseFrame(
                poses.first,
                image,
                rotation,
                mirror: camera.lensDirection == CameraLensDirection.front,
              ),
      );
    } on Exception catch (e) {
      debugPrint('Pose detection failed: $e');
    } finally {
      _busy = false;
    }
  }

  mlkit.InputImage? _toInputImage(CameraImage image, int rotationDegrees) {
    final rotation = mlkit.InputImageRotationValue.fromRawValue(
      rotationDegrees,
    );
    final format = mlkit.InputImageFormatValue.fromRawValue(image.format.raw);
    // ML Kit's Flutter plugin accepts one plane: NV21 (Android) or
    // BGRA8888 (iOS), which is what the controller is configured for.
    final validFormat =
        format == mlkit.InputImageFormat.nv21 ||
        format == mlkit.InputImageFormat.bgra8888;
    if (rotation == null || format == null || !validFormat) return null;
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;
    return mlkit.InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: mlkit.InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  PoseFrame _toPoseFrame(
    mlkit.Pose pose,
    CameraImage image,
    int rotation, {
    required bool mirror,
  }) {
    final landmarks = List<PoseLandmark>.filled(
      PoseIndex.count,
      PoseLandmark.missing,
    );
    pose.landmarks.forEach((type, lm) {
      // ML Kit's enum follows the BlazePose order, so index == landmark id.
      final index = type.index;
      if (index >= PoseIndex.count) return;
      final p = normalizeLandmark(
        x: lm.x,
        y: lm.y,
        z: lm.z,
        rawWidth: image.width.toDouble(),
        rawHeight: image.height.toDouble(),
        rotationDegrees: rotation,
        mirror: mirror,
      );
      landmarks[index] = PoseLandmark(
        p.x,
        p.y,
        z: p.z,
        visibility: lm.likelihood,
      );
    });
    return PoseFrame(timestamp: _clock.elapsed, landmarks: landmarks);
  }

  static String _cameraMessage(CameraException e) => switch (e.code) {
    'CameraAccessDenied' ||
    'CameraAccessDeniedWithoutPrompt' ||
    'CameraAccessRestricted' =>
      'Camera permission is off. Allow camera access in system settings.',
    _ => "Couldn't open the camera (${e.code}).",
  };

  /// Never throws: a failing stop must not block a later start or dispose
  /// (review M2).
  @override
  Future<void> stop() async {
    final controller = _controller;
    _controller = null;
    _camera = null;
    _clock.stop();
    if (controller == null) return;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } on CameraException catch (e) {
      debugPrint('stopImageStream failed: ${e.code}');
    }
    try {
      await controller.dispose();
    } on CameraException catch (e) {
      debugPrint('Camera dispose failed: ${e.code}');
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _frames.close();
    // Let an in-flight processImage finish before closing the detector.
    for (var i = 0; _busy && i < 50; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await _detector.close();
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.expand();
    }
    return CameraPreview(controller);
  }
}
