import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/router/app_router.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';

import '../helpers/pump_app.dart';

void main() {
  group('sign-in', () {
    testWidgets('signed-out users land on the sign-in page', (tester) async {
      await pumpApp(tester);

      expect(find.text('Sign In to Court'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('a club test account signs in to the Report tab', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'marcus.club@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.text('Sign In to Court'));
      await tester.pumpAndSettle();

      expect(navLabels(tester), contains('Improve'));
      expect(find.text('Session Report'), findsOneWidget);
    });

    // Regression: the Supabase test accounts use a 7-character password,
    // which the sign-in form used to reject with the sign-up length rule.
    testWidgets('sign-in does not apply the 8-character sign-up rule', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'marcus.club@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'short7x');
      await tester.tap(find.text('Sign In to Court'));
      await tester.pumpAndSettle();

      expect(find.text('Use at least 8 characters.'), findsNothing);
      expect(find.text('Session Report'), findsOneWidget);
    });

    testWidgets('an empty password is rejected before sign-in', (tester) async {
      await pumpApp(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'marcus.club@example.com',
      );
      await tester.tap(find.text('Sign In to Court'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your password.'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('Player Setup still requires 8 characters', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Player Setup'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'new.player@example.com');
      await tester.enterText(fields.at(1), 'short7x');
      await tester.enterText(fields.at(2), 'Lee Wei');
      await tester.tap(find.text('Create Profile & Start'));
      await tester.pumpAndSettle();

      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('an unknown email shows a sign-in error', (tester) async {
      await pumpApp(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'nobody@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.text('Sign In to Court'));
      await tester.pumpAndSettle();

      expect(find.text('Wrong email or password.'), findsOneWidget);
    });

    testWidgets('Player Setup creates a beginner and opens Learn', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Player Setup'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'new.player@example.com');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'Lee Wei');
      await tester.tap(find.text('Create Profile & Start'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome, Lee'), findsOneWidget);
      expect(navLabels(tester), contains('Learn'));
    });

    testWidgets('Forgot password opens Reset Password', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'maya@example.com');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.textContaining('a reset link is on its way'), findsOneWidget);
    });
  });

  group('role-aware tabs', () {
    testWidgets('beginner sees Learn and starts on it', (tester) async {
      await pumpApp(tester, role: UserRole.beginner);

      expect(navLabels(tester), [
        'Live',
        'Upload',
        'Report',
        'Learn',
        'History',
      ]);
      expect(find.text('Welcome, Maya'), findsOneWidget);
    });

    testWidgets('club sees Improve and starts on Report', (tester) async {
      await pumpApp(tester, role: UserRole.club);

      expect(navLabels(tester), [
        'Live',
        'Upload',
        'Report',
        'Improve',
        'History',
      ]);
      expect(find.text('Session Report'), findsOneWidget);
    });

    testWidgets('coach sees 4 tabs and starts on Roster', (tester) async {
      await pumpApp(tester, role: UserRole.coach);

      expect(navLabels(tester), ['Roster', 'Live', 'Upload', 'History']);
      expect(find.text('Coach Roster'), findsOneWidget);
    });

    testWidgets('a path with no matching route lands on the start tab', (
      tester,
    ) async {
      final container = await pumpApp(tester, role: UserRole.club);

      container.read(routerProvider).go('/upload/does/not/exist');
      await tester.pumpAndSettle();

      expect(find.text('Page Not Found'), findsNothing);
      expect(find.text('Session Report'), findsOneWidget);
    });

    testWidgets('switching role twice keeps navigation working', (
      tester,
    ) async {
      final container = await pumpApp(tester, role: UserRole.club);
      final auth = container.read(authControllerProvider.notifier);

      await auth.updateProfile((p) => p.copyWith(role: UserRole.coach));
      await tester.pumpAndSettle();
      await auth.updateProfile((p) => p.copyWith(role: UserRole.beginner));
      await tester.pumpAndSettle();
      await tester.tap(navLabel('History'));
      await tester.pumpAndSettle();

      expect(navLabels(tester), [
        'Live',
        'Upload',
        'Report',
        'Learn',
        'History',
      ]);
      expect(find.text('Progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('signing out returns to the sign-in page', (tester) async {
      final container = await pumpApp(tester, role: UserRole.club);

      await container.read(authControllerProvider.notifier).signOut();
      await tester.pumpAndSettle();

      expect(find.text('Sign In to Court'), findsOneWidget);
    });
  });

  testWidgets('theme extension getters fail loudly when missing', (
    tester,
  ) async {
    Object? error;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            try {
              context.extraColors;
            } on StateError catch (e) {
              error = e;
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(error, isA<StateError>());
  });
}
