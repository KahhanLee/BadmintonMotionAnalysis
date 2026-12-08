import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_colors.dart';
import 'package:shuttlesense/core/theme/app_fonts.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/core/theme/app_typography.dart';

TextStyle _tagHeading(TextStyle s) => s.copyWith(fontFamily: 'heading');

TextStyle _tagBody(TextStyle s) => s.copyWith(fontFamily: 'body');

void main() {
  group('AppTheme.light', () {
    final theme = AppTheme.light(AppFonts.system);

    test('uses the Stitch light tokens', () {
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, const Color(0xFF005139));
      expect(theme.colorScheme.secondary, const Color(0xFFAC3500));
      expect(theme.colorScheme.surface, const Color(0xFFF7FAF6));
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF7FAF6));
    });

    test('registers the extra colours and mono styles', () {
      expect(theme.extension<AppExtraColors>(), AppExtraColors.light);
      expect(theme.extension<AppMonoStyles>(), isNotNull);
    });

    test('sets all 15 text styles so no widget falls back to Roboto', () {
      final t = appTextTheme(AppFonts.system);
      final slots = {
        'displayLarge': t.displayLarge,
        'displayMedium': t.displayMedium,
        'displaySmall': t.displaySmall,
        'headlineLarge': t.headlineLarge,
        'headlineMedium': t.headlineMedium,
        'headlineSmall': t.headlineSmall,
        'titleLarge': t.titleLarge,
        'titleMedium': t.titleMedium,
        'titleSmall': t.titleSmall,
        'bodyLarge': t.bodyLarge,
        'bodyMedium': t.bodyMedium,
        'bodySmall': t.bodySmall,
        'labelLarge': t.labelLarge,
        'labelMedium': t.labelMedium,
        'labelSmall': t.labelSmall,
      };
      slots.forEach((name, style) {
        expect(style?.fontSize, isNotNull, reason: name);
      });
    });

    test('heading and body slots use the matching font applier', () {
      String? fam(TextStyle s) => s.fontFamily;
      const tagged = AppFonts(
        heading: _tagHeading,
        body: _tagBody,
        mono: _tagBody,
      );
      final t = appTextTheme(tagged);
      expect(fam(t.titleLarge!), 'heading');
      expect(fam(t.headlineSmall!), 'heading');
      expect(fam(t.bodyLarge!), 'body');
      expect(fam(t.labelMedium!), 'body');
    });

    test('maps headline-lg to 24px bold', () {
      final style = theme.textTheme.headlineLarge;
      expect(style?.fontSize, 24);
      expect(style?.fontWeight, FontWeight.w700);
    });
  });

  group('AppTheme.dark', () {
    final theme = AppTheme.dark(AppFonts.system);

    test('uses the Stitch dark tokens', () {
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, const Color(0xFF86D7B3));
      expect(theme.colorScheme.surface, const Color(0xFF101412));
    });

    test('keeps the EST. warning colour', () {
      expect(
        theme.extension<AppExtraColors>()?.warning,
        const Color(0xFFD97706),
      );
    });
  });

  group('AppMonoStyles', () {
    test('uses tabular figures so live numbers do not jump', () {
      final mono = AppMonoStyles.from(AppFonts.system);
      for (final style in [mono.large, mono.medium, mono.small]) {
        expect(
          style.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
    });

    test('lerp at 0 and 1 returns the end styles', () {
      final a = AppMonoStyles.from(AppFonts.system);
      final b = a.copyWith(large: a.large.copyWith(fontSize: 40));
      expect(a.lerp(b, 0).large.fontSize, 24);
      expect(a.lerp(b, 1).large.fontSize, 40);
    });
  });

  group('AppExtraColors', () {
    test('lerp at 1 returns the other colours', () {
      final result = AppExtraColors.light.lerp(AppExtraColors.dark, 1);
      expect(result.success, AppExtraColors.dark.success);
      expect(result.surfaceVariant, AppExtraColors.dark.surfaceVariant);
    });

    test('copyWith replaces only the given colour', () {
      final result = AppExtraColors.light.copyWith(accent: Colors.black);
      expect(result.accent, Colors.black);
      expect(result.warning, AppExtraColors.light.warning);
    });
  });
}
