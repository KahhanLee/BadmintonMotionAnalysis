import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/domain/session.dart';

/// Sessions from fixtures, plus any saved during this app run.
class FixtureSessionRepository implements SessionRepository {
  FixtureSessionRepository([List<Session>? initial])
    : _sessions = [...(initial ?? FixtureSessions.all)];

  final List<Session> _sessions;

  @override
  Future<List<Session>> listSessions() async {
    final sorted = [..._sessions]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return List.unmodifiable(sorted);
  }

  @override
  Future<Session?> sessionById(String id) async {
    for (final s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<void> saveSession(Session session) async {
    _sessions.removeWhere((s) => s.id == session.id);
    _sessions.add(session);
  }
}
