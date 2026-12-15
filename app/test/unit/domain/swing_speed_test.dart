import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/body_scale.dart';
import 'package:shuttlesense/domain/impact_detector.dart';
import 'package:shuttlesense/domain/one_euro_filter.dart';
import 'package:shuttlesense/domain/point3.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/swing_speed.dart';
import 'package:shuttlesense/domain/swing_tracker.dart';

import '../../helpers/synthetic_body.dart';

void main() {
  group('OneEuroFilter', () {
    test('returns the first value unchanged', () {
      final filter = OneEuroFilter();
      expect(filter.filter(3.2, Duration.zero), 3.2);
    });

    test('keeps a constant input constant', () {
      final filter = OneEuroFilter();
      for (var i = 0; i < 30; i++) {
        expect(filter.filter(1.5, frameTime(i)), closeTo(1.5, 1e-12));
      }
    });

    test('reduces jitter while the value is still', () {
      final filter = OneEuroFilter();
      final random = math.Random(7);
      var rawSpread = 0.0, filteredSpread = 0.0;
      double? lastRaw, lastFiltered;
      for (var i = 0; i < 90; i++) {
        final raw = (random.nextDouble() - 0.5) * 0.01;
        final filtered = filter.filter(raw, frameTime(i));
        if (lastRaw != null && lastFiltered != null) {
          rawSpread += (raw - lastRaw).abs();
          filteredSpread += (filtered - lastFiltered).abs();
        }
        lastRaw = raw;
        lastFiltered = filtered;
      }
      expect(filteredSpread, lessThan(rawSpread / 2));
    });

    test('follows fast movement with less lag when beta is higher', () {
      double lagWith(double beta) {
        final filter = OneEuroFilter(beta: beta);
        var raw = 0.0, filtered = 0.0;
        for (var i = 0; i < 15; i++) {
          raw = i * 0.4; // 12 m/s at 30 FPS.
          filtered = filter.filter(raw, frameTime(i));
        }
        return raw - filtered;
      }

      expect(lagWith(OneEuroFilter.defaultBeta), lessThan(0.05));
      expect(lagWith(0), greaterThan(lagWith(OneEuroFilter.defaultBeta)));
    });

    test('ignores a value whose timestamp does not move forward', () {
      final filter = OneEuroFilter()..filter(1, frameTime(1));
      expect(filter.filter(5, frameTime(1)), 1);
      expect(filter.filter(5, frameTime(0)), 1);
    });

    test('starts over after reset', () {
      final filter = OneEuroFilter()
        ..filter(1, frameTime(0))
        ..reset();
      expect(filter.filter(9, frameTime(1)), 9);
    });

    test('filters each axis of a 3D point', () {
      final filter = OneEuroFilter3();
      final p = filter.filter((x: 1, y: 2, z: 3), Duration.zero);
      expect(p, (x: 1.0, y: 2.0, z: 3.0));
    });
  });

  group('BodyScale', () {
    BodyScale filled(PoseFrame Function(int i) frame, {int count = 10}) {
      final scale = BodyScale();
      for (var i = 0; i < count; i++) {
        final f = frame(i);
        scale.add(f, PosePoints.of(f));
      }
      return scale;
    }

    test('gives nothing until enough frames are seen', () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i)),
        count: BodyScale.defaultMinSamples - 1,
      );
      expect(scale.heightUnits, isNull);
      expect(scale.metresPerUnit(180), isNull);
    });

    test('measures standing height from bone lengths', () {
      final scale = filled((i) => syntheticBody(at: frameTime(i)));
      expect(scale.heightUnits, closeTo(1.7, 1e-9));
    });

    test('gives the same height in a lunge', () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i), kneeBendDegrees: 40),
      );
      expect(scale.heightUnits, closeTo(1.7, 1e-9));
    });

    test('uses the other leg when one leg is hidden', () {
      final scale = filled(
        (i) => syntheticBody(
          at: frameTime(i),
          hidden: {PoseIndex.leftKnee, PoseIndex.leftAnkle},
        ),
      );
      expect(scale.heightUnits, closeTo(1.7, 1e-9));
    });

    test('skips frames without a visible trunk', () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i), hidden: {PoseIndex.leftHip}),
      );
      expect(scale.heightUnits, isNull);
    });

    test('ignores a few bad frames thanks to the median', () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i), heightUnits: i < 3 ? 4 : 1.7),
      );
      expect(scale.heightUnits, closeTo(1.7, 1e-9));
    });

    test("converts units to metres with the player's height", () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i), heightUnits: 1.6),
      );
      expect(scale.metresPerUnit(180), closeTo(1.8 / 1.6, 1e-9));
      expect(scale.metresPerUnit(0), isNull);
    });

    test('works in image units when there are no world landmarks', () {
      final scale = filled(
        (i) => syntheticBody(at: frameTime(i), withWorld: false),
      );
      expect(scale.heightUnits, closeTo(syntheticImageBodyHeight, 1e-9));
    });
  });

  group('SwingSpeedEstimator', () {
    /// Right wrist moving along x at [unitsPerSecond].
    PoseFrame moving(
      int i, {
      double unitsPerSecond = 10,
      double fps = 30,
      Set<int> hidden = const {},
      double imageShiftX = 0,
    }) => syntheticBody(
      at: frameTime(i, fps: fps),
      rightWrist: (x: i / fps * unitsPerSecond, y: 0, z: 0),
      hidden: hidden,
      imageShiftX: imageShiftX,
    );

    double? feed(SwingSpeedEstimator estimator, PoseFrame frame) =>
        estimator.update(frame, PosePoints.of(frame), metresPerUnit: 1);

    test('gives nothing for the first frame', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      expect(feed(estimator, moving(0)), isNull);
    });

    test('measures a steady 10 m/s wrist as 36 km/h', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      double? kmh;
      for (var i = 0; i < 20; i++) {
        kmh = feed(estimator, moving(i));
      }
      expect(kmh, closeTo(36, 36 * 0.02));
    });

    test('scales landmark units to metres', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      double? kmh;
      for (var i = 0; i < 20; i++) {
        final frame = moving(i, unitsPerSecond: 5);
        kmh = estimator.update(frame, PosePoints.of(frame), metresPerUnit: 2);
      }
      expect(kmh, closeTo(36, 36 * 0.02));
    });

    test('follows the left wrist for a left-handed player', () {
      final left = SwingSpeedEstimator(rightHanded: false);
      final right = SwingSpeedEstimator(rightHanded: true);
      double? leftKmh, rightKmh;
      for (var i = 0; i < 20; i++) {
        final frame = syntheticBody(
          at: frameTime(i),
          leftWrist: (x: i / 30 * 10, y: 0, z: 0),
        );
        leftKmh = feed(left, frame);
        rightKmh = feed(right, frame);
      }
      expect(leftKmh, closeTo(36, 36 * 0.02));
      expect(rightKmh, closeTo(0, 1e-9));
    });

    test('gives nothing while the wrist is hidden, then restarts', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      feed(estimator, moving(0));
      feed(estimator, moving(1));
      expect(
        feed(estimator, moving(2, hidden: {PoseIndex.rightWrist})),
        isNull,
      );
      expect(feed(estimator, moving(3)), isNull);
      expect(feed(estimator, moving(4)), isNotNull);
    });

    test('restarts after a gap between frames', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      feed(estimator, moving(0));
      expect(feed(estimator, moving(1)), isNotNull);
      expect(feed(estimator, moving(20)), isNull);
    });

    test('restarts when the detector jumps to another person', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      feed(estimator, moving(0));
      expect(feed(estimator, moving(1)), isNotNull);
      expect(feed(estimator, moving(2, imageShiftX: 0.4)), isNull);
    });

    test('drops an impossible speed from a detection glitch', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      feed(estimator, moving(0));
      final glitch = syntheticBody(
        at: frameTime(1),
        rightWrist: (x: 5, y: 0, z: 0),
      );
      expect(feed(estimator, glitch), isNull);
    });

    test('measures depth movement too (3D, not 2D)', () {
      final estimator = SwingSpeedEstimator(rightHanded: true);
      double? kmh;
      for (var i = 0; i < 20; i++) {
        final frame = syntheticBody(
          at: frameTime(i),
          rightWrist: (x: 0, y: 0, z: i / 30 * 10),
        );
        kmh = feed(estimator, frame);
      }
      expect(kmh, closeTo(36, 36 * 0.02));
    });
  });

  group('ImpactDetector', () {
    List<SwingEvent> run(ImpactDetector detector, List<double?> speeds) => [
      for (final (i, kmh) in speeds.indexed) ?detector.add(frameTime(i), kmh),
      ?detector.flush(),
    ];

    test('reports one swing at its fastest frame', () {
      final events = run(ImpactDetector(), [2, 10, 25, 40, 30, 12, 5, 2]);
      expect(events, [SwingEvent(at: frameTime(3), peakKmh: 40)]);
    });

    test('ignores movement below the threshold', () {
      expect(run(ImpactDetector(), [2, 8, 14, 9, 3]), isEmpty);
    });

    test('counts a follow-through inside the refractory time once', () {
      // Peaks at frames 2 and 6: 133 ms apart at 30 FPS.
      final events = run(ImpactDetector(), [5, 20, 35, 5, 5, 20, 30, 5]);
      expect(events, [SwingEvent(at: frameTime(2), peakKmh: 35)]);
    });

    test('reports two swings far enough apart', () {
      final speeds = <double>[5, 30, 5, for (var i = 0; i < 15; i++) 3, 28, 4];
      final events = run(ImpactDetector(), speeds);
      expect(events.map((e) => e.peakKmh), [30, 28]);
    });

    test('a lost frame ends the swing in progress', () {
      final detector = ImpactDetector();
      expect(detector.add(frameTime(0), 30), isNull);
      expect(
        detector.add(frameTime(1), null),
        SwingEvent(at: frameTime(0), peakKmh: 30),
      );
    });

    test('forgets the last swing after reset', () {
      final detector = ImpactDetector()
        ..add(frameTime(0), 30)
        ..add(frameTime(1), 2)
        ..reset();
      detector.add(frameTime(2), 30);
      expect(detector.flush(), isNotNull);
    });
  });

  group('SwingTracker', () {
    /// A smash-like wrist path: speed rises to [peakMs] m/s and back.
    PoseFrame swingFrame(int i, {double peakMs = 12}) {
      const centre = 1.0, sigma = 0.05;
      final t = i / 30;
      // Position = integral of a Gaussian speed bump.
      final x =
          peakMs *
          sigma *
          math.sqrt(math.pi / 2) *
          (1 + _erf((t - centre) / (sigma * math.sqrt2)));
      return syntheticBody(at: frameTime(i), rightWrist: (x: x, y: 0, z: 0));
    }

    test('asks for height when it is not set', () {
      final tracker = SwingTracker(rightHanded: true, heightCm: null);
      expect(tracker.state.needsHeight, isTrue);
      for (var i = 0; i < 60; i++) {
        tracker.update(swingFrame(i));
      }
      expect(tracker.state.currentKmh, isNull);
      expect(tracker.state.swingCount, 0);
    });

    test('calibrates first, then measures', () {
      final tracker = SwingTracker(rightHanded: true, heightCm: 170);
      expect(tracker.state.calibrating, isTrue);
      tracker.update(swingFrame(0));
      expect(tracker.state.calibrating, isTrue);
      for (var i = 1; i < 12; i++) {
        tracker.update(swingFrame(i));
      }
      expect(tracker.state.calibrating, isFalse);
      expect(tracker.state.currentKmh, isNotNull);
    });

    test('detects one swing with a plausible peak', () {
      final tracker = SwingTracker(rightHanded: true, heightCm: 170);
      for (var i = 0; i < 60; i++) {
        tracker.update(swingFrame(i));
      }
      final state = tracker.state;
      expect(state.swingCount, 1);
      // 12 m/s = 43 km/h; frame averaging at 30 FPS reads a bit lower.
      expect(state.lastSwing?.peakKmh, inInclusiveRange(34, 44));
      expect(state.maxKmh, state.lastSwing?.peakKmh);
    });

    test('keeps the fastest swing as the max', () {
      final tracker = SwingTracker(rightHanded: true, heightCm: 170);
      for (var i = 0; i < 60; i++) {
        tracker.update(swingFrame(i, peakMs: 12));
      }
      final first = tracker.state.maxKmh;
      tracker.interrupt();
      for (var i = 60; i < 120; i++) {
        tracker.update(swingFrame(i - 60, peakMs: 7).copyAt(frameTime(i)));
      }
      expect(tracker.state.swingCount, 2);
      expect(tracker.state.maxKmh, first);
    });

    test('clears the current speed when the player is lost', () {
      final tracker = SwingTracker(rightHanded: true, heightCm: 170);
      for (var i = 0; i < 20; i++) {
        tracker.update(swingFrame(i));
      }
      expect(tracker.update(null).currentKmh, isNull);
    });
  });
}

extension on PoseFrame {
  PoseFrame copyAt(Duration t) =>
      PoseFrame(timestamp: t, landmarks: landmarks, world: world);
}

double _erf(double x) {
  // Abramowitz & Stegun 7.1.26 (error below 1.5e-7).
  final t = 1 / (1 + 0.3275911 * x.abs());
  final y =
      1 -
      ((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) *
                  t +
              0.254829592) *
          t *
          math.exp(-x * x);
  return x.sign * y;
}
