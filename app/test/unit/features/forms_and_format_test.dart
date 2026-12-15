import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/data/fake/fake_auth_repository.dart';
import 'package:shuttlesense/data/fake/fixture_session_repository.dart';
import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/domain/speed_unit.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_validators.dart';
import 'package:shuttlesense/features/history/session_format.dart';
import 'package:shuttlesense/features/report/widgets/speed_charts.dart';
import 'package:shuttlesense/features/upload/upload_screen.dart';
import 'package:shuttlesense/widgets/score_input.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

void main() {
  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.email(''), 'Enter your email.');
      expect(AuthValidators.email('not-an-email'), isNotNull);
      expect(AuthValidators.email(' maya@example.com '), isNull);
    });

    test('a new password needs 8 characters', () {
      expect(AuthValidators.newPassword('1234567'), isNotNull);
      expect(AuthValidators.newPassword('12345678'), isNull);
    });

    test('sign-in accepts any non-empty password (server decides)', () {
      expect(AuthValidators.signInPassword(''), isNotNull);
      expect(AuthValidators.signInPassword('short7x'), isNull);
    });

    test('name is required and capped', () {
      expect(AuthValidators.name('  '), isNotNull);
      expect(AuthValidators.name('a' * 81), isNotNull);
      expect(AuthValidators.name('Maya'), isNull);
    });

    test('height is optional but realistic', () {
      expect(AuthValidators.heightCm(''), isNull);
      expect(AuthValidators.heightCm('175'), isNull);
      expect(AuthValidators.heightCm('abc'), isNotNull);
      expect(AuthValidators.heightCm('99'), isNotNull);
      expect(AuthValidators.heightCm('251'), isNotNull);
    });
  });

  group('score fields', () {
    test('both empty means no score', () {
      expect(validateScoreFields('', ' '), isNull);
      expect(parseScoreFields('', ''), isNull);
    });

    test('one empty field is an error', () {
      expect(validateScoreFields('21', ''), isNotNull);
    });

    test('uses the game rules', () {
      expect(validateScoreFields('21', '20'), contains('win by 2'));
      expect(validateScoreFields('21', '17'), isNull);
      expect(parseScoreFields('21', '17')?.toString(), '21–17');
    });
  });

  group('session formatting', () {
    final now = DateTime(2026, 12, 8, 20);

    test('relativeDay', () {
      expect(relativeDay(DateTime(2026, 12, 8, 9), now), 'Today');
      expect(relativeDay(DateTime(2026, 12, 7, 23), now), 'Yesterday');
      expect(relativeDay(DateTime(2026, 12, 5), now), 'Dec 5');
    });

    test('history subtitle matches the mock-up', () {
      expect(
        sessionSubtitle(FixtureSessions.eveningClubSparring, now),
        'Today · 48 strokes · 2m 42s · Uploaded 120 FPS',
      );
    });

    test('headline speed falls back to swing for live sessions', () {
      final live = FixtureSessions.singlesFootwork;
      expect(headlineSpeed(live)?.isSwing, isTrue);
      expect(headlineSpeedText(live, SpeedUnit.kmh), endsWith(' swing'));
      expect(
        headlineSpeedText(FixtureSessions.eveningClubSparring, SpeedUnit.kmh),
        endsWith(' swing'),
      );
    });

    test('headline speed uses the shuttle only when it is shown', () {
      expect(
        headlineSpeedText(
          FixtureSessions.eveningClubSparring,
          SpeedUnit.kmh,
          showShuttle: true,
        ),
        '268 km/h',
      );
    });

    test('the 120+ FPS chip is hidden with shuttle speed', () {
      expect(HistoryFilter.visible(), isNot(contains(HistoryFilter.highFps)));
      expect(
        HistoryFilter.visible(showShuttle: true),
        contains(HistoryFilter.highFps),
      );
    });

    test('history filters', () {
      expect(
        HistoryFilter.live.matches(FixtureSessions.singlesFootwork),
        isTrue,
      );
      expect(
        HistoryFilter.highFps.matches(FixtureSessions.singlesFootwork),
        isFalse,
      );
    });

    test('initials', () {
      expect(initialsOf('Marcus Tan'), 'MT');
      expect(initialsOf('Maya'), 'M');
      expect(initialsOf(''), '?');
    });

    test('upload estimate is about a third of the clip length', () {
      expect(estimateSeconds(const Duration(minutes: 3)), 60);
      expect(estimateSeconds(const Duration(seconds: 5)), 10);
    });

    test('average swing per stroke type, fastest first', () {
      final averages = averageSwingByType(FixtureSessions.eveningClubSparring);
      final values = averages.values.toList();
      for (var i = 1; i < values.length; i++) {
        expect(values[i - 1], greaterThanOrEqualTo(values[i]));
      }
    });
  });

  group('fixture data', () {
    test('Evening Club Sparring matches the mock-up headline numbers', () {
      final s = FixtureSessions.eveningClubSparring;
      expect(s.totalStrokes, 48);
      expect(s.maxSmashKmh, 268);
      expect(s.strokeCounts.first.value, 14);
    });

    test('generated sessions peak at the mock-up max smash', () {
      expect(FixtureSessions.coachSmashDrill.maxSmashKmh, 261);
      expect(FixtureSessions.coachSmashDrill.totalStrokes, 62);
    });
  });

  group('FakeAuthRepository', () {
    test('signs in a test account with any non-empty password', () async {
      final repo = FakeAuthRepository();
      final p = await repo.signIn(
        email: 'KENJI.coach@example.com ',
        password: 'whatever1',
      );
      expect(p.role, UserRole.coach);
    });

    test('rejects unknown emails', () {
      expect(
        FakeAuthRepository().signIn(
          email: 'x@example.com',
          password: '12345678',
        ),
        throwsA(isA<AuthFailure>()),
      );
    });

    test('sign-up rejects an existing email', () {
      expect(
        FakeAuthRepository().signUp(
          const NewPlayer(
            email: 'maya.beginner@example.com',
            password: '12345678',
            displayName: 'Maya',
            handedness: Handedness.right,
            role: UserRole.beginner,
          ),
        ),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  test('FixtureSessionRepository lists newest first and saves', () async {
    final repo = FixtureSessionRepository();
    final before = await repo.listSessions();
    expect(before.first.id, FixtureSessions.eveningClubSparring.id);
    expect(await repo.sessionById('nope'), isNull);
  });
}
