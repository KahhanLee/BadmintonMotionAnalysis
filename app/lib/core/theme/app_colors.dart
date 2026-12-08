import 'package:material_ui/material_ui.dart';

/// Colour tokens copied from the Stitch Tailwind config
/// (`design/stitch_shuttlesense_ai/*/code.html`). Plan §2.2.
abstract final class AppColors {
  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF005139),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF0F6B4E),
    onPrimaryContainer: Color(0xFF97E8C4),
    secondary: Color(0xFFAC3500),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFC6B37),
    onSecondaryContainer: Color(0xFF5D1900),
    tertiary: Color(0xFF75312E),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF924844),
    onTertiaryContainer: Color(0xFFFFCCC8),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFF7FAF6),
    onSurface: Color(0xFF181D1A),
    surfaceDim: Color(0xFFD7DBD7),
    surfaceBright: Color(0xFFF7FAF6),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF1F5F0),
    surfaceContainer: Color(0xFFEBEFEA),
    surfaceContainerHigh: Color(0xFFE5E9E5),
    surfaceContainerHighest: Color(0xFFE0E3DF),
    onSurfaceVariant: Color(0xFF3F4943),
    outline: Color(0xFF6F7A73),
    outlineVariant: Color(0xFFBEC9C1),
    inverseSurface: Color(0xFF2D312F),
    onInverseSurface: Color(0xFFEEF2ED),
    inversePrimary: Color(0xFF86D7B3),
  );

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF86D7B3),
    onPrimary: Color(0xFF003827),
    primaryContainer: Color(0xFF0F6B4E),
    onPrimaryContainer: Color(0xFF97E8C4),
    secondary: Color(0xFFFFB59D),
    onSecondary: Color(0xFF5D1800),
    secondaryContainer: Color(0xFFB03600),
    onSecondaryContainer: Color(0xFFFFD3C5),
    tertiary: Color(0xFFFFB3AE),
    onTertiary: Color(0xFF581C1A),
    tertiaryContainer: Color(0xFF924844),
    onTertiaryContainer: Color(0xFFFFCCC8),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF101412),
    onSurface: Color(0xFFE0E3DF),
    surfaceDim: Color(0xFF101412),
    surfaceBright: Color(0xFF363A37),
    surfaceContainerLowest: Color(0xFF0B0F0D),
    surfaceContainerLow: Color(0xFF181D1A),
    surfaceContainer: Color(0xFF1C211E),
    surfaceContainerHigh: Color(0xFF272B28),
    surfaceContainerHighest: Color(0xFF313633),
    onSurfaceVariant: Color(0xFFBEC9C1),
    outline: Color(0xFF88938C),
    outlineVariant: Color(0xFF3F4943),
    inverseSurface: Color(0xFFE0E3DF),
    onInverseSurface: Color(0xFF2D312F),
    inversePrimary: Color(0xFF106B4E),
  );
}

/// Stitch tokens that Material's [ColorScheme] has no slot for.
@immutable
class AppExtraColors extends ThemeExtension<AppExtraColors> {
  const AppExtraColors({
    required this.accent,
    required this.success,
    required this.warning,
    required this.surfaceVariant,
  });

  /// Speed numbers, record button, smash highlights.
  final Color accent;

  /// "Calibrated", "Framing Optimal", "120 FPS verified".
  final Color success;

  /// The EST. badge on estimated speeds.
  final Color warning;

  /// Stitch `surface-variant`: chips and the active tab pill.
  final Color surfaceVariant;

  static const light = AppExtraColors(
    accent: Color(0xFFE85D2A),
    success: Color(0xFF106B4E),
    warning: Color(0xFFD97706),
    surfaceVariant: Color(0xFFDAE5DD),
  );

  /// Stitch defines no dark success colour; #106B4E is too dark on the dark
  /// surface, so the dark primary green is used instead.
  static const dark = AppExtraColors(
    accent: Color(0xFFE85D2A),
    success: Color(0xFF86D7B3),
    warning: Color(0xFFD97706),
    surfaceVariant: Color(0xFF3F4943),
  );

  @override
  AppExtraColors copyWith({
    Color? accent,
    Color? success,
    Color? warning,
    Color? surfaceVariant,
  }) {
    return AppExtraColors(
      accent: accent ?? this.accent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
    );
  }

  @override
  AppExtraColors lerp(AppExtraColors? other, double t) {
    if (other == null) return this;
    return AppExtraColors(
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      surfaceVariant:
          Color.lerp(surfaceVariant, other.surfaceVariant, t) ?? surfaceVariant,
    );
  }
}
