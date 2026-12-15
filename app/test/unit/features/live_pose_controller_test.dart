import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/features/live/live_pose_controller.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

import '../../helpers/fake_pose_source.dart';
import '../../helpers/synthetic_body.dart';

/// Lets queued start/stop steps run.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late FakePoseSource source;
  late LivePoseController controller;

  setUp(() {
    source = FakePoseSource();
    controller = LivePoseController(
      source,
      staleAfter: const Duration(milliseconds: 60),
    );
  });

  tearDown(() => controller.dispose());

  test('does not open the camera until active', () async {
    await _settle();
    expect(source.starts, 0);
  });

  test('starts when active and stops when inactive', () async {
    controller.setActive(true);
    await _settle();
    expect(source.running, isTrue);
    expect(controller.isRunning, isTrue);

    controller.setActive(false);
    await _settle();
    expect(source.running, isFalse);
    expect(controller.isRunning, isFalse);
  });

  test(
    'rapid toggles never overlap starts and settle on the last value',
    () async {
      controller.dispose();
      source = FakePoseSource(startDelay: const Duration(milliseconds: 10));
      controller = LivePoseController(source);
      for (var i = 0; i < 5; i++) {
        controller
          ..setActive(true)
          ..setActive(false);
      }
      controller.setActive(true);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(source.maxConcurrentStarts, 1);
      expect(source.running, isTrue);
    },
  );

  test('shows poses, drops the skeleton for an empty frame', () async {
    controller.setActive(true);
    await _settle();

    source.emitPose(const Duration(milliseconds: 33));
    await _settle();
    expect(controller.frame, isNotNull);

    source.emitEmpty(const Duration(milliseconds: 66));
    await _settle();
    expect(controller.frame, isNull);
  });

  test('clears a pose that stops updating', () async {
    controller.setActive(true);
    await _settle();
    source.emitPose(Duration.zero);
    await _settle();
    expect(controller.frame, isNotNull);

    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(controller.frame, isNull);
    expect(controller.fps, 0);
  });

  test('ignores frames while stopped', () async {
    source.emitPose(Duration.zero);
    await _settle();
    expect(controller.frame, isNull);
  });

  test('shows the camera error when start fails', () async {
    source.failWith = 'Camera permission is off.';
    controller.setActive(true);
    await _settle();

    expect(controller.error, 'Camera permission is off.');
    expect(controller.isRunning, isFalse);
  });

  test('flip restarts the camera on the other side', () async {
    controller.setActive(true);
    await _settle();
    await controller.flip();
    await _settle();

    expect(source.lastFront, isTrue);
    expect(source.stops, 1);
    expect(source.running, isTrue);
  });

  test(
    'an unexpected error shows a message and keeps the queue working',
    () async {
      source.throwOnStart = StateError('js exploded');
      controller.setActive(true);
      await _settle();
      expect(controller.error, LivePoseController.unexpectedError);
      expect(controller.isRunning, isFalse);
      expect(controller.isStarting, isFalse);

      source.throwOnStart = null;
      await controller.retry();
      await _settle();
      expect(controller.isRunning, isTrue);
      expect(controller.error, isNull);

      controller.setActive(false);
      await _settle();
      expect(source.running, isFalse, reason: 'later steps still run');
    },
  );

  test('retry starts again after a permission error', () async {
    source.failWith = 'Camera permission is off.';
    controller.setActive(true);
    await _settle();
    expect(controller.isRunning, isFalse);

    source.failWith = null;
    await controller.retry();
    await _settle();
    expect(controller.isRunning, isTrue);
  });

  test('starts with the given input', () async {
    controller.dispose();
    controller = LivePoseController(
      source,
      initialInput: const CameraInput(front: true),
    );
    controller.setActive(true);
    await _settle();

    expect(source.lastFront, isTrue);
    expect(controller.useFrontCamera, isTrue);
  });

  test('shows starting progress until the source is open', () async {
    controller.dispose();
    source = FakePoseSource(startDelay: const Duration(milliseconds: 30));
    controller = LivePoseController(source)..setActive(true);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(controller.isStarting, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(controller.isStarting, isFalse);
    expect(controller.isRunning, isTrue);
  });

  group('video file', () {
    const clipA = PickedVideo(url: 'blob:a', name: 'match_a.mp4');
    const clipB = PickedVideo(url: 'blob:b', name: 'match_b.mp4');

    setUp(() {
      source = FakePoseSource(supportsVideoFile: true);
      controller = LivePoseController(source)..setActive(true);
    });

    test('plays the picked video in place of the camera', () async {
      await _settle();
      source.nextPick = clipA;

      expect(await controller.chooseVideoFile(), isTrue);
      await _settle();

      expect(source.lastInput, const VideoFileInput(clipA));
      expect(controller.isVideoFile, isTrue);
      expect(controller.videoFile, clipA);
      expect(source.running, isTrue);
    });

    test('a cancelled pick keeps the camera running', () async {
      await _settle();
      source.nextPick = null;

      expect(await controller.chooseVideoFile(), isFalse);
      await _settle();

      expect(controller.isVideoFile, isFalse);
      expect(source.lastInput, isA<CameraInput>());
      expect(source.stops, 0);
    });

    test('restarts the same video after the tab comes back', () async {
      source.nextPick = clipA;
      await controller.chooseVideoFile();
      await _settle();

      controller.setActive(false);
      await _settle();
      controller.setActive(true);
      await _settle();

      expect(source.lastInput, const VideoFileInput(clipA));
      expect(source.picks, 1, reason: 'no second file dialog');
    });

    test('frees a replaced video only after it has stopped', () async {
      source.nextPick = clipA;
      await controller.chooseVideoFile();
      await _settle();
      expect(source.released, isEmpty);

      source.nextPick = clipB;
      await controller.chooseVideoFile();
      await _settle();
      expect(source.released, [clipA]);
      expect(source.lastInput, const VideoFileInput(clipB));

      await controller.useCamera();
      await _settle();
      expect(source.released, [clipA, clipB]);
      expect(source.lastInput, isA<CameraInput>());
    });

    test('flip does nothing in video mode', () async {
      source.nextPick = clipA;
      await controller.chooseVideoFile();
      await _settle();
      final stopsBefore = source.stops;

      await controller.flip();
      await _settle();

      expect(source.stops, stopsBefore);
      expect(source.lastInput, const VideoFileInput(clipA));
    });

    test('a failing file dialog shows the error', () async {
      await _settle();
      source.pickError = const PoseSourceException('Engine missing.');

      expect(await controller.chooseVideoFile(), isFalse);
      expect(controller.error, 'Engine missing.');
      expect(controller.isVideoFile, isFalse);
    });

    test('dispose frees the playing video', () async {
      source.nextPick = clipA;
      await controller.chooseVideoFile();
      await _settle();

      controller.dispose();
      await _settle();
      expect(source.released, [clipA]);
      controller = LivePoseController(FakePoseSource());
    });
  });

  test('dispose stops the camera', () async {
    controller.setActive(true);
    await _settle();
    controller.dispose();
    await _settle();
    expect(source.running, isFalse);
    // tearDown disposes again; make that a no-op target.
    controller = LivePoseController(FakePoseSource());
  });

  group('swing speed', () {
    /// A wrist path whose speed peaks at 12 m/s around [peakFrame].
    void emitSwing(int from, int to, {int peakFrame = 20}) {
      for (var i = from; i < to; i++) {
        final t = (i - peakFrame) / 30;
        // Integral of a 12 m/s Gaussian speed bump (sigma 50 ms), so the
        // position ramps from 0 to about 1.5 m.
        final x = 0.75 * (1 + _tanhApprox(t / 0.05));
        source.emitFrame(
          syntheticBody(at: frameTime(i), rightWrist: (x: x, y: 0, z: 0)),
        );
      }
    }

    test('needs the player height before measuring', () async {
      controller.setActive(true);
      await _settle();
      emitSwing(0, 40);
      await _settle();
      expect(controller.swing.needsHeight, isTrue);
      expect(controller.swing.swingCount, 0);
    });

    test('measures a swing once the height is known', () async {
      controller
        ..configureSwing(rightHanded: true, heightCm: 170)
        ..setActive(true);
      await _settle();
      emitSwing(0, 40);
      await _settle();
      expect(controller.swing.swingCount, 1);
      expect(controller.swing.maxKmh, inInclusiveRange(15, 90));
    });

    test('a new input starts the swing stats over', () async {
      controller
        ..configureSwing(rightHanded: true, heightCm: 170)
        ..setActive(true);
      await _settle();
      emitSwing(0, 40);
      await _settle();
      await controller.flip();
      await _settle();
      expect(controller.swing.swingCount, 0);
      expect(controller.swing.maxKmh, isNull);
    });

    test('changing the racket hand starts the stats over', () async {
      controller
        ..configureSwing(rightHanded: true, heightCm: 170)
        ..setActive(true);
      await _settle();
      emitSwing(0, 40);
      await _settle();
      controller.configureSwing(rightHanded: false, heightCm: 170);
      expect(controller.swing.swingCount, 0);
    });

    test('stale frames clear the current speed', () async {
      controller
        ..configureSwing(rightHanded: true, heightCm: 170)
        ..setActive(true);
      await _settle();
      // Stop mid-swing, just after the speed peak.
      emitSwing(0, 22);
      await _settle();
      expect(controller.swing.currentKmh, isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(controller.swing.currentKmh, isNull);
    });
  });
}

/// A smooth 0 → 1 → 2 step shape (tanh) for wrist paths.
double _tanhApprox(double x) {
  final e = math.exp(2 * x.clamp(-20, 20));
  return (e - 1) / (e + 1);
}
