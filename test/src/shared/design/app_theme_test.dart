import 'package:drift_app/src/shared/design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    test('dark is the default and reports dark brightness', () {
      final ThemeData theme = AppTheme.dark();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppPalette.dark.background);
    });

    test('light reports light brightness and uses bone paper', () {
      final ThemeData theme = AppTheme.light();
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, AppPalette.light.background);
    });

    test('the chrome is chromaless: primary is paper/ink, not a hue', () {
      // This is a design decision under test, not an implementation detail.
      // If someone later introduces a brand accent, this fails on purpose.
      expect(AppTheme.dark().colorScheme.primary, AppPalette.dark.onSurface);
      expect(AppTheme.dark().colorScheme.onPrimary, AppPalette.dark.background);
      expect(AppTheme.light().colorScheme.primary, AppPalette.light.onSurface);
      expect(AppTheme.light().colorScheme.onPrimary, AppPalette.light.background);
    });

    test('exposes the palette through a theme extension', () {
      final ThemeData theme = AppTheme.light();
      final AppPaletteExtension? extension = theme
          .extension<AppPaletteExtension>();
      expect(extension, isNotNull);
      expect(extension!.palette.brightness, Brightness.light);
      expect(extension.palette.background, AppPalette.light.background);
    });

    test('maps every hierarchy slot the app relies on', () {
      final TextTheme textTheme = AppTheme.dark().textTheme;
      expect(textTheme.displayLarge, isNotNull);
      expect(textTheme.displayMedium, isNotNull);
      expect(textTheme.titleLarge, isNotNull);
      expect(textTheme.bodyLarge, isNotNull);
      expect(textTheme.bodyMedium, isNotNull);
      expect(textTheme.labelLarge, isNotNull);
      expect(textTheme.bodySmall, isNotNull);
      expect(textTheme.labelSmall, isNotNull);

      expect(textTheme.displayLarge!.fontSize, AppTypeScale.numeralXl);
      expect(textTheme.bodyMedium!.fontSize, AppTypeScale.body);
      expect(textTheme.displayLarge!.color, AppPalette.dark.onSurface);
      expect(textTheme.bodySmall!.color, AppPalette.dark.onSurfaceMuted);
    });

    test('numerals are tabular so a count-up cannot jitter layout', () {
      for (final ThemeData theme in <ThemeData>[
        AppTheme.dark(),
        AppTheme.light(),
      ]) {
        final List<FontFeature>? features =
            theme.textTheme.displayLarge?.fontFeatures;
        expect(features, isNotNull);
        expect(
          features!.any(
            (FontFeature feature) =>
                feature.feature == 'tnum' && feature.value == 1,
          ),
          isTrue,
        );
      }
    });

    test('divider uses a one pixel hairline from the palette', () {
      final ThemeData theme = AppTheme.dark();
      expect(theme.dividerTheme.thickness, AppSizes.hairline);
      expect(theme.dividerTheme.color, AppPalette.dark.border);
    });
  });

  group('AppPalette.lerp', () {
    test('returns the endpoints untouched', () {
      expect(
        AppPalette.lerp(AppPalette.dark, AppPalette.light, 0).background,
        AppPalette.dark.background,
      );
      expect(
        AppPalette.lerp(AppPalette.dark, AppPalette.light, 1).background,
        AppPalette.light.background,
      );
    });

    test('meets in the middle without throwing', () {
      final AppPalette mid = AppPalette.lerp(
        AppPalette.dark,
        AppPalette.light,
        0.5,
      );
      final double darkLightness = Oklch.lightnessOf(AppPalette.dark.background);
      final double lightLightness = Oklch.lightnessOf(
        AppPalette.light.background,
      );
      final double midLightness = Oklch.lightnessOf(mid.background);

      expect(midLightness, greaterThan(darkLightness));
      expect(midLightness, lessThan(lightLightness));
    });
  });

  group('AppPaletteExtension', () {
    test('lerp interpolates the palette it carries', () {
      const AppPaletteExtension from = AppPaletteExtension(AppPalette.dark);
      const AppPaletteExtension to = AppPaletteExtension(AppPalette.light);

      final AppPaletteExtension half = from.lerp(to, 0.5);
      expect(half.palette.background, isNot(from.palette.background));
      expect(half.palette.background, isNot(to.palette.background));
    });

    test('copyWith without arguments preserves the palette', () {
      const AppPaletteExtension original = AppPaletteExtension(
        AppPalette.dark,
      );
      final AppPaletteExtension replaced = original.copyWith(
        palette: AppPalette.light,
      );
      expect(replaced.palette.brightness, Brightness.light);
      expect(
        identical(original.copyWith().palette, original.palette),
        isTrue,
        reason: 'copyWith() must keep the same palette instance',
      );
    });
  });

  group('AppMotion', () {
    testWidgets('honours reduced motion by collapsing to zero', (
      WidgetTester tester,
    ) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (BuildContext context) {
              resolved = AppMotion.effective(context, AppDurations.celebrate);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, Duration.zero);
    });

    testWidgets('returns the full duration when motion is allowed', (
      WidgetTester tester,
    ) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Builder(
            builder: (BuildContext context) {
              resolved = AppMotion.effective(context, AppDurations.base);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, AppDurations.base);
    });

    testWidgets('effectiveOr falls back to a cross-fade, not a snap', (
      WidgetTester tester,
    ) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (BuildContext context) {
              resolved = AppMotion.effectiveOr(
                context,
                AppDurations.celebrate,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, AppDurations.fast);
    });
  });
}
