import 'package:flutter/material.dart';

import '../design/design.dart';

/// A plain text action, for the places where a filled button would shout.
///
/// Built because a pill is not a button. A pill reads as a *status* — something
/// describing the thing next to it. Putting one in an app bar or at the end of a row
/// turns a state shape into an action shape, and the row stops being scannable
/// because your eye keeps finding "chips" that do things.
///
/// A text action is the opposite: no container, no fill, no border. It earns its
/// tap target from padding, and its only feedback is a dip in opacity — which is
/// enough when the label is already the affordance.
class AppTextAction extends StatefulWidget {
  const AppTextAction({
    super.key,
    required this.label,
    this.onPressed,
    this.tone = AppTextActionTone.normal,
  });

  final String label;

  /// Null renders the action disabled rather than hiding it, so a row keeps its
  /// shape when an action is unavailable.
  final VoidCallback? onPressed;

  final AppTextActionTone tone;

  @override
  State<AppTextAction> createState() => _AppTextActionState();
}

/// What a text action means.
enum AppTextActionTone {
  /// The default: readable, not loud.
  normal,

  /// Destructive. Coloured, still not filled — the dialog is where the weight
  /// belongs, not the trigger.
  danger,
}

class _AppTextActionState extends State<AppTextAction> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_isPressed == value) {
      return;
    }
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Color colour = !_isEnabled
        ? palette.onSurfaceDisabled
        : switch (widget.tone) {
            AppTextActionTone.normal => palette.onSurface,
            AppTextActionTone.danger => palette.danger,
          };

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isEnabled ? (_) => _setPressed(true) : null,
        onTapCancel: _isEnabled ? () => _setPressed(false) : null,
        onTapUp: _isEnabled ? (_) => _setPressed(false) : null,
        onTap: widget.onPressed,
        child: AnimatedOpacity(
          opacity: _isPressed ? 0.55 : 1,
          duration: AppMotion.effective(context, AppDurations.press),
          curve: AppCurves.enter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapTarget,
              minHeight: AppSizes.tapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  widget.label,
                  style: text.labelLarge?.copyWith(color: colour),
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
