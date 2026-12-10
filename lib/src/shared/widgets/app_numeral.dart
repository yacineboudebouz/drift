import 'package:flutter/material.dart';

import '../design/design.dart';

/// A display figure — a streak, a score, a count.
///
/// The number is the point, so the number gets the wide heavy face and tabular
/// figures (a counting animation cannot jitter the layout). An optional unit
/// rides beside it in the mono data style, which is what gives the app its
/// counter-panel feel without decorating anything else.
class AppNumeral extends StatelessWidget {
  const AppNumeral({
    super.key,
    required this.value,
    this.unit,
    this.scale = AppNumeralScale.lg,
    this.color,
  });

  final String value;

  /// Rendered small and muted, beside the figure.
  final String? unit;

  final AppNumeralScale scale;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppPalette palette = context.palette;
    final TextStyle style = (scale == AppNumeralScale.xl
            ? text.displayLarge
            : text.displayMedium)
        ?.copyWith(color: color ?? palette.onSurface) ??
        const TextStyle();

    return Semantics(
      // Announced as one string, so a screen reader says "12 day streak"
      // rather than reading a number and then a stray unit.
      label: unit == null ? value : '$value $unit',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Text(value, style: style),
          if (unit != null) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                unit!,
                style: text.labelSmall?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The two figure sizes the app actually uses.
enum AppNumeralScale {
  /// Section figures: a streak on a card.
  lg,

  /// Hero figures: the headline number on a screen.
  xl,
}
