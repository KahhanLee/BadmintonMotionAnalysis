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

/// Where to send [location] for a user of [role], or `null` to stay.
///
/// Anything outside the role's tabs (including `/`) goes to the start tab,
/// e.g. a club player opening `/learn` lands on `/report`.
String? redirectFor(String location, UserRole role) {
  final allowed = tabsForRole(role).any((tab) => tab.owns(location));
  return allowed ? null : startTabFor(role).path;
}
