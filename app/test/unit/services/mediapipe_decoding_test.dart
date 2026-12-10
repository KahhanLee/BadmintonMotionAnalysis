import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/services/pose/mediapipe_decoding.dart';

/// One encoded pose: every landmark spread over a box from (x0, y0) to
/// (x1, y1), all with [visibility]; world landmarks are (k, -k, 2k) cm.
List<double> _pose({
  double x0 = 0.4,
  double y0 = 0.2,
  double x1 = 0.6,
  double y1 = 0.9,
  double visibility = 0.9,
}) {
  const n = PoseIndex.count;
  return [
    for (var k = 0; k < n; k++) ...[
      x0 + (x1 - x0) * k / (n - 1),
      y0 + (y1 - y0) * k / (n - 1),
      0.1,
      visibility,
    ],
    for (var k = 0; k < n; k++) ...[k / 100, -k / 100, 2 * k / 100],
  ];
}

List<double> _encode(List<List<double>> poses) => [
  poses.length.toDouble(),
  for (final p in poses) ...p,
];

PoseFrame _decode(List<double> data, {bool mirror = false}) =>
    MediaPipeDecoding.decode(
      data,
      timestamp: const Duration(milliseconds: 40),
      mirror: mirror,
    );

void main() {
  group('MediaPipeDecoding.decode', () {
    test('decodes one pose with world landmarks', () {
      final frame = _decode(_encode([_pose()]));

      expect(frame.timestamp, const Duration(milliseconds: 40));
      expect(frame.hasPerson, isTrue);
      expect(frame[0].x, closeTo(0.4, 1e-6));
      expect(frame[PoseIndex.count - 1].y, closeTo(0.9, 1e-6));
      expect(frame[0].visibility, closeTo(0.9, 1e-6));
      expect(frame.world, isNotNull);
      expect(frame.world![10].z, closeTo(0.2, 1e-6));
    });

    test('keeps the largest person when several are in frame', () {
      final far = _pose(x0: 0.1, y0: 0.1, x1: 0.15, y1: 0.3);
      final near = _pose(x0: 0.4, y0: 0.3, x1: 0.7, y1: 0.95);
      final frame = _decode(_encode([far, near]));

      expect(frame[0].x, closeTo(0.4, 1e-6));
    });

    test('world landmarks come from the selected pose', () {
      final far = _pose(x0: 0.1, y0: 0.1, x1: 0.15, y1: 0.3);
      final near = _pose(x0: 0.4, y0: 0.3, x1: 0.7, y1: 0.95);
      // Mark the near pose's world data so it can be told apart.
      final world0 = PoseIndex.count * 4;
      near[world0] = 9;
      final frame = _decode(_encode([far, near]));
      expect(frame.world![0].x, 9);
    });

    test('mirrors x for a selfie preview', () {
      final frame = _decode(_encode([_pose()]), mirror: true);

      expect(frame[0].x, closeTo(0.6, 1e-6));
      // World landmarks describe the real body and are never mirrored.
      expect(frame.world![10].x, closeTo(0.1, 1e-6));
    });

    test('no pose gives an empty frame', () {
      expect(_decode([0]).hasPerson, isFalse);
      expect(_decode(const []).hasPerson, isFalse);
    });

    test('malformed data gives an empty frame instead of throwing', () {
      final truncated = _encode([_pose()])..removeLast();
      expect(_decode(truncated).hasPerson, isFalse);
      expect(_decode([2, ..._pose()]).hasPerson, isFalse);
    });

    test('all-zero visibility falls back to "inside the image"', () {
      final pose = _pose(visibility: 0);
      // Push the last landmark outside the image.
      pose[(PoseIndex.count - 1) * 4] = 1.3;
      final frame = _decode(_encode([pose]));

      expect(frame.hasPerson, isTrue);
      expect(frame[0].isVisible, isTrue);
      expect(frame[PoseIndex.count - 1].isVisible, isFalse);
    });

    test('a pose with no visible landmark is ignored', () {
      final ghost = _pose(visibility: 0.1);
      expect(_decode(_encode([ghost])).hasPerson, isFalse);
    });
  });

  group('PoseSelection', () {
    PoseLandmark lm(double x, double y, [double v = 1]) =>
        PoseLandmark(x, y, visibility: v);

    test('area uses visible landmarks only', () {
      final area = PoseSelection.visibleArea([
        lm(0.2, 0.2),
        lm(0.4, 0.6),
        lm(0.9, 0.9, 0),
      ]);
      expect(area, closeTo(0.2 * 0.4, 1e-9));
    });

    test('aspect ratio scales width so areas compare fairly', () {
      final area = PoseSelection.visibleArea([
        lm(0, 0),
        lm(0.5, 0.5),
      ], aspectRatio: 16 / 9);
      expect(area, closeTo(0.5 * 16 / 9 * 0.5, 1e-9));
    });

    test('largest returns null when nobody is visible', () {
      expect(PoseSelection.largest([]), isNull);
      expect(
        PoseSelection.largest([
          [lm(0.1, 0.1, 0)],
        ]),
        isNull,
      );
    });
  });

  group('PoseTracker', () {
    List<PoseLandmark> box(double x0, double y0, double x1, double y1) => [
      PoseLandmark(x0, y0),
      PoseLandmark(x1, y1),
    ];

    test('starts with the largest person', () {
      final tracker = PoseTracker();
      expect(
        tracker.select([box(0.1, 0.1, 0.2, 0.3), box(0.4, 0.2, 0.7, 0.9)]),
        1,
      );
    });

    test('sticks with the tracked player against a similar-sized person', () {
      final tracker = PoseTracker()
        ..select([box(0.40, 0.2, 0.60, 0.9), box(0.70, 0.3, 0.85, 0.8)]);
      // The other person is now slightly bigger, but not 1.5× bigger.
      final pick = tracker.select([
        box(0.70, 0.2, 0.88, 0.9),
        box(0.41, 0.2, 0.60, 0.9),
      ]);
      expect(pick, 1);
    });

    test('switches when someone is clearly larger', () {
      final tracker = PoseTracker()..select([box(0.4, 0.5, 0.5, 0.7)]);
      final pick = tracker.select([
        box(0.41, 0.5, 0.5, 0.7),
        box(0.6, 0.1, 0.95, 0.95),
      ]);
      expect(pick, 1);
    });

    test('picks the largest again when the tracked player is gone', () {
      final tracker = PoseTracker()..select([box(0.1, 0.1, 0.2, 0.4)]);
      final pick = tracker.select([
        box(0.7, 0.6, 0.75, 0.7),
        box(0.5, 0.3, 0.7, 0.9),
      ]);
      expect(pick, 1);
    });
  });

  group('VideoClock', () {
    Duration ms(int v) => Duration(milliseconds: v);

    test('a camera uses the clock', () {
      expect(VideoClock().timestampFor(clock: ms(1234)), ms(1234));
    });

    test('a file uses media time and keeps moving forward across loops', () {
      final clock = VideoClock();
      expect(clock.timestampFor(clock: ms(9000), mediaTime: ms(0)), ms(0));
      expect(
        clock.timestampFor(clock: ms(9500), mediaTime: ms(4900)),
        ms(4900),
      );
      // Loop: media time restarts at 0.
      final afterLoop = clock.timestampFor(clock: ms(9533), mediaTime: ms(0));
      expect(afterLoop, ms(4933));
      expect(clock.timestampFor(clock: ms(9566), mediaTime: ms(33)), ms(4966));
    });

    test('reset starts again from the media time', () {
      final clock = VideoClock()
        ..timestampFor(clock: Duration.zero, mediaTime: ms(4000))
        ..timestampFor(clock: Duration.zero, mediaTime: ms(10))
        ..reset();
      expect(clock.timestampFor(clock: Duration.zero, mediaTime: ms(5)), ms(5));
    });
  });

  group('MediaPipeDecoding.errorMessage', () {
    test('maps known codes to friendly text', () {
      expect(MediaPipeDecoding.errorMessage('denied'), contains('permission'));
      expect(MediaPipeDecoding.errorMessage('model'), contains('pose model'));
      expect(MediaPipeDecoding.errorMessage('file'), contains('MP4'));
    });

    test('unknown errors get a generic message without internals', () {
      final message = MediaPipeDecoding.errorMessage('error');
      expect(message, contains('Reload the page'));
      expect(MediaPipeDecoding.errorMessage('boom'), message);
    });
  });
}
