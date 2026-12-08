import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/data/fake/fake_auth_repository.dart';
import 'package:shuttlesense/data/fake/fixture_session_repository.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/domain/speed_unit.dart';

/// S5 swaps these for Supabase implementations; nothing else changes.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);

/// One repository per signed-in user, so signing out and in as someone else
/// never shows the previous user's cached sessions (S1 review M7). Every
/// session provider below depends on this, so they all reset together.
final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  ref.watch(authControllerProvider.select((p) => p?.id));
  return FixtureSessionRepository();
});

/// All sessions, most recent first.
final sessionsProvider = FutureProvider<List<Session>>(
  (ref) => ref.watch(sessionRepositoryProvider).listSessions(),
);

final sessionByIdProvider = FutureProvider.family<Session?, String>(
  (ref, id) => ref.watch(sessionRepositoryProvider).sessionById(id),
);

/// The newest session, shown by the Report tab. Null when there is none.
final latestSessionProvider = FutureProvider<Session?>((ref) async {
  final sessions = await ref.watch(sessionsProvider.future);
  return sessions.isEmpty ? null : sessions.first;
});

/// The signed-in player's speed unit (km/h before sign-in).
final speedUnitProvider = Provider<SpeedUnit>(
  (ref) =>
      ref.watch(authControllerProvider.select((p) => p?.speedUnit)) ??
      SpeedUnit.kmh,
);
