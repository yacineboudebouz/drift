/// Fixed dimensions: things that should be the same *physical* size on every
/// screen.
///
/// Glyphs never scale with width. A 24px icon is 24px on a phone and on a
/// tablet — only gaps (see `AppSpacing`) and corner rounding scale.
abstract final class AppSizes {
  /// Minimum touch target, per platform accessibility guidance.
  static const double tapTarget = 48;

  /// Standard height of a button or a text field.
  static const double controlHeight = 44;

  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 28;

  /// The icon bubble on a habit card.
  static const double iconHabit = 22;

  /// The day cell — the signature element. 20x20 with a 4px gap means a
  /// 31-day column fits a 360dp screen without horizontal scrolling.
  static const double dayCell = 20;
  static const double dayCellGap = 4;

  /// One pixel. Borders are seams, not strokes.
  static const double hairline = 1;

  /// A border that must read as a boundary.
  static const double borderStrong = 1.5;

  /// Inset depth applied on press. The only surviving piece of neumorphism:
  /// it describes a *state*, never a surface.
  static const double pressInset = 2;

  /// Numerals are tabular, so the widest case can be reserved and a counting
  /// animation cannot jitter the layout.
  static const double numeralMinWidth = 56;
}
