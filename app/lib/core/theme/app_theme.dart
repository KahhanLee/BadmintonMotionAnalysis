import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_colors.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_typography.dart';

/// Light and dark Material 3 themes built from the Stitch design tokens.
abstract final class AppTheme {
  static ThemeData light(AppFonts fonts) =>
      _build(AppColors.lightScheme, AppExtraColors.light, fonts);

  static ThemeData dark(AppFonts fonts) =>
      _build(AppColors.darkScheme, AppExtraColors.dark, fonts);

  static ThemeData _build(
    ColorScheme scheme,
    AppExtraColors extra,
    AppFonts fonts,
  ) {
    final textTheme = appTextTheme(fonts);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [extra, AppMonoStyles.from(fonts)],
      navigationBarTheme: _navigationBarTheme(scheme, extra, textTheme),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gutterLg,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  /// Stitch bottom bar: white bar, green icon + label and a pale pill on the
  /// active tab, grey for the rest.
  static NavigationBarThemeData _navigationBarTheme(
    ColorScheme scheme,
    AppExtraColors extra,
    TextTheme textTheme,
  ) {
    Color colorFor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? scheme.primary
        : scheme.onSurfaceVariant;

    return NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: extra.surfaceVariant,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => textTheme.labelSmall?.copyWith(color: colorFor(states)),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(size: 20, color: colorFor(states)),
      ),
    );
  }
}

/// Shortcuts for the ShuttleSense theme extensions.
extension AppThemeContext on BuildContext {
  AppExtraColors get extraColors =>
      Theme.of(this).extension<AppExtraColors>() ?? AppExtraColors.light;

  AppMonoStyles get monoStyles =>
      Theme.of(this).extension<AppMonoStyles>() ??
      AppMonoStyles.from(AppFonts.system);
}
