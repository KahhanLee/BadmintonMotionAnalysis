import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/data/fake/fake_auth_repository.dart';
import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';

import '../helpers/fake_pose_source.dart';
import '../helpers/pump_app.dart';

/// Regression tests for the S1 code review.
void main() {
  // H1: indexedStack keeps the Live tab mounted; the camera must still stop
  // when another tab is shown.
  testWidgets('the camera runs only while the Live tab is visible', (
    tester,
  ) async {
    final source = FakePoseSource();
    await pumpApp(tester, role: UserRole.club, poseSource: source);

    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    expect(source.running, isTrue);
    expect(find.text('LIVE · 0 FPS'), findsOneWidget);

    await tester.tap(navLabel('History'));
    await tester.pumpAndSettle();
    expect(source.running, isFalse);

    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    expect(source.running, isTrue);
    expect(source.maxConcurrentStarts, 1);
  });

  testWidgets('opening Settings from Live pauses the camera', (tester) async {
    final source = FakePoseSource();
    await pumpApp(tester, role: UserRole.club, poseSource: source);
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Camera guide and settings'));
    await tester.pumpAndSettle();
    expect(source.running, isFalse);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(source.running, isTrue);
  });

  testWidgets('a camera error is shown on the viewfinder', (tester) async {
    final source = FakePoseSource(failWith: 'Camera permission is off.');
    await pumpApp(tester, role: UserRole.club, poseSource: source);
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();

    expect(find.text('Camera permission is off.'), findsOneWidget);
  });

  // M7: sessions belong to the signed-in user.
  testWidgets("signing in as someone else hides the last user's sessions", (
    tester,
  ) async {
    final container = await pumpApp(tester, role: UserRole.club);
    final saved = Session(
      id: 'marcus-only',
      name: 'Marcus private session',
      source: SessionSource.live,
      matchType: MatchType.drill,
      fps: 30,
      duration: const Duration(seconds: 30),
      recordedAt: FixtureSessions.today,
      strokes: const [],
    );
    await container.read(sessionRepositoryProvider).saveSession(saved);
    container.invalidate(sessionsProvider);
    final before = await container.read(sessionsProvider.future);
    expect(before.map((s) => s.id), contains('marcus-only'));

    final auth = container.read(authControllerProvider.notifier);
    await auth.signOut();
    await tester.pumpAndSettle();
    // The fake sign-in waits 300 ms on the test clock, so pump while it runs.
    final signIn = auth.signIn(
      email: fakeTestAccounts.first.email,
      password: 'x',
    );
    await tester.pump(const Duration(seconds: 1));
    await signIn;
    await tester.pumpAndSettle();

    final after = await container.read(sessionsProvider.future);
    expect(after.map((s) => s.id), isNot(contains('marcus-only')));
  });
}
