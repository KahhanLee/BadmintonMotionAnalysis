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

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => FixtureSessionRepository(),
);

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
