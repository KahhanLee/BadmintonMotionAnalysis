import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';

/// The signed-in user's role, or null when signed out.
///
/// Uses `select` so only a role change (not e.g. a speed-unit edit) rebuilds
/// the router (S0 review note for S5).
final currentRoleProvider = Provider<UserRole?>(
  (ref) => ref.watch(authControllerProvider.select((p) => p?.role)),
);
