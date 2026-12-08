import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/user_role.dart';

StrokeEvent _stroke(StrokeType type, double swing, {double? shuttle}) =>
    StrokeEvent(
      type: type,
      variant: type.label,
      impactAt: Duration.zero,
      swingKmh: swing,
      shuttleKmh: shuttle,
      confidence: 0.9,
    );

Session _session(List<StrokeEvent> strokes, {int fps = 120}) => Session(
  id: 's1',
  name: 'Test',
  source: SessionSource.upload,
  matchType: MatchType.singles,
  fps: fps,
  duration: const Duration(minutes: 2),
  recordedAt: DateTime(2026, 12, 8),
  strokes: strokes,
);

void main() {
  group('Session stats', () {
    final session = _session([
      _stroke(StrokeType.smash, 140, shuttle: 250),
      _stroke(StrokeType.smash, 150, shuttle: 268),
      _stroke(StrokeType.clear, 120, shuttle: 190),
      _stroke(StrokeType.drop, 90),
    ]);

    test('counts strokes and classes', () {
      expect(session.totalStrokes, 4);
      expect(session.strokeClassCount, 3);
    });

    test('orders stroke counts most frequent first', () {
      final counts = session.strokeCounts;
      expect(counts.first.key, StrokeType.smash);
      expect(counts.first.value, 2);
      expect(counts.map((e) => e.key), isNot(contains(StrokeType.serve)));
    });

    test('max smash uses only smashes with a shuttle speed', () {
      expect(session.maxSmashKmh, 268);
    });

    test('average and max swing', () {
      expect(session.avgSwingKmh, 125);
      expect(session.maxSwingKmh, 150);
    });

    test('120 FPS counts as high FPS, 30 does not', () {
      expect(session.isHighFps, isTrue);
      expect(_session(const [], fps: 30).isHighFps, isFalse);
    });
  });

  test('an empty session has no speeds', () {
    final empty = _session(const []);
    expect(empty.maxSmashKmh, isNull);
    expect(empty.avgSwingKmh, isNull);
    expect(empty.maxSwingKmh, isNull);
  });

  group('PlayerProfile.firstName', () {
    PlayerProfile profile(String name) => PlayerProfile(
      id: '1',
      email: 'a@example.com',
      displayName: name,
      role: UserRole.club,
    );

    test('takes the first word', () {
      expect(profile('Marcus Tan').firstName, 'Marcus');
    });

    test('skips a leading "Coach"', () {
      expect(profile('Coach Kenji').firstName, 'Kenji');
    });

    test('falls back to "Player" for a blank name', () {
      expect(profile('  ').firstName, 'Player');
    });
  });
}
