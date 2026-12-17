import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/stroke_cnn.dart';
import 'package:shuttlesense/domain/stroke_features.dart';
import 'package:shuttlesense/domain/stroke_recogniser.dart';

import '../../helpers/synthetic_body.dart';
import '../../helpers/tiny_stroke_model.dart';

Map<String, Object?> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

List<double> _numbers(Object? json) => [
  for (final value in json! as List<Object?>) (value! as num).toDouble(),
];

void main() {
  group('Golden file written by ml/ (same answers as Python)', () {
    final model = StrokeCnn.fromJson(_read('assets/models/stroke_cnn.json'));
    final cases =
        _read('../fixtures/golden/stroke_cnn.json')['cases']! as List<Object?>;

    for (final (i, raw) in cases.indexed) {
      final golden = raw! as Map<String, Object?>;
      final fps = (golden['fps']! as num).toDouble();

      test('case $i: features and probabilities', () {
        final poses = [
          for (final (frame, joints)
              in (golden['joints']! as List<Object?>).indexed)
            StrokePose(
              frameTime(frame, fps: fps),
              Float64List.fromList([
                for (final joint in joints! as List<Object?>)
                  ..._numbers(joint),
              ]),
            ),
        ];
        final hit = frameTime(golden['hitFrame']! as int, fps: fps);

        final input = StrokeWindow.around(hit, poses)!;

        final expected = [
          for (final channel in golden['input']! as List<Object?>)
            ..._numbers(channel),
        ];
        expect(input.length, expected.length);
        for (var k = 0; k < input.length; k++) {
          expect(input[k], closeTo(expected[k], 1e-4));
        }
        final probabilities = model.probabilities(input);
        final wanted = _numbers(golden['probabilities']);
        for (var k = 0; k < wanted.length; k++) {
          expect(probabilities[k], closeTo(wanted[k], 1e-3));
        }
      });
    }
  });

  group('StrokePose', () {
    Float64List view(PoseFrame frame, {bool rightHanded = true}) =>
        StrokePose.normalise(StrokePose.of(frame, rightHanded: rightHanded).xy);

    /// The same movement by a player who uses the other hand.
    PoseFrame otherHanded(PoseFrame frame) {
      const pairs = {
        PoseIndex.leftShoulder: PoseIndex.rightShoulder,
        PoseIndex.leftElbow: PoseIndex.rightElbow,
        PoseIndex.leftWrist: PoseIndex.rightWrist,
        PoseIndex.leftHip: PoseIndex.rightHip,
        PoseIndex.leftKnee: PoseIndex.rightKnee,
        PoseIndex.leftAnkle: PoseIndex.rightAnkle,
      };
      final other = {...pairs, for (final p in pairs.entries) p.value: p.key};
      return PoseFrame(
        timestamp: frame.timestamp,
        landmarks: [
          for (var i = 0; i < PoseIndex.count; i++)
            switch (frame[other[i] ?? i]) {
              final p => PoseLandmark(1 - p.x, p.y, visibility: p.visibility),
            },
        ],
      );
    }

    final swing = syntheticBody(
      at: Duration.zero,
      rightWrist: (x: 0.3, y: -0.8, z: 0),
    );

    void expectSame(Float64List a, Float64List b) {
      for (var i = 0; i < a.length; i++) {
        expect(a[i], closeTo(b[i], 1e-9));
      }
    }

    test('a left-hander looks like a right-hander', () {
      final leftHander = otherHanded(swing);
      expectSame(view(leftHander, rightHanded: false), view(swing));
    });
  });

  group('StrokeWindow', () {
    List<StrokePose> poses(Iterable<int> milliseconds) => [
      for (final ms in milliseconds)
        StrokePose.of(
          syntheticBody(at: Duration(milliseconds: ms)),
          rightHanded: true,
        ),
    ];
    const hit = Duration(milliseconds: 500);

    test('needs frames on both sides of the whole window', () {
      final all = [for (var ms = 0; ms <= 1000; ms += 50) ms];
      expect(StrokeWindow.around(hit, poses(all)), isNotNull);
      expect(
        StrokeWindow.around(hit, poses(all.where((ms) => ms <= 800))),
        isNull,
      );
      expect(
        StrokeWindow.around(hit, poses(all.where((ms) => ms >= 200))),
        isNull,
      );
      expect(StrokeWindow.around(hit, const []), isNull);
    });

    test('refuses a long gap in the middle', () {
      expect(
        StrokeWindow.around(hit, poses([0, 100, 200, 500, 600, 800, 1000])),
        isNull,
      );
    });
  });

  group('StrokeRecogniser', () {
    /// Feeds 15 FPS frames with the given wrist speeds.
    StrokeRecogniser run(List<double> speeds, {StrokeCnn? model}) {
      final recogniser = StrokeRecogniser(
        model ?? tinyStrokeModel(StrokeType.smash),
        rightHanded: true,
      );
      for (final (i, kmh) in speeds.indexed) {
        recogniser.add(syntheticBody(at: frameTime(i, fps: 15)), kmh: kmh);
      }
      return recogniser;
    }

    List<double> still(int frames) => List.filled(frames, 1);

    test('names a stroke once its follow-through has been seen', () {
      final before = run([...still(10), 12, 30, 12, ...still(4)]);
      expect(before.last, isNull);

      final after = run([...still(10), 12, 30, 12, ...still(8)]);
      expect(after.last?.type, StrokeType.smash);
      expect(after.last?.at, frameTime(11, fps: 15));
      expect(after.count, 1);
    });

    test('counts the backswing and the hit as one stroke', () {
      final result = run([...still(10), 15, 2, 2, 40, ...still(10)]);
      expect(result.count, 1);
      expect(result.last?.at, frameTime(13, fps: 15));
    });

    test('corrects a stroke when a faster peak follows closely', () {
      // The second peak comes 0.6 s later, after the first was named.
      final result = run([
        ...still(10), 15, ...still(8), 40, ...still(10), //
      ]);
      expect(result.count, 1);
      expect(result.last?.at, frameTime(19, fps: 15));
    });

    test('counts strokes further apart separately', () {
      final result = run([
        ...still(10), 30, ...still(14), 25, ...still(10), //
      ]);
      expect(result.count, 2);
    });

    test('ignores a peak the model calls idle', () {
      final result = run([
        ...still(10), 30, ...still(10), //
      ], model: tinyStrokeModel(null));
      expect(result.last, isNull);
      expect(result.count, 0);
    });

    test('admits it when the model is not sure', () {
      final result = run([
        ...still(10), 30, ...still(10), //
      ], model: tinyStrokeModel(StrokeType.drop, minConfidence: 0.999));
      expect(result.count, 1);
      expect(result.last?.type, isNull);
    });

    test('starts over when time jumps back, as in a looping video', () {
      final recogniser = run([...still(10), 30, 12]);
      recogniser.add(syntheticBody(at: Duration.zero), kmh: 1);
      for (var i = 1; i < 12; i++) {
        recogniser.add(syntheticBody(at: frameTime(i, fps: 15)), kmh: 1);
      }
      expect(recogniser.count, 0);
    });
  });
}
