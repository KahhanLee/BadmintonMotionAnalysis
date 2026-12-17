import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/stroke_cnn.dart';

/// Written by `python -m strokes.export` in `ml/`.
const strokeModelAsset = 'assets/models/stroke_cnn.json';

/// The stroke model, loaded once when the Live screen first needs it.
final strokeModelProvider = FutureProvider<StrokeCnn>((ref) async {
  final json = jsonDecode(await rootBundle.loadString(strokeModelAsset));
  return StrokeCnn.fromJson(json as Map<String, Object?>);
});
