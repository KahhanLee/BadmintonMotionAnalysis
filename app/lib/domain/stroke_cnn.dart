import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:shuttlesense/domain/stroke.dart';

/// Runs the stroke model trained in `ml/` (plan §0.4, S4).
///
/// The network is small (about 100,000 weights), so it runs in plain Dart
/// on web and Android alike, without TensorFlow Lite. Python's `export.py`
/// writes the file; golden tests check that both give the same answer.
class StrokeCnn {
  StrokeCnn._(this._classes, this._layers, this.minConfidence);

  factory StrokeCnn.fromJson(Map<String, Object?> json) {
    final weights = _Weights(json['weights']! as String);
    return StrokeCnn._(
      // Null is idle: the player isn't hitting.
      [
        for (final name in json['classes']! as List<Object?>)
          name == 'idle' ? null : StrokeType.values.byName(name! as String),
      ],
      [
        for (final layer in json['layers']! as List<Object?>)
          _Layer.fromJson(layer! as Map<String, Object?>, weights),
      ],
      (json['minConfidence']! as num).toDouble(),
    );
  }

  final List<StrokeType?> _classes;
  final List<_Layer> _layers;

  /// Below this the app says it isn't sure. Chosen in `ml/` on players the
  /// model hadn't seen.
  final double minConfidence;

  /// The most likely stroke (null = idle) and its probability.
  ({StrokeType? type, double confidence}) classify(Float32List input) {
    final p = probabilities(input);
    var best = 0;
    for (var i = 1; i < p.length; i++) {
      if (p[i] > p[best]) best = i;
    }
    return (type: _classes[best], confidence: p[best]);
  }

  /// One probability per class. [input] is channels × time, row by row.
  List<double> probabilities(Float32List input) {
    var values = input;
    for (final layer in _layers) {
      values = layer.run(values);
    }
    final highest = values.reduce(math.max);
    final exps = [for (final v in values) math.exp(v - highest)];
    final total = exps.reduce((a, b) => a + b);
    return [for (final e in exps) e / total];
  }
}

/// Hands out the file's weights in order.
class _Weights {
  _Weights(String encoded)
    : _data = ByteData.sublistView(base64Decode(encoded));

  final ByteData _data;
  int _next = 0;

  Float32List take(int count) {
    final out = Float32List(count);
    for (var i = 0; i < count; i++) {
      out[i] = _data.getFloat32((_next + i) * 4, Endian.little);
    }
    _next += count;
    return out;
  }
}

sealed class _Layer {
  const _Layer();

  factory _Layer.fromJson(Map<String, Object?> json, _Weights weights) {
    int size(String key) => json[key]! as int;
    switch (json['type']) {
      case 'conv':
        final inputs = size('in'), outputs = size('out');
        return _Conv(
          inputs,
          outputs,
          weights.take(outputs * inputs * _Conv.kernel),
          weights.take(outputs),
        );
      case 'pool':
        return _Pool(size('channels'));
      case 'dense':
        final inputs = size('in'), outputs = size('out');
        return _Dense(
          inputs,
          outputs,
          weights.take(outputs * inputs),
          weights.take(outputs),
          relu: json['relu']! as bool,
        );
      default:
        throw FormatException('Unknown layer type: ${json['type']}');
    }
  }

  Float32List run(Float32List input);
}

/// 1D convolution over time with zero padding, followed by ReLU.
class _Conv extends _Layer {
  const _Conv(this.inputs, this.outputs, this.weights, this.bias);

  static const kernel = 3;

  final int inputs;
  final int outputs;
  final Float32List weights;
  final Float32List bias;

  @override
  Float32List run(Float32List input) {
    final steps = input.length ~/ inputs;
    final out = Float32List(outputs * steps);
    for (var o = 0; o < outputs; o++) {
      for (var t = 0; t < steps; t++) {
        var sum = bias[o];
        for (var k = 0; k < kernel; k++) {
          final at = t + k - kernel ~/ 2;
          if (at < 0 || at >= steps) continue;
          for (var i = 0; i < inputs; i++) {
            sum +=
                weights[(o * inputs + i) * kernel + k] * input[i * steps + at];
          }
        }
        out[o * steps + t] = math.max(0, sum);
      }
    }
    return out;
  }
}

/// Keeps the larger of every two time steps.
class _Pool extends _Layer {
  const _Pool(this.channels);

  final int channels;

  @override
  Float32List run(Float32List input) {
    final steps = input.length ~/ channels;
    final half = steps ~/ 2;
    final out = Float32List(channels * half);
    for (var c = 0; c < channels; c++) {
      for (var t = 0; t < half; t++) {
        final at = c * steps + t * 2;
        out[c * half + t] = math.max(input[at], input[at + 1]);
      }
    }
    return out;
  }
}

class _Dense extends _Layer {
  const _Dense(
    this.inputs,
    this.outputs,
    this.weights,
    this.bias, {
    required this.relu,
  });

  final int inputs;
  final int outputs;
  final Float32List weights;
  final Float32List bias;
  final bool relu;

  @override
  Float32List run(Float32List input) {
    final out = Float32List(outputs);
    for (var o = 0; o < outputs; o++) {
      var sum = bias[o];
      for (var i = 0; i < inputs; i++) {
        sum += weights[o * inputs + i] * input[i];
      }
      out[o] = relu ? math.max(0, sum) : sum;
    }
    return out;
  }
}
