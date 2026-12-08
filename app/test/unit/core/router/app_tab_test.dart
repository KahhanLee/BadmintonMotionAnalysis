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

  group('redirectFor', () {
    test('sends the root path to the start tab', () {
      expect(redirectFor('/', UserRole.beginner), '/learn');
      expect(redirectFor('/', UserRole.club), '/report');
      expect(redirectFor('/', UserRole.coach), '/coach');
    });

    test('leaves paths of the role tabs alone', () {
      expect(redirectFor('/live', UserRole.club), isNull);
      expect(redirectFor('/learn', UserRole.beginner), isNull);
      expect(redirectFor('/coach', UserRole.coach), isNull);
    });

    test('allows sub-routes of a tab', () {
      expect(redirectFor('/report/abc-123', UserRole.club), isNull);
    });

    test('sends tabs of another role to the start tab', () {
      expect(redirectFor('/learn', UserRole.club), '/report');
      expect(redirectFor('/improve', UserRole.beginner), '/learn');
      expect(redirectFor('/report', UserRole.coach), '/coach');
    });

    test('does not treat a shared prefix as a sub-route', () {
      expect(redirectFor('/livestream', UserRole.club), '/report');
    });
  });
}
