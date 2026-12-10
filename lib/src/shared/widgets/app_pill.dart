import 'package:flutter/material.dart';

import '../design/design.dart';

/// What a pill means, not what it looks like.
enum AppPillTone {
  /// A filter or a neutral label.
  neutral,

  /// The habit's own colour — a status that belongs to the thing it describes.
  accent,

  /// Something went wrong, or a limit was crossed.
  danger,
}

/// A small rounded label, and the app's only segmented-control shape.
///
/// Selected pills invert to paper/ink rather than taking on a brand colour,
/// because the chrome is chromaless: colour in this app means data.
class AppPill extends StatelessWidget {
  const AppPill({
    super.key,
    required this.label,
    this.tone = AppPillTone.neutral,
    this.isSelected = false,
    this.hue,
    this.onTap,
    this.trailingCount,
  });

  final String label;
  final AppPillTone tone;
  final bool isSelected;

  /// Required for [AppPillTone.accent].
  final double? hue;

  final VoidCallback? onTap;

  /// A count shown inside the pill, as in `All 4`.
  final int? trailingCount;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Color? accentFill = hue == null
        ? null
        : context.habitRampFor(hue!).accent;

    final Color background = switch (tone) {
      AppPillTone.accent => accentFill ?? palette.surfaceElevated,
      AppPillTone.danger => palette.danger,
      AppPillTone.neutral =>
        isSelected ? palette.onSurface : const Color(0x00000000),
    };

    final Color foreground = switch (tone) {
      AppPillTone.accent || AppPillTone.danger => palette.background,
      AppPillTone.neutral =>
        isSelected ? palette.background : palette.onSurfaceMuted,
    };

    final Color stroke = switch (tone) {
      AppPillTone.neutral =>
        isSelected ? const Color(0x00000000) : palette.border,
      _ => const Color(0x00000000),
    };

    final Widget body = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.pillAll,
        border: Border.all(color: stroke, width: AppSizes.hairline),
      ),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(text: label),
            if (trailingCount != null)
              TextSpan(
                text: ' ${trailingCount!}',
                style: TextStyle(
                  color: foreground.withValues(alpha: 0.55),
                ),
              ),
          ],
        ),
        style: text.labelLarge?.copyWith(color: foreground),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    if (onTap == null) {
      return body;
    }
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: body,
      ),
    );
  }
}
