import 'package:flutter/material.dart' show TextTheme;

import './app_palette.dart';
import './app_typography.dart';

/// Maps our semantic type roles onto Flutter's `TextTheme` slots exactly once.
///
/// Widgets read `Theme.of(context).textTheme.<slot>`. That indirection is the
/// point: changing what "body" means is one edit here, not eighty call sites,
/// and it becomes impossible to end up with eleven different body sizes.
///
/// | Slot          | Role       | Used for                              |
/// |---------------|------------|---------------------------------------|
/// | `displayLarge`| numeralXl  | the biggest figure on a screen        |
/// | `displayMedium`| numeralLg | a section-level figure                |
/// | `titleLarge`  | title      | screen and sheet headings             |
/// | `bodyLarge`   | bodyStrong | habit names, emphasised values        |
/// | `bodyMedium`  | body       | running text, the default             |
/// | `labelLarge`  | label      | buttons, chips, row actions           |
/// | `bodySmall`   | data       | dates, counts, units                  |
/// | `labelSmall`  | sectionLabel | the quiet label above a group      |
abstract final class AppTextThemeMapping {
  /// Builds the theme's text styles, colouring each role from [palette].
  ///
  /// Colour is applied here rather than baked into `AppTextStyles` so a role
  /// stays valid in both modes and the type system keeps one source of truth.
  static TextTheme textThemeFor(AppPalette palette) => TextTheme(
    displayLarge: AppTextStyles.numeralXl.copyWith(color: palette.onSurface),
    displayMedium: AppTextStyles.numeralLg.copyWith(color: palette.onSurface),
    titleLarge: AppTextStyles.title.copyWith(color: palette.onSurface),
    bodyLarge: AppTextStyles.bodyStrong.copyWith(color: palette.onSurface),
    bodyMedium: AppTextStyles.body.copyWith(color: palette.onSurface),
    labelLarge: AppTextStyles.label.copyWith(color: palette.onSurface),
    bodySmall: AppTextStyles.data.copyWith(color: palette.onSurfaceMuted),
    labelSmall: AppTextStyles.sectionLabel.copyWith(
      color: palette.onSurfaceMuted,
    ),
  );
}
