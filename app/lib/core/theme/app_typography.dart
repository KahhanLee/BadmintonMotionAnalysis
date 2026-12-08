import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';

/// Builds a style from the Stitch token format: size / line height in px.
TextStyle _token(
  double size,
  double lineHeight,
  double letterSpacing,
  FontWeight weight,
) {
  return TextStyle(
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: letterSpacing,
    fontWeight: weight,
  );
}

/// Material text theme mapped from the Stitch `fontSize` tokens.
///
/// All 15 slots are set so Material widgets (AppBar uses titleLarge,
/// TextField uses bodyLarge, dialogs use headlineSmall) never fall back to
/// Roboto. Slots marked "derived" have no Stitch token and sit between the
/// neighbouring tokens.
TextTheme appTextTheme(AppFonts fonts) {
  return TextTheme(
    displayLarge: fonts.heading(_token(40, 44, -0.5, FontWeight.w700)),
    displayMedium: fonts.heading(_token(32, 36, -0.25, FontWeight.w700)),
    // derived
    displaySmall: fonts.heading(_token(28, 34, -0.2, FontWeight.w700)),
    headlineLarge: fonts.heading(_token(24, 30, -0.2, FontWeight.w700)),
    headlineMedium: fonts.heading(_token(20, 26, -0.1, FontWeight.w600)),
    headlineSmall: fonts.heading(_token(18, 24, 0, FontWeight.w600)), // derived
    titleLarge: fonts.heading(_token(18, 24, 0, FontWeight.w600)), // derived
    titleMedium: fonts.heading(_token(16, 22, 0, FontWeight.w600)),
    titleSmall: fonts.heading(_token(14, 20, 0, FontWeight.w600)), // derived
    bodyLarge: fonts.body(_token(16, 24, 0, FontWeight.w400)), // derived
    bodyMedium: fonts.body(_token(14, 21, 0, FontWeight.w400)),
    bodySmall: fonts.body(_token(12, 18, 0.1, FontWeight.w400)),
    labelLarge: fonts.body(_token(14, 18, 0.1, FontWeight.w600)),
    labelMedium: fonts.body(_token(12, 16, 0.2, FontWeight.w600)), // derived
    labelSmall: fonts.body(_token(11, 14, 0.3, FontWeight.w600)),
  );
}

/// Monospaced styles for live numbers (Stitch `mono-*` tokens). Tabular
/// figures keep digits the same width so numbers don't jump around.
@immutable
class AppMonoStyles extends ThemeExtension<AppMonoStyles> {
  const AppMonoStyles({
    required this.large,
    required this.medium,
    required this.small,
  });

  factory AppMonoStyles.from(AppFonts fonts) {
    TextStyle mono(
      double size,
      double lineHeight,
      double spacing,
      FontWeight w,
    ) {
      return fonts
          .mono(_token(size, lineHeight, spacing, w))
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    }

    return AppMonoStyles(
      large: mono(24, 28, -0.5, FontWeight.w700),
      medium: mono(14, 18, 0, FontWeight.w600),
      small: mono(12, 16, 0, FontWeight.w500),
    );
  }

  /// `mono-lg`: big speed numbers on cards.
  final TextStyle large;

  /// `mono-md`.
  final TextStyle medium;

  /// `mono-sm`: FPS badge, timers, confidence.
  final TextStyle small;

  @override
  AppMonoStyles copyWith({
    TextStyle? large,
    TextStyle? medium,
    TextStyle? small,
  }) {
    return AppMonoStyles(
      large: large ?? this.large,
      medium: medium ?? this.medium,
      small: small ?? this.small,
    );
  }

  @override
  AppMonoStyles lerp(AppMonoStyles? other, double t) {
    if (other == null) return this;
    return AppMonoStyles(
      large: TextStyle.lerp(large, other.large, t) ?? large,
      medium: TextStyle.lerp(medium, other.medium, t) ?? medium,
      small: TextStyle.lerp(small, other.small, t) ?? small,
    );
  }
}
