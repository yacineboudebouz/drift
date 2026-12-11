import 'package:flutter/material.dart';

import './app_habit_color.dart';
import './app_palette.dart';
import './app_radius.dart';
import './app_size.dart';
import './app_text_theme_mapping.dart';
import './app_typography.dart';

/// Exposes [AppPalette] through the theme, so widgets read roles from the
/// theme and never from a raw constant.
class AppPaletteExtension extends ThemeExtension<AppPaletteExtension> {
  const AppPaletteExtension(this.palette);

  final AppPalette palette;

  @override
  AppPaletteExtension copyWith({AppPalette? palette}) =>
      AppPaletteExtension(palette ?? this.palette);

  @override
  AppPaletteExtension lerp(ThemeExtension<AppPaletteExtension>? other, double t) {
    if (other is! AppPaletteExtension) {
      return this;
    }
    return AppPaletteExtension(AppPalette.lerp(palette, other.palette, t));
  }
}

/// Builds the app's two themes and hands tokens back to widgets.
///
/// Material is kept only for scaffolding, routing, date/time pickers and
/// accessibility plumbing. Its components are not used for the six primitives
/// (`AppButton`, `AppSurface`, `AppDayCell`, `AppNumeral`, `AppPill`,
/// `AppSheet`) because they would drag Material's own visual language in with
/// them.
abstract final class AppTheme {
  /// Punch Card, dark. The default.
  static ThemeData dark() => build(AppPalette.dark);

  /// Punch Card, bone paper.
  static ThemeData light() => build(AppPalette.light);

  /// Builds a [ThemeData] from a palette.
  static ThemeData build(AppPalette palette) {
    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: colorSchemeFor(palette),
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.surface,
      textTheme: AppTextThemeMapping.textThemeFor(palette),
      extensions: <ThemeExtension<AppPaletteExtension>>[
        AppPaletteExtension(palette),
      ],
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x00000000),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: AppSizes.hairline,
        space: AppSizes.hairline,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        surfaceTintColor: const Color(0x00000000),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTextStyles.title.copyWith(color: palette.onSurface),
        iconTheme: IconThemeData(color: palette.onSurface, size: AppSizes.iconLg),
      ),
      iconTheme: IconThemeData(
        color: palette.onSurfaceMuted,
        size: AppSizes.iconLg,
      ),
      // Paper/ink, so a platform switch does not arrive in Material's colours.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? palette.background
              : palette.onSurfaceMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? palette.onSurface
              : palette.surfaceSunken,
        ),
        trackOutlineColor: WidgetStateProperty.all(palette.border),
      ),
      // The time picker is the one Material dialog worth keeping: the dial is a good
      // input for a time. It is themed rather than replaced so it stops looking
      // borrowed.
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.surfaceElevated,
        dialBackgroundColor: palette.surfaceSunken,
        dialHandColor: palette.onSurface,
        dialTextColor: palette.onSurface,
        hourMinuteColor: palette.surfaceSunken,
        hourMinuteTextColor: palette.onSurface,
        entryModeIconColor: palette.onSurfaceMuted,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
      ),
    );
  }

  /// The Material colour scheme, derived so that Material widgets that survive
  /// into the app still obey the design.
  ///
  /// `primary` is deliberately paper/ink rather than a hue: the chrome is
  /// chromaless, so a Material button inherits the contract for free instead of
  /// introducing the brand accent we decided not to have.
  static ColorScheme colorSchemeFor(AppPalette palette) {
    final bool isDark = palette.brightness == Brightness.dark;
    return ColorScheme(
      brightness: palette.brightness,
      primary: palette.onSurface,
      onPrimary: palette.background,
      secondary: palette.onSurfaceMuted,
      onSecondary: palette.background,
      error: palette.danger,
      onError: palette.onDanger,
      surface: palette.surface,
      onSurface: palette.onSurface,
      onSurfaceVariant: palette.onSurfaceMuted,
      surfaceContainerHighest: palette.surfaceElevated,
      surfaceTint: const Color(0x00000000),
      outline: palette.borderStrong,
      outlineVariant: palette.border,
      shadow: const Color(0xFF000000),
      scrim: palette.scrim,
      inverseSurface: isDark ? palette.onSurface : palette.surfaceSunken,
      onInverseSurface: isDark ? palette.background : palette.onSurface,
      inversePrimary: isDark ? palette.background : palette.onSurface,
    );
  }
}

/// Token access from a widget.
///
/// Read `context.palette` rather than importing a palette constant: it resolves
/// to whichever mode is actually on screen, including during a theme
/// transition.
extension AppThemeAccess on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPaletteExtension>()?.palette ??
      AppPalette.of(Theme.of(this).brightness);

  /// The habit ramp for [hue] in the current mode.
  HabitColorRamp habitRampFor(double hue) => HabitColorRamp.generate(
    hue: hue,
    brightness: palette.brightness,
  );
}
