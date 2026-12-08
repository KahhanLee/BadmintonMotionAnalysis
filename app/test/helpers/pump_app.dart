import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/app.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/profile/current_role_provider.dart';

/// Pumps the whole app as a user of [role], with system fonts because widget
/// tests have no network for google_fonts.
Future<void> pumpApp(WidgetTester tester, {required UserRole role}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appFontsProvider.overrideWithValue(AppFonts.system),
        currentRoleProvider.overrideWith(() => CurrentRoleNotifier(role)),
      ],
      child: const ShuttleSenseApp(),
    ),
  );
  await tester.pumpAndSettle();
}
