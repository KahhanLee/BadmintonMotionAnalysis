import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/data/fixtures/fixture_pose.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/services/pose/landmark_mapping.dart';

/// [fixtureSmashPose] with landmark [index] replaced.
PoseFrame _with(Map<int, PoseLandmark> changes) {
  final base = fixtureSmashPose();
  return PoseFrame(
    timestamp: base.timestamp,
    landmarks: [
      for (var i = 0; i < PoseIndex.count; i++) changes[i] ?? base[i],
    ],
  );
}

void main() {
  group('FpsMeter', () {
    test('is 0 with fewer than two frames', () {
      final meter = FpsMeter()..add(Duration.zero);
      expect(meter.fps, 0);
    });

    test('measures 30 FPS from 33.3 ms frame gaps', () {
      final meter = FpsMeter();
      for (var i = 0; i <= 30; i++) {
        meter.add(Duration(microseconds: (i * 1000000 / 30).round()));
      }
      expect(meter.fps, closeTo(30, 0.1));
    });

    test('only averages frames inside the window', () {
      final meter = FpsMeter(window: const Duration(seconds: 1));
      // 10 FPS for 2 s, then 30 FPS for 1 s.
      for (var i = 0; i < 20; i++) {
        meter.add(Duration(milliseconds: i * 100));
      }
      for (var i = 1; i <= 30; i++) {
        meter.add(Duration(milliseconds: 1900 + (i * 1000 / 30).round()));
      }
      expect(meter.fps, closeTo(30, 1.5));
    });
  });

  group('FramingCheck', () {
    test('the mock-up smash pose is optimally framed', () {
      expect(FramingCheck.evaluate(fixtureSmashPose()), FramingStatus.optimal);
    });

    test('no frame means no player', () {
      expect(FramingCheck.evaluate(null), FramingStatus.noPerson);
    });

    test('hidden ankles mean the body is cut off', () {
      final frame = _with({
        PoseIndex.leftAnkle: PoseLandmark.missing,
        PoseIndex.rightAnkle: PoseLandmark.missing,
      });
      expect(FramingCheck.evaluate(frame), FramingStatus.partial);
    });

    test('a tiny body is too far away', () {
      // Shrink the whole pose to a fifth around the centre.
      final full = fixtureSmashPose();
      final frame = PoseFrame(
        timestamp: Duration.zero,
        landmarks: [
          for (final l in full.landmarks)
            PoseLandmark(
              0.5 + (l.x - 0.5) * 0.2,
              0.5 + (l.y - 0.5) * 0.2,
              visibility: l.visibility,
            ),
        ],
      );
      expect(FramingCheck.evaluate(frame), FramingStatus.tooFar);
    });

    test('from behind, ears count as the head when the nose is hidden', () {
      final full = fixtureSmashPose();
      final frame = _with({
        PoseIndex.nose: PoseLandmark.missing,
        PoseIndex.leftEar: PoseLandmark(
          full[PoseIndex.nose].x - 0.02,
          full[PoseIndex.nose].y,
        ),
      });
      expect(FramingCheck.evaluate(frame), FramingStatus.optimal);
    });

    test('joints outside the picture mean the body is cut off', () {
      final frame = _with({PoseIndex.leftAnkle: const PoseLandmark(0.4, 1.15)});
      expect(FramingCheck.evaluate(frame), FramingStatus.partial);
    });

    test('recorded videos get neutral wording', () {
      expect(FramingStatus.tooFar.videoLabel, 'Player small in frame');
      expect(FramingStatus.partial.videoLabel, 'Player cut off');
    });

    test('a body filling over 90% of the height is too close', () {
      final frame = _with({
        PoseIndex.nose: const PoseLandmark(0.5, 0.02),
        PoseIndex.leftAnkle: const PoseLandmark(0.4, 0.98),
        PoseIndex.rightAnkle: const PoseLandmark(0.6, 0.98),
      });
      expect(FramingCheck.evaluate(frame), FramingStatus.tooClose);
    });
  });

  test('racket wrist follows handedness', () {
    expect(PoseIndex.racketWrist(rightHanded: true), PoseIndex.rightWrist);
    expect(PoseIndex.racketWrist(rightHanded: false), PoseIndex.leftWrist);
  });

  group('imageRotationDegrees (Android)', () {
    int rotation(int sensor, DeviceOrientation device, {bool front = false}) =>
        imageRotationDegrees(
          sensorOrientation: sensor,
          deviceOrientation: device,
          isFrontCamera: front,
          isAndroid: true,
        );

    test('back camera, portrait: sensor angle', () {
      expect(rotation(90, DeviceOrientation.portraitUp), 90);
    });

    test('back camera, landscape left: sensor minus device', () {
      expect(rotation(90, DeviceOrientation.landscapeLeft), 0);
    });

    test('front camera adds the device angle', () {
      expect(rotation(270, DeviceOrientation.landscapeLeft, front: true), 0);
      expect(rotation(270, DeviceOrientation.portraitUp, front: true), 270);
    });

    test('iOS uses the sensor angle as is', () {
      expect(
        imageRotationDegrees(
          sensorOrientation: 90,
          deviceOrientation: DeviceOrientation.landscapeLeft,
          isFrontCamera: false,
          isAndroid: false,
        ),
        90,
      );
    });
  });

  group('normalizeLandmark', () {
    test('no rotation divides by the raw size', () {
      final p = normalizeLandmark(
        x: 320,
        y: 120,
        rawWidth: 640,
        rawHeight: 480,
        rotationDegrees: 0,
        mirror: false,
      );
      expect(p.x, 0.5);
      expect(p.y, 0.25);
    });

    test('90° rotation swaps width and height', () {
      // A 640×480 sensor image shown upright is 480 wide, 640 tall.
      final p = normalizeLandmark(
        x: 240,
        y: 160,
        rawWidth: 640,
        rawHeight: 480,
        rotationDegrees: 90,
        mirror: false,
      );
      expect(p.x, 0.5);
      expect(p.y, 0.25);
    });

    test('depth is scaled by the upright width and never mirrored', () {
      final p = normalizeLandmark(
        x: 120,
        y: 0,
        z: -240,
        rawWidth: 640,
        rawHeight: 480,
        rotationDegrees: 90,
        mirror: true,
      );
      expect(p.z, -0.5);
    });

    test('front camera mirrors x', () {
      final p = normalizeLandmark(
        x: 120,
        y: 0,
        rawWidth: 480,
        rawHeight: 640,
        rotationDegrees: 0,
        mirror: true,
      );
      expect(p.x, 0.75);
    });

    test('clamps points outside the image', () {
      final p = normalizeLandmark(
        x: -10,
        y: 9999,
        rawWidth: 100,
        rawHeight: 100,
        rotationDegrees: 0,
        mirror: false,
      );
      expect(p.x, 0);
      expect(p.y, 1);
    });
  });
}
