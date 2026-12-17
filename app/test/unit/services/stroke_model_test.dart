import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/services/stroke/stroke_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the model that ships with the app', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final model = await container.read(strokeModelProvider.future);

    final probabilities = model.probabilities(Float32List(52 * 17));
    expect(probabilities, hasLength(8));
    expect(probabilities.reduce((a, b) => a + b), closeTo(1, 1e-9));
  });
}
