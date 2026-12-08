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

  /// Applies [change] to the profile right away (optimistic) and saves it.
  /// If saving fails the previous profile is restored and this returns
  /// false, so the UI never shows a value that wasn't saved (review M8).
  Future<bool> updateProfile(
    PlayerProfile Function(PlayerProfile current) change,
  ) async {
    final current = state;
    if (current == null) return false;
    state = change(current);
    try {
      await _repo.updateProfile(state ?? current);
      return true;
    } on Exception {
      if (ref.mounted) state = current;
      return false;
    }
  }
}
