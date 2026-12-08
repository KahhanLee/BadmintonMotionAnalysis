import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/user_role.dart';

/// A sign-in or sign-up failure with a message safe to show the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => 'AuthFailure: $message';
}

/// Answers from the Player Setup form.
class NewPlayer {
  const NewPlayer({
    required this.email,
    required this.password,
    required this.displayName,
    required this.handedness,
    required this.role,
    this.heightCm,
  });

  final String email;
  final String password;
  final String displayName;
  final Handedness handedness;
  final UserRole role;
  final double? heightCm;
}

/// Accounts and profiles. S1: in-memory fake. S5: Supabase Auth +
/// `public.profiles`.
abstract interface class AuthRepository {
  /// Throws [AuthFailure] for wrong credentials.
  Future<PlayerProfile> signIn({
    required String email,
    required String password,
  });

  /// Throws [AuthFailure] if the email is already registered.
  Future<PlayerProfile> signUp(NewPlayer player);

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  Future<PlayerProfile> updateProfile(PlayerProfile profile);
}

/// Recorded and uploaded sessions. S1: fixtures. S5: Supabase tables.
abstract interface class SessionRepository {
  /// Most recent first.
  Future<List<Session>> listSessions();

  Future<Session?> sessionById(String id);

  Future<void> saveSession(Session session);
}
