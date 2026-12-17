import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/features/live/skeleton_painter.dart';

import '../../helpers/synthetic_body.dart';

void main() {
  const size = Size(400, 300);

  SkeletonPainter painter(PoseFrame? frame, {bool showRing = true}) =>
      SkeletonPainter(
        frame: frame,
        boneColor: Colors.green,
        jointColor: Colors.white,
        jointOutline: Colors.black,
        highlightColor: Colors.orange,
        highlightIndex: PoseIndex.rightWrist,
        showRing: showRing,
      );

  void paint(Canvas canvas, SkeletonPainter painter) =>
      painter.paint(canvas, size);

  final player = syntheticBody(at: Duration.zero);

  test('draws nothing without a player', () {
    expect((Canvas c) => paint(c, painter(null)), paintsNothing);
  });

  test('draws the ring around the feet of the followed player', () {
    final feet = player[PoseIndex.leftAnkle].y * size.height;
    expect(
      (Canvas c) => paint(c, painter(player)),
      paints..something((method, arguments) {
        if (method != #drawOval) return false;
        final ring = arguments.first as Rect;
        return (ring.center.dx - size.width / 2).abs() < 1e-6 &&
            (ring.center.dy - feet).abs() < 1e-6 &&
            ring.width > ring.height;
      }),
    );
  });

  test('draws no ring when it is off or the feet are hidden', () {
    final noFeet = syntheticBody(
      at: Duration.zero,
      hidden: {PoseIndex.leftAnkle},
    );
    for (final p in [painter(player, showRing: false), painter(noFeet)]) {
      void draw(Canvas canvas) => paint(canvas, p);
      expect(draw, paintsExactlyCountTimes(#drawOval, 0));
      expect(draw, paints..line());
    }
  });
}
