import 'dart:ui' show Brightness, Color;

/// The colour contract for the app.
///
/// Roles are named by **what they do**, never by appearance — `onSurface`
/// survives a rebrand or a dark mode, `greyLight` does not.
///
/// Habit colours carry the product's saturation (see [HabitColorRamp]); the
/// chrome stays near-neutral. The one exception is [accent], a brand blue
/// rationed to two chrome moments — the selected day and the create
/// button — that marks "you are here / make something" rather than
/// decorating. [primary] in the colour scheme is still paper/ink: accent
/// is a palette role, not a flood fill.
abstract class AppPalette {
  const AppPalette();

  /// The default palette. Punch Card is dark-first.
  static const AppPalette dark = DarkPalette();

  /// The bone-paper light palette.
  static const AppPalette light = LightPalette();

  /// Resolves the palette for a [Brightness].
  static AppPalette of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// Interpolates every role, so a theme transition cross-fades instead of
  /// snapping. Used by `AppPaletteExtension.lerp`.
  static AppPalette lerp(AppPalette a, AppPalette b, double t) {
    if (identical(a, b) || t <= 0) {
      return a;
    }
    if (t >= 1) {
      return b;
    }
    return _LerpedPalette(
      brightness: t < 0.5 ? a.brightness : b.brightness,
      background: _mix(a.background, b.background, t),
      surface: _mix(a.surface, b.surface, t),
      surfaceElevated: _mix(a.surfaceElevated, b.surfaceElevated, t),
      surfaceSunken: _mix(a.surfaceSunken, b.surfaceSunken, t),
      onSurface: _mix(a.onSurface, b.onSurface, t),
      onSurfaceMuted: _mix(a.onSurfaceMuted, b.onSurfaceMuted, t),
      onSurfaceDisabled: _mix(a.onSurfaceDisabled, b.onSurfaceDisabled, t),
      border: _mix(a.border, b.border, t),
      borderStrong: _mix(a.borderStrong, b.borderStrong, t),
      focusRing: _mix(a.focusRing, b.focusRing, t),
      accent: _mix(a.accent, b.accent, t),
      onAccent: _mix(a.onAccent, b.onAccent, t),
      success: _mix(a.success, b.success, t),
      onSuccess: _mix(a.onSuccess, b.onSuccess, t),
      danger: _mix(a.danger, b.danger, t),
      onDanger: _mix(a.onDanger, b.onDanger, t),
      warning: _mix(a.warning, b.warning, t),
      onWarning: _mix(a.onWarning, b.onWarning, t),
      scrim: _mix(a.scrim, b.scrim, t),
    );
  }

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? b;

  /// The mode this palette describes.
  Brightness get brightness;

  /// The app canvas, behind everything.
  Color get background;

  /// Cards, panels, sheets resting on [background].
  Color get surface;

  /// A [surface] lifted one step — popovers, focused inputs, hovered rows.
  Color get surfaceElevated;

  /// A well pressed *into* the background — empty heat cells, inset fields.
  Color get surfaceSunken;

  /// Primary text and glyphs.
  Color get onSurface;

  /// Secondary text: metadata, captions, eyebrows.
  Color get onSurfaceMuted;

  /// Text and glyphs that are present but not actionable.
  Color get onSurfaceDisabled;

  /// Hairlines. One pixel, always.
  Color get border;

  /// A border that must read as a boundary, not a seam.
  Color get borderStrong;

  /// Keyboard focus and active selection outline.
  Color get focusRing;

  /// The brand accent, rationed to the selected day and the create button.
  Color get accent;

  /// Content on [accent].
  Color get onAccent;

  /// A completed day's green — for the button that says "done" in words.
  /// Habit colours still own completion everywhere else; this is reserved
  /// for that one action so green never becomes a second habit palette.
  Color get success;

  /// Content on [success].
  Color get onSuccess;

  /// Destructive actions and irreversible confirmations.
  Color get danger;

  /// Content on [danger].
  Color get onDanger;

  /// Reversible caution — approaching a limit, a slip that is undoable.
  Color get onWarning;

  /// Caution surfaces.
  Color get warning;

  /// Modal and sheet backdrop.
  Color get scrim;
}

/// Punch Card, dark. Deep warm graphite — never pure black, so surfaces can
/// still descend below [background] into [surfaceSunken].
final class DarkPalette extends AppPalette {
  const DarkPalette();

  @override
  Brightness get brightness => Brightness.dark;

  @override
  Color get background => const Color(0xFF0E1013);

  @override
  Color get surface => const Color(0xFF14171B);

  @override
  Color get surfaceElevated => const Color(0xFF1B1F25);

  @override
  Color get surfaceSunken => const Color(0xFF0A0C0E);

  @override
  Color get onSurface => const Color(0xFFECEEF1);

  @override
  Color get onSurfaceMuted => const Color(0xFF9BA3AD);

  @override
  Color get onSurfaceDisabled => const Color(0xFF5A6068);

  @override
  Color get border => const Color(0xFF232830);

  @override
  Color get borderStrong => const Color(0xFF333A44);

  @override
  Color get focusRing => const Color(0xFFECEEF1);

  @override
  Color get accent => const Color(0xFF7FB3FF);

  @override
  Color get onAccent => const Color(0xFF0B1E3A);

  @override
  Color get success => const Color(0xFF35C484);

  @override
  Color get onSuccess => const Color(0xFF052E1C);

  @override
  Color get danger => const Color(0xFFE5484D);

  @override
  Color get onDanger => const Color(0xFF16090A);

  @override
  Color get warning => const Color(0xFFE0A11B);

  @override
  Color get onWarning => const Color(0xFF1A1204);

  @override
  Color get scrim => const Color(0xCC000000);
}

/// Punch Card, light. Warm cream paper — the reference app's ground, so
/// tinted habit cards read as objects sitting on the page.
///
/// The warning surfaces (score pill, wordmark disc) are this palette's amber
/// at reduced strength over the cream; see the widgets that use them.
final class LightPalette extends AppPalette {
  const LightPalette();

  @override
  Brightness get brightness => Brightness.light;

  @override
  Color get background => const Color(0xFFFAF3E0);

  @override
  Color get surface => const Color(0xFFFFFFFF);

  @override
  Color get surfaceElevated => const Color(0xFFFFFFFF);

  @override
  Color get surfaceSunken => const Color(0xFFEFE6CF);

  @override
  Color get onSurface => const Color(0xFF0D0F11);

  @override
  Color get onSurfaceMuted => const Color(0xFF6F6455);

  @override
  Color get onSurfaceDisabled => const Color(0xFFA99E86);

  @override
  Color get border => const Color(0xFFE6DCC2);

  @override
  Color get borderStrong => const Color(0xFFD8C7A2);

  @override
  Color get focusRing => const Color(0xFF0D0F11);

  @override
  Color get accent => const Color(0xFF2456D8);

  @override
  Color get onAccent => const Color(0xFFFFFFFF);

  @override
  Color get success => const Color(0xFF0E7C4F);

  @override
  Color get onSuccess => const Color(0xFFFFFFFF);

  @override
  Color get danger => const Color(0xFFCE2C31);

  @override
  Color get onDanger => const Color(0xFFFFFFFF);

  @override
  Color get warning => const Color(0xFFB87A08);

  @override
  Color get onWarning => const Color(0xFFFFFFFF);

  @override
  Color get scrim => const Color(0x66000000);
}

/// The product of [AppPalette.lerp]. Exists only so interpolation has a home;
/// widgets never see it, since they read roles from the theme.
final class _LerpedPalette extends AppPalette {
  const _LerpedPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSunken,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.onSurfaceDisabled,
    required this.border,
    required this.borderStrong,
    required this.focusRing,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.onSuccess,
    required this.danger,
    required this.onDanger,
    required this.warning,
    required this.onWarning,
    required this.scrim,
  });

  @override
  final Brightness brightness;
  @override
  final Color background;
  @override
  final Color surface;
  @override
  final Color surfaceElevated;
  @override
  final Color surfaceSunken;
  @override
  final Color onSurface;
  @override
  final Color onSurfaceMuted;
  @override
  final Color onSurfaceDisabled;
  @override
  final Color border;
  @override
  final Color borderStrong;
  @override
  final Color focusRing;
  @override
  final Color accent;
  @override
  final Color onAccent;
  @override
  final Color success;
  @override
  final Color onSuccess;
  @override
  final Color danger;
  @override
  final Color onDanger;
  @override
  final Color warning;
  @override
  final Color onWarning;
  @override
  final Color scrim;
}
