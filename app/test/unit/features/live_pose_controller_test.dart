import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/features/live/live_pose_controller.dart';

import '../../helpers/fake_pose_source.dart';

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

  test('dispose stops the camera', () async {
    controller.setActive(true);
    await _settle();
    controller.dispose();
    await _settle();
    expect(source.running, isFalse);
    // tearDown disposes again; make that a no-op target.
    controller = LivePoseController(FakePoseSource());
  });
}
