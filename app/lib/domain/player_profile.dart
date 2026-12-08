import 'package:shuttlesense/domain/speed_unit.dart';
import 'package:shuttlesense/domain/user_role.dart';

enum Handedness {
  left('Left'),
  right('Right');

  const Handedness(this.label);

  final String label;
}

/// The signed-in player (plan §8 `users`, Supabase `public.profiles`).
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.handedness = Handedness.right,
    this.heightCm,
    this.speedUnit = SpeedUnit.kmh,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final Handedness handedness;

  /// Fallback scale for speed when court corners aren't calibrated.
  final double? heightCm;
  final SpeedUnit speedUnit;

  String get firstName {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Player';
    // "Coach Kenji" → "Kenji".
    if (parts.first.toLowerCase() == 'coach' && parts.length > 1) {
      return parts[1];
    }
    return parts.first;
  }

  PlayerProfile copyWith({
    String? displayName,
    UserRole? role,
    Handedness? handedness,
    double? heightCm,
    SpeedUnit? speedUnit,
  }) {
    return PlayerProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      handedness: handedness ?? this.handedness,
      heightCm: heightCm ?? this.heightCm,
      speedUnit: speedUnit ?? this.speedUnit,
    );
  }
}
