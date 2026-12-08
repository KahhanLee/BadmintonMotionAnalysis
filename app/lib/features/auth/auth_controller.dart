import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/repositories.dart';

/// The signed-in player, or null when signed out.
final authControllerProvider = NotifierProvider<AuthController, PlayerProfile?>(
  AuthController.new,
);

class AuthController extends Notifier<PlayerProfile?> {
  AuthController([this._initial]);

  final PlayerProfile? _initial;

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  PlayerProfile? build() => _initial;

  /// Throws [AuthFailure] with a user-facing message.
  Future<void> signIn({required String email, required String password}) async {
    final profile = await _repo.signIn(email: email, password: password);
    if (ref.mounted) state = profile;
  }

  /// Throws [AuthFailure] with a user-facing message.
  Future<void> signUp(NewPlayer player) async {
    final profile = await _repo.signUp(player);
    if (ref.mounted) state = profile;
  }

  Future<void> signOut() async {
    await _repo.signOut();
    if (ref.mounted) state = null;
  }

  /// Applies [change] to the profile right away and saves it.
  Future<void> updateProfile(
    PlayerProfile Function(PlayerProfile current) change,
  ) async {
    final current = state;
    if (current == null) return;
    final updated = change(current);
    state = updated;
    await _repo.updateProfile(updated);
  }
}
