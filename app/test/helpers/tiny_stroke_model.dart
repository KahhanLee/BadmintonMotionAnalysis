import 'dart:convert';
import 'dart:typed_data';

import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/stroke_cnn.dart';

/// A model that ignores its input and always answers [answer] (null =
/// idle), about 95% sure.
StrokeCnn tinyStrokeModel(StrokeType? answer, {double minConfidence = 0.5}) {
  const inputs = 52 * 17;
  final weights = Float32List(inputs * 2 + 2)..[inputs * 2] = 3;
  return StrokeCnn.fromJson({
    'classes': [
      answer?.name ?? 'idle',
      answer == null ? StrokeType.smash.name : 'idle',
    ],
    'minConfidence': minConfidence,
    'layers': [
      {'type': 'dense', 'in': inputs, 'out': 2, 'relu': false},
    ],
    'weights': base64Encode(weights.buffer.asUint8List()),
  });
}
