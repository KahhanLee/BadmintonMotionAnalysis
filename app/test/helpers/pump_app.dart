import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/app.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';
import 'package:shuttlesense/data/fake/fake_auth_repository.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';
import 'package:shuttlesense/services/pose/pose_source_stub.dart';

/// The fake test account for [role] (Maya, Marcus or Kenji).
PlayerProfile testAccount(UserRole role) =>
    fakeTestAccounts.firstWhere((a) => a.role == role);

/// Pumps the whole app on a phone-sized screen.
///
/// [role] signs in as that role's test account, or [account] as that
/// profile; neither starts signed out.
/// Fonts are system fonts because widget tests have no network.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  UserRole? role,
  PlayerProfile? account,
  LivePoseSource poseSource = const UnsupportedPoseSource(),
}) async {
  final user = account ?? (role == null ? null : testAccount(role));
  tester.view
    ..physicalSize = const Size(430 * 3, 1600 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appFontsProvider.overrideWithValue(AppFonts.system),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        livePoseSourceProvider.overrideWithValue(poseSource),
        authControllerProvider.overrideWith(() => AuthController(user)),
      ],
      child: const ShuttleSenseApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(ShuttleSenseApp)),
  );
}

/// Finds a bottom-bar tab label.
Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Labels of the bottom-bar tabs, in order.
List<String> navLabels(WidgetTester tester) => tester
    .widgetList<NavigationDestination>(find.byType(NavigationDestination))
    .map((d) => d.label)
    .toList();
