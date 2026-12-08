import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/domain/user_role.dart';

/// The same five accounts as the Supabase dev project
/// (docs/supabase-setup.md), so S1 and S5 behave alike.
const fakeTestAccounts = <PlayerProfile>[
  PlayerProfile(
    id: 'test-maya',
    email: 'maya.beginner@example.com',
    displayName: 'Maya Lim',
    role: UserRole.beginner,
    heightCm: 160,
  ),
  PlayerProfile(
    id: 'test-marcus',
    email: 'marcus.club@example.com',
    displayName: 'Marcus Tan',
    role: UserRole.club,
    heightCm: 178,
  ),
  PlayerProfile(
    id: 'test-weiming',
    email: 'weiming.club@example.com',
    displayName: 'Wei Ming Lim',
    role: UserRole.club,
    heightCm: 173,
  ),
  PlayerProfile(
    id: 'test-aisyah',
    email: 'aisyah.club@example.com',
    displayName: 'Aisyah Liyana',
    role: UserRole.club,
    handedness: Handedness.left,
    heightCm: 165,
  ),
  PlayerProfile(
    id: 'test-kenji',
    email: 'kenji.coach@example.com',
    displayName: 'Coach Kenji',
    role: UserRole.coach,
    heightCm: 175,
  ),
];

/// In-memory auth for S1. Any non-empty password signs in to a known
/// account; it never stores or checks real passwords.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({List<PlayerProfile> accounts = fakeTestAccounts})
    : _accounts = {for (final a in accounts) a.email: a};

  final Map<String, PlayerProfile> _accounts;
  int _nextId = 1;

  static const _latency = Duration(milliseconds: 300);

  @override
  Future<PlayerProfile> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_latency);
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || password.isEmpty) {
      throw const AuthFailure('Wrong email or password.');
    }
    return account;
  }

  @override
  Future<PlayerProfile> signUp(NewPlayer player) async {
    await Future<void>.delayed(_latency);
    final email = player.email.trim().toLowerCase();
    if (_accounts.containsKey(email)) {
      throw const AuthFailure('An account with this email already exists.');
    }
    final profile = PlayerProfile(
      id: 'local-${_nextId++}',
      email: email,
      displayName: player.displayName.trim(),
      role: player.role,
      handedness: player.handedness,
      heightCm: player.heightCm,
    );
    _accounts[email] = profile;
    return profile;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    // Same response whether or not the email exists, so the screen can't be
    // used to find out who has an account.
    await Future<void>.delayed(_latency);
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<PlayerProfile> updateProfile(PlayerProfile profile) async {
    _accounts[profile.email] = profile;
    return profile;
  }
}
