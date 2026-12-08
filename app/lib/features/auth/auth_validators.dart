/// Form validators for sign-in and Player Setup. Each returns an error
/// message, or null when the value is fine.
abstract final class AuthValidators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static const minPasswordLength = 8;
  static const maxNameLength = 80;
  static const minHeightCm = 100.0;
  static const maxHeightCm = 250.0;

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(v)) return 'Enter a valid email address.';
    return null;
  }

  /// Password rule for creating an account (Player Setup).
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password.';
    if (v.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters.';
    }
    return null;
  }

  /// Sign-in only checks that something was typed. The server decides
  /// whether it's right, so accounts created under an older or looser
  /// password rule can still sign in.
  static String? signInPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Enter your password.';
    return null;
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your name.';
    if (v.length > maxNameLength) {
      return 'Keep it under $maxNameLength characters.';
    }
    return null;
  }

  /// Height is optional; when given it must be a realistic number of cm.
  static String? heightCm(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final cm = double.tryParse(v);
    if (cm == null) return 'Enter your height in cm, e.g. 175.';
    if (cm < minHeightCm || cm > maxHeightCm) {
      return 'Height must be between ${minHeightCm.round()} and '
          '${maxHeightCm.round()} cm.';
    }
    return null;
  }

  /// Parses a height that already passed [heightCm]; null when empty.
  static double? parseHeight(String value) => double.tryParse(value.trim());
}
