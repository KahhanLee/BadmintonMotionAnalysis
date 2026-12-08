import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/user_role.dart';

/// The signed-in user's role. Until auth exists (phase S5) it is held in
/// memory and can be switched from the dev role switcher.
final currentRoleProvider = NotifierProvider<CurrentRoleNotifier, UserRole>(
  CurrentRoleNotifier.new,
);

class CurrentRoleNotifier extends Notifier<UserRole> {
  CurrentRoleNotifier([this._initialRole = UserRole.club]);

  final UserRole _initialRole;

  @override
  UserRole build() => _initialRole;

  void select(UserRole role) => state = role;
}
