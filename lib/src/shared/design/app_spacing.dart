import 'package:flutter/painting.dart' show EdgeInsets;

/// The gap scale.
///
/// Short on purpose: every step must be usable, and adjacent steps must be
/// visibly different. A scale with both 12 and 14 is a scale nobody can
/// choose from memory.
///
/// These are *gaps*, so they scale with available width. Glyph sizes are
/// fixed and live in `AppSizes` — the two axes scale differently, which is
/// why the two categories are not merged.
abstract final class AppSpacing {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  /// Inside a card.
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  /// Between stacked list items.
  static const double listGap = md;

  /// The vertical rhythm of a scrolling screen.
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
}
