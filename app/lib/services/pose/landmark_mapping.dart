/// Pure helpers for turning camera-space landmarks into `PoseFrame`
/// coordinates. Kept free of ML Kit imports so they run (and are tested)
/// on every platform.
library;

import 'package:flutter/services.dart' show DeviceOrientation;

/// Degrees the camera image must be rotated to appear upright, following
/// the ML Kit Android guide: back camera = sensor − device, front camera =
/// sensor + device. iOS reports an already-correct sensor orientation.
int imageRotationDegrees({
  required int sensorOrientation,
  required DeviceOrientation deviceOrientation,
  required bool isFrontCamera,
  required bool isAndroid,
}) {
  if (!isAndroid) return sensorOrientation % 360;
  final device = switch (deviceOrientation) {
    DeviceOrientation.portraitUp => 0,
    DeviceOrientation.landscapeLeft => 90,
    DeviceOrientation.portraitDown => 180,
    DeviceOrientation.landscapeRight => 270,
  };
  return isFrontCamera
      ? (sensorOrientation + device) % 360
      : (sensorOrientation - device + 360) % 360;
}

/// Normalises a landmark from ML Kit's upright image space to 0..1.
///
/// ML Kit returns coordinates after applying [rotationDegrees], so for 90°
/// and 270° the upright image is the raw image with width and height
/// swapped. Front-camera previews are mirrored, so x is flipped to match
/// what the user sees.
///
/// ML Kit's depth [z] is in pixels on the same scale as x, so it is divided
/// by the upright width like x (not clamped: depth isn't bounded by the
/// picture). Swing speed (S3) needs all three axes in the same unit.
({double x, double y, double z}) normalizeLandmark({
  required double x,
  required double y,
  double z = 0,
  required double rawWidth,
  required double rawHeight,
  required int rotationDegrees,
  required bool mirror,
}) {
  final sideways = rotationDegrees % 180 != 0;
  final width = sideways ? rawHeight : rawWidth;
  final height = sideways ? rawWidth : rawHeight;
  if (width <= 0 || height <= 0) return (x: 0, y: 0, z: 0);
  final nx = (x / width).clamp(0.0, 1.0);
  final ny = (y / height).clamp(0.0, 1.0);
  return (x: mirror ? 1 - nx : nx, y: ny, z: z / width);
}
