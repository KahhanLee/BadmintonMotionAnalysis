import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/stroke_features.dart';
import 'package:shuttlesense/services/pose/mediapipe_decoding.dart';

import '../../helpers/synthetic_body.dart';

/// What the web bridge sends for one person, with x turned by [side] (1 =
/// facing the camera, -1 = seen from behind).
List<double> _bridgeData(PoseFrame body, {required int side}) => [
  1,
  for (final p in body.landmarks) ...[
    0.5 + (p.x - 0.5) * side,
    p.y,
    p.z,
    p.visibility,
  ],
  for (final p in body.world!) ...[p.x, p.y, p.z],
  for (var i = 0; i < PlayerLook.partCount * 3; i++) -1,
];

void main() {
  test('a webcam player gives the stroke model the same pose as one filmed '
      'from behind', () {
    // Arrange: a right-hander with the racket arm up.
    final body = syntheticBody(
      at: Duration.zero,
      rightWrist: (x: -0.3, y: -0.9, z: 0),
    );
    PoseFrame decode(int side, {required bool mirror}) =>
        MediaPipeDecoding.decode(
          _bridgeData(body, side: side),
          timestamp: Duration.zero,
          mirror: mirror,
        );

    // Act
    final webcam = StrokePose.of(decode(1, mirror: true), rightHanded: true);
    final behind = StrokePose.of(decode(-1, mirror: false), rightHanded: true);

    // Assert
    for (var i = 0; i < behind.xy.length; i++) {
      final a = StrokePose.normalise(webcam.xy)[i];
      expect(a, closeTo(StrokePose.normalise(behind.xy)[i], 1e-9));
    }
  });
}
