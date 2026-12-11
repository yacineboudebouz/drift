import 'package:flutter/material.dart';

import '../design/design.dart';

/// What a button is for.
enum AppButtonTone {
  /// Paper/ink. The default and the only fill most screens need.
  primary,

  /// Destructive. Filled with `danger`, never merely outlined — an irreversible
  /// action should not look like a secondary one.
  danger,

  /// Secondary. Bordered and transparent, so it recedes next to a filled button.
  ghost,

  /// The brand accent. For the one action the screen exists for — the share
  /// button, the create button — never for decoration.
  accent,

  /// The completed green. For the button that marks a day done, in words.
  success,
}

/// The app's action control.
///
/// Filled with paper/ink rather than a hue, because the chrome is chromaless and
/// a coloured call to action would compete with the habit colours underneath it.
/// Disabled is a designed state, not a greyed-out afterthought.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isBusy = false,
    this.expand = true,
    this.icon,
    this.tone = AppButtonTone.primary,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Shows progress in place and blocks the second tap.
  final bool isBusy;

  final bool expand;
  final IconData? icon;
  final AppButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool enabled = onPressed != null && !isBusy;

    final Color background = !enabled
        ? palette.surfaceSunken
        : switch (tone) {
            AppButtonTone.primary => palette.onSurface,
            AppButtonTone.danger => palette.danger,
            AppButtonTone.ghost => const Color(0x00000000),
            AppButtonTone.accent => palette.accent,
            AppButtonTone.success => palette.success,
          };
    final Color foreground = !enabled
        ? palette.onSurfaceDisabled
        : switch (tone) {
            AppButtonTone.primary => palette.background,
            AppButtonTone.danger => palette.onDanger,
            AppButtonTone.ghost => palette.onSurface,
            AppButtonTone.accent => palette.onAccent,
            AppButtonTone.success => palette.onSuccess,
          };
    final Border? border = tone == AppButtonTone.ghost
        ? Border.all(color: palette.borderStrong, width: AppSizes.hairline)
        : null;

    final Widget body = AnimatedContainer(
      duration: AppMotion.effective(context, AppDurations.fast),
      curve: AppCurves.enter,
      height: AppSizes.controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.pillAll,
        border: border,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (isBusy)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: foreground,
              ),
            )
          else if (icon != null)
            Icon(icon, size: AppSizes.iconMd, color: foreground),
          if (isBusy || icon != null) const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: text.labelLarge?.copyWith(color: foreground),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        behavior: HitTestBehavior.opaque,
        child: body,
      ),
    );
  }
}
