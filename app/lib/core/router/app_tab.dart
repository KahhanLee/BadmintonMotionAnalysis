import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/domain/user_role.dart';

/// Every tab that can appear in a bottom bar. Which ones appear depends on
/// the user's role (plan §2.1).
enum AppTab {
  live('Live', '/live', Symbols.videocam, 'live_camera_analysis'),
  upload('Upload', '/upload', Symbols.upload_file, 'video_upload_calibration'),
  report('Report', '/report', Symbols.analytics, 'session_report_timeline'),
  learn('Learn', '/learn', Symbols.school, 'beginner_guided_home'),
  improve(
    'Improve',
    '/improve',
    Symbols.fitness_center,
    'strength_skill_training',
  ),
  history('History', '/history', Symbols.history, 'history_progress'),
  roster('Roster', '/coach', Symbols.groups, 'coach_roster_review');

  const AppTab(this.label, this.path, this.icon, this.stitchScreen);

  final String label;
  final String path;
  final IconData icon;

  /// Folder of the matching mock-up in `design/stitch_shuttlesense_ai/`.
  final String stitchScreen;

  /// Whether [location] belongs to this tab (the tab root or a sub-route).
  bool owns(String location) =>
      location == path || location.startsWith('$path/');
}

/// Bottom-bar tabs for [role], in display order.
List<AppTab> tabsForRole(UserRole role) => switch (role) {
  UserRole.beginner => const [
    AppTab.live,
    AppTab.upload,
    AppTab.report,
    AppTab.learn,
    AppTab.history,
  ],
  UserRole.club => const [
    AppTab.live,
    AppTab.upload,
    AppTab.report,
    AppTab.improve,
    AppTab.history,
  ],
  UserRole.coach => const [
    AppTab.roster,
    AppTab.live,
    AppTab.upload,
    AppTab.history,
  ],
};

/// The tab a user of [role] lands on after signing in.
AppTab startTabFor(UserRole role) => switch (role) {
  UserRole.beginner => AppTab.learn,
  UserRole.club => AppTab.report,
  UserRole.coach => AppTab.roster,
};

/// Routes outside the tab bar.
abstract final class AppRoutes {
  static const signIn = '/auth';
  static const resetPassword = '/auth/reset';
  static const settings = '/settings';

  /// Report for one session, opened from History. Lives under the History
  /// tab so every role (coach included) can open it.
  static String sessionReport(String sessionId) => '/history/$sessionId';

  static String processing(String jobId) => '/upload/processing/$jobId';
}

bool _isOrUnder(String location, String path) =>
    location == path || location.startsWith('$path/');

/// Where to send [location], or `null` to stay.
///
/// - Signed out ([role] is null): only the sign-in pages.
/// - Signed in: the role's tabs (and their sub-routes) plus Settings.
///   The sign-in pages and anything else (including `/`) go to the start
///   tab, e.g. a club player opening `/learn` lands on `/report`.
String? redirectFor(String location, UserRole? role) {
  if (role == null) {
    const open = [AppRoutes.signIn, AppRoutes.resetPassword];
    return open.contains(location) ? null : AppRoutes.signIn;
  }
  final allowed =
      !_isOrUnder(location, AppRoutes.signIn) &&
      (tabsForRole(role).any((tab) => tab.owns(location)) ||
          _isOrUnder(location, AppRoutes.settings));
  return allowed ? null : startTabFor(role).path;
}
