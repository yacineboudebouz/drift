import 'package:flutter/material.dart';

import '../design/design.dart';

/// A panel: a card, a sheet, a well.
///
/// Three tones, and nothing else — a fourth would be the beginning of a
/// shadow system nobody can reason about.
enum AppSurfaceTone {
  /// Rests on the background.
  base,

  /// Lifted one step: popovers, a focused input.
  elevated,

  /// Pressed into the background: empty cells, inset fields.
  sunken,
}

/// The only way a panel gets drawn in this app.
///
/// Material's `Card` carries its own elevation model, its own tinting and its
/// own idea of a corner radius, all of which leak its visual language. This does
/// the one thing the design asks for: a hairline boundary and a flat surface.
class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.tone = AppSurfaceTone.base,
    this.padding = AppSpacing.cardPadding,
    this.radius = AppRadii.lg,
    this.borderColor,
    this.onTap,
    this.fillColor,
  });

  final Widget child;
  final AppSurfaceTone tone;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final VoidCallback? onTap;

  /// Overrides the tone's fill — for a panel tinted by data rather than by
  /// role, such as a habit card carrying its habit's palest ramp step.
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color fill =
        fillColor ??
        switch (tone) {
          AppSurfaceTone.base => palette.surface,
          AppSurfaceTone.elevated => palette.surfaceElevated,
          AppSurfaceTone.sunken => palette.surfaceSunken,
        };
    final Color stroke = borderColor ?? palette.border;

    final Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: stroke, width: AppSizes.hairline),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) {
      return content;
    }

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      ),
    );
  }
}
