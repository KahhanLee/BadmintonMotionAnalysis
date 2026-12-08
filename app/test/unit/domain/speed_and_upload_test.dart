import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/speed_unit.dart';
import 'package:shuttlesense/domain/upload_rules.dart';

void main() {
  group('SpeedUnit', () {
    test('km/h is unchanged', () {
      expect(SpeedUnit.kmh.format(268), '268');
      expect(SpeedUnit.kmh.formatWithUnit(268.4), '268 km/h');
    });

    test('converts km/h to mph', () {
      expect(SpeedUnit.mph.fromKmh(160.9344), closeTo(100, 1e-9));
      expect(SpeedUnit.mph.formatWithUnit(268), '167 mph');
    });
  });

  group('checkClip', () {
    test('accepts a clip up to exactly 3 minutes', () {
      final result = checkClip(length: const Duration(minutes: 3), fps: 240);
      expect(result, isA<UploadOk>());
      expect((result as UploadOk).lowFpsHint, isFalse);
    });

    test('rejects a clip longer than 3 minutes', () {
      final result = checkClip(
        length: const Duration(minutes: 3, seconds: 1),
        fps: 120,
      );
      expect(result, isA<UploadTooLong>());
      expect((result as UploadTooLong).message, contains('3:01'));
    });

    test('hints that shuttle speed is estimated below 120 FPS', () {
      final result = checkClip(length: const Duration(seconds: 90), fps: 60);
      expect((result as UploadOk).lowFpsHint, isTrue);
    });

    test('rejects an empty video', () {
      expect(checkClip(length: Duration.zero, fps: 30), isA<UploadEmpty>());
    });
  });

  group('time formatting', () {
    test('formatClock', () {
      expect(formatClock(const Duration(seconds: 162)), '2:42');
      expect(formatClock(const Duration(minutes: 18, seconds: 42)), '18:42');
      expect(formatClock(const Duration(hours: 1, seconds: 5)), '1:00:05');
    });

    test('formatTimestamp pads minutes', () {
      expect(formatTimestamp(const Duration(seconds: 74)), '01:14');
      expect(formatTimestamp(Duration.zero), '00:00');
    });
  });
}
