import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/domain/user_role.dart';

void main() {
  group('tabsForRole', () {
    test('beginner gets Learn as the 4th tab instead of Improve', () {
      expect(tabsForRole(UserRole.beginner), [
        AppTab.live,
        AppTab.upload,
        AppTab.report,
        AppTab.learn,
        AppTab.history,
      ]);
    });

    test('club gets Improve as the 4th tab', () {
      expect(tabsForRole(UserRole.club), [
        AppTab.live,
        AppTab.upload,
        AppTab.report,
        AppTab.improve,
        AppTab.history,
      ]);
    });

    test('coach gets 4 tabs starting with Roster', () {
      expect(tabsForRole(UserRole.coach), [
        AppTab.roster,
        AppTab.live,
        AppTab.upload,
        AppTab.history,
      ]);
    });

    test('every role has unique tab paths', () {
      for (final role in UserRole.values) {
        final paths = tabsForRole(role).map((t) => t.path).toList();
        expect(paths.toSet(), hasLength(paths.length), reason: role.name);
      }
    });
  });

  group('startTabFor', () {
    test('matches plan §2.1 start tabs', () {
      expect(startTabFor(UserRole.beginner), AppTab.learn);
      expect(startTabFor(UserRole.club), AppTab.report);
      expect(startTabFor(UserRole.coach), AppTab.roster);
    });

    test('start tab is always one of the role tabs', () {
      for (final role in UserRole.values) {
        expect(tabsForRole(role), contains(startTabFor(role)));
      }
    });
  });

  group('redirectFor when signed out', () {
    test('allows only the sign-in pages', () {
      expect(redirectFor('/auth', null), isNull);
      expect(redirectFor('/auth/reset', null), isNull);
    });

    test('sends everything else to sign-in', () {
      expect(redirectFor('/', null), '/auth');
      expect(redirectFor('/report', null), '/auth');
      expect(redirectFor('/settings', null), '/auth');
    });
  });

  group('redirectFor when signed in', () {
    test('sends the root path to the start tab', () {
      expect(redirectFor('/', UserRole.beginner), '/learn');
      expect(redirectFor('/', UserRole.club), '/report');
      expect(redirectFor('/', UserRole.coach), '/coach');
    });

    test('leaves the sign-in pages for the start tab', () {
      expect(redirectFor('/auth', UserRole.club), '/report');
      expect(redirectFor('/auth/reset', UserRole.coach), '/coach');
    });

    test('allows the role tabs, their sub-routes and Settings', () {
      expect(redirectFor('/live', UserRole.club), isNull);
      expect(redirectFor('/learn', UserRole.beginner), isNull);
      expect(redirectFor('/upload/processing/job-1', UserRole.club), isNull);
      expect(redirectFor('/settings', UserRole.coach), isNull);
    });

    test('lets every role open a session report under History', () {
      for (final role in UserRole.values) {
        expect(redirectFor(AppRoutes.sessionReport('abc'), role), isNull);
      }
    });

    test('sends tabs of another role to the start tab', () {
      expect(redirectFor('/learn', UserRole.club), '/report');
      expect(redirectFor('/improve', UserRole.beginner), '/learn');
      expect(redirectFor('/report', UserRole.coach), '/coach');
    });

    test('does not treat a shared prefix as a sub-route', () {
      expect(redirectFor('/livestream', UserRole.club), '/report');
      expect(redirectFor('/settingsx', UserRole.club), '/report');
    });
  });
}
